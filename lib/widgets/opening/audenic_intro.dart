import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mosix/widgets/opening/app_opening.dart' show openingIconProvider;

/// The Audenic brand moment that plays over the app for a heartbeat on a cold
/// start, continuing straight from the native splash screen.
///
/// It is deliberately additive and self-removing: it reads the same launcher
/// icon colour the system splash used (so the hand-off is seamless), reveals
/// the **AUDENIC** wordmark with a staggered rise and a light sweep, then
/// fades out and drops itself from the tree so it never lingers or intercepts
/// input afterwards.
///
/// It only plays on a real launch — `main` sets [openingIconProvider] from the
/// icon the system started with; in tests and warm rebuilds the provider is
/// null and this widget passes its child straight through untouched. It also
/// honours Reduce Motion and can be tapped to skip.
class AudenicBrandIntro extends ConsumerStatefulWidget {
  const AudenicBrandIntro({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AudenicBrandIntro> createState() => _AudenicBrandIntroState();
}

class _AudenicBrandIntroState extends ConsumerState<AudenicBrandIntro>
    with SingleTickerProviderStateMixin {
  static const _word = 'AUDENIC';

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );
  bool _done = false;

  @override
  void initState() {
    super.initState();
    // No launch icon means no real cold start (tests, warm rebuilds): never
    // cover the app in those cases.
    if (ref.read(openingIconProvider) == null) {
      _done = true;
      return;
    }
    _controller.forward();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _done = true);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _skip() {
    if (_done || !_controller.isAnimating) return;
    _controller.stop();
    setState(() => _done = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;
    // Accessibility: with Reduce Motion (or disabled animations), never show
    // the intro.
    final media = MediaQuery.maybeOf(context);
    if (media != null && (media.disableAnimations || media.reduceMotion)) {
      return widget.child;
    }
    final icon = ref.watch(openingIconProvider);
    final field = icon?.background ?? Theme.of(context).colorScheme.surface;
    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _skip,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => _IntroLayer(field: field, t: _controller.value),
            ),
          ),
        ),
      ],
    );
  }
}

/// One frame of the intro, drawn from the normalised time [t] (0 → 1).
class _IntroLayer extends StatelessWidget {
  const _IntroLayer({required this.field, required this.t});

  final Color field;
  final double t;

  static double _seg(double t, double a, double b) =>
      ((t - a) / (b - a)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    // The whole layer lifts away in the final quarter, revealing the app.
    final exit = 1 - _seg(t, .74, 1.0);
    return Opacity(
      opacity: exit,
      child: ColoredBox(
        color: field,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _BrandMark(t: t, field: field),
              const SizedBox(height: 22),
              _Wordmark(t: t),
              const SizedBox(height: 10),
              _Tagline(t: t),
            ],
          ),
        ),
      ),
    );
  }
}

/// A rounded app mark that scales up and settles, echoing the launcher icon.
class _BrandMark extends StatelessWidget {
  const _BrandMark({required this.t, required this.field});

  final double t;
  final Color field;

  @override
  Widget build(BuildContext context) {
    final grow = _IntroLayer._seg(t, .06, .42);
    final eased = Curves.easeOutBack.transform(grow);
    final scale = .7 + .3 * eased;
    return Opacity(
      opacity: _IntroLayer._seg(t, .06, .3),
      child: Transform.scale(
        scale: scale,
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: Color.alphaBlend(Colors.black.withValues(alpha: .18), field),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .25),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: const Icon(
            Icons.graphic_eq_rounded,
            color: Colors.white,
            size: 38,
          ),
        ),
      ),
    );
  }
}

/// The AUDENIC wordmark: each letter rises and fades in on a stagger, under a
/// light sweep that travels across the word.
class _Wordmark extends StatelessWidget {
  const _Wordmark({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    const word = 'AUDENIC';
    // The sweep's bright band moves left → right across the word.
    final sweep = _IntroLayer._seg(t, .22, .82);
    final letters = <Widget>[];
    for (var i = 0; i < word.length; i++) {
      final start = .12 + i * .05;
      final local = _IntroLayer._seg(t, start, start + .34);
      final rise = (1 - Curves.easeOutCubic.transform(local)) * 16;
      letters.add(
        Opacity(
          opacity: local,
          child: Transform.translate(
            offset: Offset(0, rise),
            child: Text(
              word[i],
              style: const TextStyle(
                color: Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.w800,
                letterSpacing: 2,
                height: 1,
              ),
            ),
          ),
        ),
      );
    }
    // The bright band's position across the row, moving left → right.
    final center = sweep.clamp(0.0, 1.0);
    return ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (bounds) {
        return LinearGradient(
          colors: const [
            Color(0x8CFFFFFF),
            Colors.white,
            Color(0x8CFFFFFF),
          ],
          stops: [0.0, center, 1.0],
        ).createShader(bounds);
      },
      child: Row(mainAxisSize: MainAxisSize.min, children: letters),
    );
  }
}

/// A quiet tagline that fades in last.
class _Tagline extends StatelessWidget {
  const _Tagline({required this.t});

  final double t;

  @override
  Widget build(BuildContext context) {
    final appear = _IntroLayer._seg(t, .5, .82);
    return Opacity(
      opacity: appear,
      child: Transform.translate(
        offset: Offset(0, (1 - appear) * 8),
        child: const Text(
          'MUSIC, REIMAGINED',
          style: TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 4,
          ),
        ),
      ),
    );
  }
}

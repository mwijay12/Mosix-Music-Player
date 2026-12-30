import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mosix/controllers/clickable_metadata.dart';
import 'package:mosix/providers/radio_provider.dart';
import 'package:mosix/screens/radio/radio_station_list_screen.dart';
import 'package:mosix/services/radio/radio_genres.dart';
import 'package:mosix/theme/app_tokens.dart';
import 'package:mosix/utils/nav_bar_inset.dart';
import 'package:mosix/widgets/app_sliver_header.dart';
import 'package:mosix/widgets/expressive_pressable.dart';
import 'package:mosix/widgets/radio/radio_common.dart';
import 'package:mosix/widgets/radio/radio_services.dart';
import 'package:mosix/widgets/radio/radio_station_logo.dart';
import 'package:mosix/widgets/radio/radio_station_tile.dart';

/// Explore Online — the Audenic discovery page for free, live internet radio.
///
/// Everything here comes from the open Radio Browser directory (no key, no
/// account): what the world is listening to right now, the most-loved
/// stations, and a way to browse by country or by genre. Each section opens
/// the full, paged station list so discovery never stops at one screen.
class ExploreOnlineScreen extends ConsumerWidget {
  const ExploreOnlineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final inset = radioPageInset(context);
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const AppSliverHeader.page(title: 'Explore'),

          // A premium welcome banner that sets the tone for the page.
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(inset, tokens.gapSm, inset, 0),
              child: const _ExploreHero(),
            ),
          ),

          // Trending worldwide — big, immersive cards you can tap to play.
          _StationShelfSection(
            heading: 'Trending now',
            request: const RadioTopRequest(limit: 20),
            onShowAll: () => pushPage<void>(
              context,
              (_) => const RadioStationListScreen(
                title: 'Trending now',
                query: RadioStationQuery(order: RadioStationOrder.clicks),
              ),
            ),
          ),

          // Most voted — the community's favourites.
          _StationShelfSection(
            heading: 'Loved by listeners',
            request: const RadioTopRequest(
              order: RadioStationOrder.votes,
              limit: 20,
            ),
            onShowAll: () => pushPage<void>(
              context,
              (_) => const RadioStationListScreen(
                title: 'Loved by listeners',
                query: RadioStationQuery(order: RadioStationOrder.votes),
              ),
            ),
          ),

          // Browse by country.
          _CountrySection(inset: inset),
          SliverToBoxAdapter(child: SizedBox(height: tokens.gapLg)),

          // Browse by genre.
          _GenreSection(inset: inset),
          SliverToBoxAdapter(child: SizedBox(height: tokens.gapLg)),

          // A vertical list of popular stations, for quick listening.
          _PopularListSection(inset: inset),

          const NavBarSliverSpacer(),
        ],
      ),
    );
  }
}

/// A gradient welcome banner with the Audenic promise: free radio, worldwide.
class _ExploreHero extends StatelessWidget {
  const _ExploreHero();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = context.tokens;
    return ClipRRect(
      borderRadius: BorderRadius.circular(tokens.radiusCard + 4),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              scheme.primary,
              Color.alphaBlend(
                Colors.black.withValues(alpha: 0.18),
                scheme.tertiary,
              ),
            ],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -28,
              top: -28,
              child: Icon(
                Icons.podcasts_rounded,
                size: 150,
                color: scheme.onPrimary.withValues(alpha: 0.12),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.explore_rounded,
                        color: scheme.onPrimary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'AUDENIC',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: scheme.onPrimary.withValues(alpha: 0.85),
                          letterSpacing: 3,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Explore free radio',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: scheme.onPrimary,
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tens of thousands of live stations from every country — '
                    'no subscription, no account. Just press play.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onPrimary.withValues(alpha: 0.85),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A horizontal shelf of large, tappable station cards loaded from the
/// directory. Shows the section heading with a "See all" action.
class _StationShelfSection extends ConsumerWidget {
  const _StationShelfSection({
    required this.heading,
    required this.request,
    required this.onShowAll,
  });

  final String heading;
  final RadioTopRequest request;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final top = ref.watch(radioTopStationsProvider(request));
    final stations = top.value;
    final tokens = context.tokens;
    // A shelf appears from real data or while loading, never on an error —
    // the sections below still give the listener something to explore.
    if (stations == null ? top.hasError : stations.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MediaSectionHeading(title: heading, onShowAll: onShowAll),
          SizedBox(
            height: 210 + MediaQuery.textScalerOf(context).scale(14),
            child: stations == null
                ? ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal: radioPageInset(context),
                    ),
                    itemCount: 4,
                    separatorBuilder: (_, _) => SizedBox(width: tokens.gapMd),
                    itemBuilder: (_, _) => const SizedBox(
                      width: 150,
                      child: _ExploreCardSkeleton(),
                    ),
                  )
                : ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.symmetric(
                      horizontal: radioPageInset(context),
                    ),
                    itemCount: stations.length,
                    separatorBuilder: (_, _) => SizedBox(width: tokens.gapMd),
                    itemBuilder: (context, index) {
                      final station = stations[index];
                      return _ExploreStationCard(
                        station: station,
                        among: stations,
                      );
                    },
                  ),
          ),
          SizedBox(height: tokens.gapLg),
        ],
      ),
    );
  }
}

/// One immersive station card: the logo over a colour derived from the
/// station's name, with its name and place, and a play affordance that
/// follows the player state.
class _ExploreStationCard extends ConsumerWidget {
  const _ExploreStationCard({required this.station, required this.among});

  final RadioStation station;
  final List<RadioStation> among;

  /// A stable hue per station so its card always looks the same.
  Color get _accent {
    final hue =
        (station.name.codeUnits.fold<int>(0, (a, b) => a + b) * 37) % 360.0;
    return HSLColor.fromAHSL(1, hue, 0.55, 0.42).toColor();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.tokens;
    final playback = ref.watch(radioStationPlaybackProvider(station.id));
    final accent = _accent;
    final place = station.country.isNotEmpty
        ? station.country
        : station.countryCode;
    return SizedBox(
      width: 150,
      child: ExpressivePressable(
        onTap: () => playOrToggleRadioStation(
          context,
          ref,
          station,
          among: among,
          current: playback.isCurrent,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(tokens.radiusCard),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [accent, Color.alphaBlend(Colors.black26, accent)],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The artwork, over the gradient, with a play chip.
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Stack(
                    children: [
                      RadioStationArtwork(
                        station: station,
                        size: 126,
                        borderRadius: BorderRadius.circular(
                          tokens.radiusCover + 4,
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: _PlayChip(
                          playing: playback.isPlaying,
                          current: playback.isCurrent,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 2, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          station.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                height: 1.1,
                              ),
                        ),
                        const SizedBox(height: 4),
                        if (place.isNotEmpty)
                          Text(
                            place,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelMedium
                                ?.copyWith(color: Colors.white70),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A small circular play/pause chip shown over a card.
class _PlayChip extends StatelessWidget {
  const _PlayChip({required this.playing, required this.current});

  final bool playing;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: current ? scheme.primary : Colors.black54,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Icon(
        current && playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
        color: current ? scheme.onPrimary : Colors.white,
        size: 22,
      ),
    );
  }
}

/// A shimmering placeholder shaped like an explore card.
class _ExploreCardSkeleton extends StatelessWidget {
  const _ExploreCardSkeleton();

  @override
  Widget build(BuildContext context) {
    final fill = Theme.of(context).colorScheme.surfaceContainerHighest;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 126,
          margin: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        Container(
          height: 12,
          width: 110,
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
        Container(
          height: 10,
          width: 70,
          margin: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(6),
          ),
        ),
      ],
    );
  }
}

/// Browse by country: a wrapping set of chips, each opening that country's
/// most played stations.
class _CountrySection extends ConsumerWidget {
  const _CountrySection({required this.inset});

  final double inset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final countries = ref.watch(radioCountriesProvider);
    final list = countries.value;
    if (list == null || list.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    // Keep the page snappy: the twenty largest countries, each still opens
    // the full, paged list.
    final shown = list.take(20).toList();
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MediaSectionHeading(
            title: 'Browse by country',
            onShowAll: () =>
                pushPage<void>(context, (_) => const _AllCountriesPage()),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: inset),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final country in shown)
                  _ExploreChip(
                    label: country.name,
                    count: country.stationCount,
                    onTap: () => pushPage<void>(
                      context,
                      (_) => RadioStationListScreen(
                        title: country.name,
                        query: RadioStationQuery(
                          countryCode: country.code,
                          order: RadioStationOrder.clicks,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Browse by genre: chips for the most common tags.
class _GenreSection extends ConsumerWidget {
  const _GenreSection({required this.inset});

  final double inset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tags = ref.watch(radioTagsProvider);
    final list = tags.value;
    if (list == null || list.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    final shown = list.take(24).toList();
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const MediaSectionHeading(title: 'Browse by genre'),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: inset),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in shown)
                  _ExploreChip(
                    label: radioTagLabel(tag.name),
                    count: tag.stationCount,
                    onTap: () => pushPage<void>(
                      context,
                      (_) => RadioStationListScreen(
                        title: radioTagLabel(tag.name),
                        query: RadioStationQuery(
                          tag: tag.name,
                          order: RadioStationOrder.clicks,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A pill that opens a filtered station list, showing the station count.
class _ExploreChip extends StatelessWidget {
  const _ExploreChip({
    required this.label,
    required this.count,
    required this.onTap,
  });

  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExpressivePressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 6),
            Text(
              _compact(count),
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  static String _compact(int value) {
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(value >= 10000 ? 0 : 1)}k';
    }
    return '$value';
  }
}

/// A vertical list of popular stations, reusing the app's station row so
/// favourites, playback state and menus all work exactly as elsewhere.
class _PopularListSection extends ConsumerWidget {
  const _PopularListSection({required this.inset});

  final double inset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final top = ref.watch(
      radioTopStationsProvider(const RadioTopRequest(limit: 12)),
    );
    final stations = top.value;
    if (stations == null || stations.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: inset),
      sliver: SliverList.builder(
        itemCount: stations.length,
        itemBuilder: (context, index) =>
            RadioStationTile(station: stations[index], among: stations),
      ),
    );
  }
}

/// The full country list, opened from "Browse by country".
class _AllCountriesPage extends ConsumerWidget {
  const _AllCountriesPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final countries = ref.watch(radioCountriesProvider);
    final list = countries.value ?? const [];
    final inset = radioPageInset(context);
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const AppSliverHeader.page(title: 'Countries'),
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: inset),
            sliver: SliverList.builder(
              itemCount: list.length,
              itemBuilder: (context, index) {
                final country = list[index];
                return ListTile(
                  title: Text(country.name),
                  subtitle: Text('${country.stationCount} stations'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => pushPage<void>(
                    context,
                    (_) => RadioStationListScreen(
                      title: country.name,
                      query: RadioStationQuery(
                        countryCode: country.code,
                        order: RadioStationOrder.clicks,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const NavBarSliverSpacer(),
        ],
      ),
    );
  }
}

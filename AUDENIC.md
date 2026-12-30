# Audenic

Audenic is a premium, rebranded build of the open-source **Mosix Music Player**.
It keeps everything Mosix does well — local library, synced lyrics, hi-res
output, podcasts, audiobooks, downloads and desktop sync — and adds a polished
**Explore Online** experience for discovering free, live internet radio.

## What's new in Audenic

### Explore Online (free radio, no account)

A brand-new discovery page at
`lib/screens/explore/explore_online_screen.dart`, reached from a premium banner
at the top of the **Radio** tab. It is powered entirely by the free, open
[Radio Browser](https://www.radio-browser.info/) directory — no API key, no
sign-up, no subscription.

The page surfaces:

- **Trending now** — the stations the world is listening to right now, as
  large, immersive, tap-to-play cards.
- **Loved by listeners** — the most up-voted stations worldwide.
- **Browse by country** — chips for the largest countries; each opens the
  full, paged station list for that country.
- **Browse by genre** — chips for the most common genres (pop, rock, jazz,
  news, …), each opening its stations.
- **Popular stations** — a vertical list that reuses the app's own station
  rows, so favourites, playback state and the context menu all behave exactly
  as they do everywhere else.

Every section opens the existing, paged `RadioStationListScreen`, so discovery
never stops at one screen — you can keep scrolling through thousands of
stations.

### Premium brand intro (from the splash screen)

A new, self-contained brand moment at
`lib/widgets/opening/audenic_intro.dart`, wired in as the outermost layer of the
app (`buildAppContent` in `lib/app.dart`). On a cold start it continues straight
from the native splash — using the very same launcher-icon colour the system
splash showed — reveals the **AUDENIC** wordmark with a staggered letter rise
and a travelling light sweep, then fades out and removes itself from the tree.

It is safe by construction:

- It only plays on a real launch. `main` sets `openingIconProvider`; in tests
  and warm rebuilds that provider is `null`, so the intro passes its child
  straight through and never covers the app.
- It honours **Reduce Motion** / disabled animations (skips entirely).
- It is tap-to-skip and self-dismissing, so it never lingers or blocks input.

### Rebrand to Audenic

The user-facing app name is now **Audenic** across platforms:

- `lib/constants/app_info.dart` — `AppInfo.appName = 'Audenic'` (drives the app
  title, About page, notifications, crash reports and network User-Agents).
- Android launcher label (`android/app/src/main/AndroidManifest.xml`).
- iOS display name (`ios/Runner/Info.plist`).
- Desktop window/product names (macOS, Windows, Linux).

## How playback works

Explore reuses the app's existing radio engine
(`lib/providers/radio_provider.dart`): tapping a station calls
`playOrToggleRadioStation(...)`, which plays it through the normal player with
the visible list as the queue, so Next/Previous move through the list.

## Notes for maintainers

- No new dependencies were added. Explore builds only on existing providers and
  widgets.
- The Radio Browser directory is community-run and free; heavy use is rate
  limited by its mirror servers, which the existing `RadioDirectory` client
  already handles with retries across mirrors and a short TTL cache.

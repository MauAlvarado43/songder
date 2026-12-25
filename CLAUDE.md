# Songder

## Context

Flutter app, **Android only**: Tinder-style song discovery on top of Spotify. Swipe right to save to
liked songs or a playlist, left to skip. Personal, non-commercial project; the structure follows
the sibling project `cdmap`. `prototype/index.html` is the original HTML version.

**Language:** code, comments, docs and commit messages are in English. Only text the end user sees
on screen is in Spanish (Mexico).

## Commands

| Command | What it does |
| ------- | ------------ |
| `bin/setup.sh` | `flutter pub get` and an environment check. |
| `bin/run.sh [-d id]` | Runs the app on the connected phone or emulator. |
| `bin/build.sh [apk\|bundle] [--minor\|--major\|--keep]` | Bumps the version, builds in release and copies to `dist/`. |
| `bin/release.sh [--minor\|--major]` | Bumps the version, commits `chore: Release X.Y.Z` and pushes; GitHub publishes the release. Needs a clean tree. |
| `bin/keystore.sh` | Creates the upload key (once). Without it, builds use the debug key. |
| `bin/clean.sh` | `flutter clean`. Leaves `dist/` alone. |

Tests: `flutter test` (they run against `test/fake_spotify.dart`, never the network). Format with
`dart format --page-width 120 lib test`.

`version:` in `pubspec.yaml` and `lib/version.dart` are written by `bin/build.sh`. Do not edit by hand.

### Releases

`.github/workflows/release.yml` runs on every push to `main`. When the version in `pubspec.yaml` has
no GitHub release yet, it runs the tests, builds the signed APK and publishes release `vX.Y.Z`. The
normal flow is: commit changes, then `bin/release.sh`.

The upload key reaches CI through two repo secrets: `ANDROID_KEYSTORE_BASE64` (the `.jks`, base64)
and `ANDROID_KEYSTORE_PASSWORD` (store and key password). Without them the workflow only warns.
Every release must be signed with that same key, or phones refuse to install the update.
`android/key.properties` and `android/*.jks` never go into the repo.

## Architecture

| Folder | Role |
| ------ | ---- |
| `lib/app/` | `SongderApp` receives links into the app (the Spotify redirect) and hands them to the controller. |
| `lib/data/spotify/` | `SpotifyAuth` (PKCE, token refresh, secure storage) and `SpotifyApi` (endpoints, retries). |
| `lib/data/library.dart` | `Library`: what the user already has (liked songs, own playlists, top songs) as fingerprints, in its own file (never in SharedPreferences: every swipe would rewrite megabytes). Updated once per launch; caps are 20,000 likes and 20,000 songs per playlist. |
| `lib/recommend/` | `Recommender`: public playlists with the source's artists, ranked by the songs they share. `Affinity` infers the genre from company and sets mixed lists aside. Drops everything in `Library` and favors artists new to the user. |
| `lib/state/` | `AppStateBase` holds **all** state; mixins `SavedSongs`, `Deck` and `Account` hold behavior. `AppController` combines them, `AppScope` exposes it. |
| `lib/ui/deck/` | Main screen: `CardStack` (gestures), `SongPlayer` (Spotify embed in a WebView), buttons. |
| `lib/ui/sources/`, `lib/ui/saved/` | Bottom sheets. |

## Spotify limits (checked December 2026)

- Personal tier: owner needs Premium, owner plus five users, non-commercial only. Quota is shared by
  account and unpublished; one refill costs about 20 requests, so `Deck` stops refilling a source
  that runs dry.
- Not available: `/recommendations`, related artists, artist top tracks, `preview_url`. Do not bring
  them back. Playlist contents are `/playlists/{id}/items`, liked songs are `/me/library`, search
  returns 10 results at most. Editorial playlists return 404.
- Policy: no mixing with other music services, no cropping or covering album art, link back to
  Spotify, no monetization of apps that stream.

## Known pitfalls

- Compare songs by `Song.sameAs`/`Library.has`, never by id: the same song has a different id on each
  release, and that made songs the user already had show up as new.
- Sharing a playlist does not mean sharing a genre: people make party mixes. Spotify no longer returns
  artist genres, so change `Affinity` only with `test/affinity_test.dart` at hand; it simulates mixes.
- Without a copy of the library, recommendations wait for it (or fail) instead of skipping the filter.
- Sign-in opens the real browser. An in-app tab would share the task and start a second activity on
  the way back.
- `SongderApp` must register its `WidgetsBindingObserver` before `MaterialApp`, or the redirect is
  pushed as a page.
- The redirect URI lives in three places: `SpotifyConfig`, `AndroidManifest.xml` and the Spotify
  dashboard.

## UI rules

Same as `cdmap`: sentence-case headings, no chevrons, no " · " separators, no notices that explain
the UI, one primary button per screen, touch targets of 44 px or more.

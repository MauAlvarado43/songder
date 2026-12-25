# Songder

Android app to discover music by swiping: right saves the song to Spotify, left skips it. The UI is
in Spanish (Mexico). For personal use; it needs a Spotify Premium account.

## Commands

```sh
bin/setup.sh          # dependencies
bin/run.sh            # run on the connected phone or emulator
bin/build.sh apk      # APK in dist/, version bumped
bin/build.sh          # APK + app bundle
bin/release.sh        # bump the version and push; GitHub publishes the release
```

Every new version pushed to `main` becomes a [GitHub release](../../releases) with the APK.

On Windows, use the `.bat` files with the same names.

## Spotify setup (once)

In the [Spotify dashboard](https://developer.spotify.com/dashboard), the app in
`lib/data/spotify/spotify_config.dart` needs "Web API" enabled and this redirect URI:

```text
songder-login://callback
```

Other people (up to five) must be added under "User Management" before they can sign in.

## Layout

| Folder | Contents |
| ------ | -------- |
| `lib/app/` | App shell, links into the app and system bars. |
| `lib/core/` | Background color from the cover. |
| `lib/data/` | Models, on-device settings, demo songs and the Spotify client. |
| `lib/recommend/` | How songs are picked. |
| `lib/state/` | App state and actions, split by feature. |
| `lib/ui/` | Main screen, bottom sheets and shared widgets. |
| `prototype/` | The first HTML version. Not shipped. |

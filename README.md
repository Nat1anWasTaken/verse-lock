# Verse Lock

Shows [Verse](https://verse.nath.tw/) on the macOS lock screen while Spotify is playing, on this Mac or on another device as long as Spotify is open here. After 5 seconds without input it fades in; any input, a pause or unlocking fades it out. The Mac stays locked throughout.

## Install

1. Download `Verse-Lock.zip` from the latest release, open it, and drag **Verse Lock** to Applications.
2. Open it. macOS blocks it the first time, because the app isn't notarized by Apple. Go to **System Settings → Privacy & Security**, scroll down and choose **Open Anyway**.
3. Choose **Sign In to Spotify…** from the speech bubble in the menu bar. If it asks for a Client ID, use one from an app of your own at <https://developer.spotify.com/dashboard>, or ask whoever sent you this for theirs. They have to add your Spotify account to their app first.

To update, quit the app and replace it with the new version. macOS may ask you to allow it again.

## Release

On GitHub, open **Actions → Bump version → Run workflow** and choose patch, minor or major. It tags `main` with the next version, and the Release workflow then tests the app, builds it for Apple silicon and Intel, and publishes it. The same from a terminal:

```sh
gh workflow run bump.yml -f part=minor
```

The version comes from the tag alone, so there is no number to change in the source. Running the Release workflow by hand on `main` builds the zip without publishing it.

## Build

Needs the Xcode command line tools and macOS 14 or later.

```sh
SIGN_IDENTITY="Apple Development" scripts/build-app.sh
open "build/Verse Lock.app"
swift test
```

Then choose **Sign In to Spotify…** in the menu bar item. The app has its own storage, so signing in to Verse in a browser doesn't count.

## Settings

Choose **Settings…** in the menu bar item. Everything there can also be set with `defaults write tw.nath.verse-lock <key> <value>`, including values the window doesn't offer.

| Key | Default | |
| --- | --- | --- |
| `enabled` | `true` | Show Verse on the lock screen |
| `idleSeconds` | `5` | Time without input before it fades in |
| `pluggedInSeconds` | `600` | Longest time on screen when plugged in; `0` for no limit |
| `showOnBattery` | `true` | Show on battery at all |
| `batterySeconds` | `60` | Longest time on screen on battery; `0` for no limit |
| `background` | `still` | `still`, `movingWhenPluggedIn` or `moving` |
| `showInLowPowerMode` | `false` | |
| `returnAfterInput` | `true` | Fade in again after input, without locking again |
| `fadeSeconds` | `1.2` | Length of the fade in |
| `url` | `https://verse.nath.tw/?lock` | Page to show (https only). `lock` hides Verse's controls and ignores input. Signing in opens the same address without parameters |

## Power

- The web view exists only while Verse is loading or on screen.
- Unlocked, or with nothing playing, the app has no timers and waits for system notifications.
- It never shows when the Mac is hot or with the display asleep, nor in Low Power Mode unless you allow it.
- Verse's background holds still unless you turn its movement on. That is most of the page's GPU work.
- Locked and playing, it keeps the display on through the idle delay, because the lock screen would otherwise turn it off after 5 seconds.
- When its time is up it lets the display sleep, and stays away until the display wakes or the Mac is locked again.

## Private APIs

There is no public way to draw above the lock screen. `LockScreenSpace.swift` uses SkyLight, `Cursor.swift` uses it to hide the pointer from the background, and `WebView.swift` turns off two WebKit behaviours. A macOS update can break these. They are looked up at run time, so the app then stops showing Verse, or leaves the pointer visible, and logs why:

```sh
log show --last 10m --info --predicate 'subsystem == "tw.nath.verse-lock"'
```

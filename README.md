# mefings

A personal inventory for Apple silicon Macs running macOS 14 or later.

[Download the latest release](https://github.com/leolunelove/mefings/releases/latest). Unzip and put mefings.app in Applications. This build is ad-hoc signed and has no Apple notarization. macOS may block the first launch.

Press ⌘N to add an item. Enter a location like Desk / Top drawer to create a nested folder. Drag an item onto a folder to move it. Search names, locations and notes with ⌘F. Use the detail menu to edit or delete. Switch between list and grid in the toolbar and light and dark in the sidebar.

Your library lives in ~/Library/Application Support/mefings. Back up that folder with the app closed. Photos are saved as local JPEG copies up to 2000 pixels. The app checks GitHub for updates using Sparkle. Choose mefings → Check for Updates… to check manually.

## Build

With Swift 6.3 and macOS Command Line Tools, extract [Sparkle 2.11.0](https://github.com/sparkle-project/Sparkle/releases/tag/2.11.0) into vendor so it contains Sparkle.framework, LICENSE and bin. Run `bash build.sh`. The app and zip are written to dist.

For a maintainer release, increment the version and numeric build, run `bash release.sh 1.0.1 11` with the original mefings Sparkle key in Keychain, and publish both generated files (ZIP and appcast.xml) in the matching v1.0.1 GitHub release. Mark it latest. Forks should replace the feed, public key and repository URL before distribution.

# Monthly Planner

**English** · [简体中文](README.zh-CN.md)

[![Download Monthly Planner for macOS (ZIP)](docs/download-en.svg)](https://github.com/MrainW/MonthlyPlanner/releases/latest/download/MonthlyPlanner-macOS.zip)
[![Download for Windows x64](docs/download-windows-en.svg)](https://github.com/MrainW/MonthlyPlanner/releases/latest/download/MonthlyPlanner-Windows-x64.exe)

[macOS 15+ · Apple silicon and Intel](#install-on-macos) · [Windows 10/11 · x64](#install-on-windows) · [Release notes](https://github.com/MrainW/MonthlyPlanner/releases/latest)

Monthly Planner is an offline calendar for macOS and Windows. Plan a month at a glance, keep weekly priorities next to your daily tasks, and count down to a date. Both editions save your plans locally in SQLite. Day-to-day planning needs no account or internet connection.

![April 2027 sample calendar with weekly priorities, completed tasks, and a 15-day countdown to a spring talk](docs/screenshots/month-en.png)

## Install on macOS

1. [Download MonthlyPlanner-macOS.zip](https://github.com/MrainW/MonthlyPlanner/releases/latest/download/MonthlyPlanner-macOS.zip). The ZIP contains the ready-to-use app for both Mac architectures.
2. Double-click the ZIP in Finder. Drag **Monthly Planner.app** to **Applications**.
3. Open **Monthly Planner** from Applications.

**First launch.** This build has an ad hoc signature and has not been notarized by Apple. If macOS cannot verify the developer, first check the download and make sure you trust the source. After trying to open the app, go to **System Settings → Privacy & Security → Open Anyway** if that option is available. Stop if macOS reports malware or a damaged app. [Apple’s safety guidance](https://support.apple.com/en-us/102445)

<details>
<summary>Verify the ZIP with SHA-256</summary>

Save [SHA256SUMS.txt](https://github.com/MrainW/MonthlyPlanner/releases/latest/download/SHA256SUMS.txt) in the same folder as the ZIP. Open Terminal in that folder and run the following command.

```sh
shasum -a 256 -c SHA256SUMS.txt
```

The expected result is `MonthlyPlanner-macOS.zip: OK`. If the check fails, discard the file and download both files again from the same release.

</details>

## Install on Windows

1. [Download MonthlyPlanner-Windows-x64.exe](https://github.com/MrainW/MonthlyPlanner/releases/latest/download/MonthlyPlanner-Windows-x64.exe) for Windows 10 (1809 or newer) or Windows 11 on x64. The installer includes the .NET runtime.
2. This build has no Windows Authenticode certificate. Before running it, compare the output of the PowerShell command below with [SHA256SUMS-Windows.txt](https://github.com/MrainW/MonthlyPlanner/releases/latest/download/SHA256SUMS-Windows.txt) from the same release. Stop if the hash differs or you do not trust the source.

   ```powershell
   Get-FileHash .\MonthlyPlanner-Windows-x64.exe -Algorithm SHA256
   ```

3. Run the installer and open **Monthly Planner** from Start. If prompted, install the [Microsoft Edge WebView2 Evergreen Runtime](https://developer.microsoft.com/microsoft-edge/webview2/) and reopen the app.

## Update from the app

**Windows** — Open **… → Check for Updates…** at the top right. Confirm the download, then finish setup. The app verifies a signed Windows manifest and the installer's SHA-256 hash before starting setup.

**macOS** — Starting with v1.2.0, choose **Monthly Planner → Check for Updates…** in the macOS menu bar. If a newer version is available, choose **Install Update**, then **Install and Relaunch**. If you have v1.1.1 or earlier, follow the [installation steps](#install-on-macos) once to replace the old app. Your plans and backups stay in their existing folder.

Planning works offline. The updater contacts GitHub only when you request a check or an update. It never uploads your plans or backups. On macOS, [Sparkle](https://sparkle-project.org/documentation/) verifies the signed update feed and checks the ZIP signature before extraction. The update dialogs follow your macOS language.

## Plan your month

Each row runs from Monday through Sunday. The leftmost column holds the week's priorities.

- **Daily tasks** — Click a date cell and type. Press Return to add another task.
- **Weekly priorities** — Add items in the **Weekly priorities** column. These items have no time ranges.
- **Completed items** — Check the box on the right to strike through a task or priority. Uncheck it to mark the item incomplete.
- **Language** — Choose **中文** or **English** at the top of the window. Your entries stay in the language you wrote them in.

Changes save automatically on your computer. Closing the last window quits the app.

### Set a time range

Click the clock next to a daily task and enter the start and end times. The dialog shows the duration. Click **Save** to display the time range before the task.

<img src="docs/screenshots/time-en.png" width="624" alt="Time settings for a hike from 08:00 to 11:30, lasting 3 hours and 30 minutes">

### Set a countdown

Right-click a date number or an empty part of a day cell and choose **Count down to this date**. Starting today, each cell shows the number of days left in its upper-left corner. The target date shows **Goal**. Past dates and dates after the goal show no countdown.

The countdown works across months and years and updates around local midnight. You can set one goal at a time. Right-click another date and choose **Move countdown to this date** to change it. To remove it, click any countdown badge and choose **Clear countdown**.

<img src="docs/screenshots/countdown-en.png" width="624" alt="Right-click menu for moving the countdown from April 21 to April 22 or clearing it">

### Keyboard shortcuts

| Action | macOS | Windows |
| --- | --- | --- |
| Go to today | ⌘T | Ctrl+T |
| Previous month | ⌘[ | Ctrl+[ |
| Next month | ⌘] | Ctrl+] |
| Export all plans | ⌘S | Ctrl+S |
| Import a backup | ⌘O | Ctrl+O |
| Print the month or save it as a PDF | ⌘P | Ctrl+P |

## Back up and restore plans

Choose **… → Open backups folder** on Windows or **File → Show Backups in Finder** on macOS to open the `Backups` folder next to the database. Monthly Planner creates a JSON snapshot on launch and around local midnight if the app stays open. It updates the day's snapshot about two seconds after you stop editing and when you quit normally.

Automatic backups stay on the same computer. Use **Export all plans** on one computer and **Import backup** on the other to transfer a JSON copy between Mac and Windows. There is no automatic sync.

To restore a JSON file, choose **Import backup**. Review the changes before confirming.

- **Each imported day or week replaces the entire list for that day or week.** Other lists stay intact. Before overwriting existing data, the app saves a snapshot with `before-import` in its filename.
- Backups include the countdown. If an older backup has no countdown field, your current goal stays in place.
- The app accepts JSON exports from the earlier standalone HTML version. The two versions store data separately.

### Local storage

On Windows the database is `%LOCALAPPDATA%\Monthly Planner\planner.db`. On macOS choose **File → Show Database in Finder** to locate `~/Library/Application Support/Monthly Planner/planner.db`. Quit the app before manually copying the database.

SQLite stores your plans, time ranges, countdown, language, and last viewed month. The app does not encrypt the database or backups. The `plans` table stores one task array per day or week. Use the `tasks` view for read-only queries. For compatibility with earlier versions, each weekly key uses the date of the Sunday before that week's Monday.

## Build from source

### Windows

From PowerShell 7 on Windows with the .NET 10 SDK and Inno Setup 6 installed, run `./scripts/package-windows.ps1 -Tag v1.3.0`. The installer is written to `build/windows-release/`.

### macOS

Install the Xcode Command Line Tools on your Mac, then run this command from the repository root.

```sh
./build.sh
```

The first build downloads a pinned version of Sparkle and verifies its SHA-256 checksum. The script builds the app, applies an ad hoc signature for local use, and prints the path to `Monthly Planner.app`. To install it, copy the app to `~/Applications/`. Quit any existing copy before replacing it. The build script leaves installed copies untouched.

### Test with isolated data

Run `./build.sh --qa` to build **Planner QA** without the updater. It stores its data in `MonthlyPlanner-QA` under the system temporary directory.

Run the storage tests from the repository root.

```sh
mkdir -p build
swiftc Store.swift StoreTests.swift -o build/StoreTests
build/StoreTests
```

### Publish a desktop release

Maintainers can test the full build without publishing by selecting **Run workflow** on [Desktop release](https://github.com/MrainW/MonthlyPlanner/actions/workflows/release.yml). A manual run produces a test package for each platform marked `0.0.0`.

To publish, push a new stable tag in the form `vMAJOR.MINOR.PATCH` on the intended commit. Replace the example version with the next release number.

```sh
git tag -a v1.3.1 -m "Monthly Planner 1.3.1"
git push origin refs/tags/v1.3.1
```

GitHub Actions uses the tag as the app version, runs the storage tests, builds both architectures, and verifies the packaged app. The tag workflow needs the `SPARKLE_PRIVATE_KEY` Actions secret matching `scripts/sparkle-public-key.txt`. Keep a secure backup of the private key outside the repository. The workflow signs the ZIP and publishes `appcast.xml` alongside `MonthlyPlanner-macOS.zip` and `SHA256SUMS.txt`. Never edit the signed feed or replace the ZIP after publication. Branch pushes and prerelease tags such as `v1.3.1-beta.1` do not publish releases. The Mac build is ad hoc signed and skips Apple notarization. The Windows job publishes the installer, `SHA256SUMS-Windows.txt` and `windows-x64.json`. Its `WINDOWS_UPDATE_KEY` secret is a base64-encoded P-256 private PEM matching the public key in `windows/update-public.txt`. Both builds must pass before publication.

To test packaging locally, run `./scripts/package-macos.sh v1.3.0`. The files appear in `build/release/`.

## License

[MIT License](LICENSE) · The macOS app includes [Sparkle](https://github.com/sparkle-project/Sparkle), with its license in `Contents/Resources/Sparkle-LICENSE.txt`.

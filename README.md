# DailyDots

<img src="App/Assets.xcassets/AppIcon.appiconset/DailyDots-512x512@2x.png" alt="DailyDots app icon" width="112" />

DailyDots is a lightweight, native macOS planner for building daily habits, managing tasks, and remembering recurring or one-time commitments. Its interactive desktop widget keeps the essentials of your day within reach.

Built with SwiftUI, WidgetKit, and App Intents. Your planner data stays on your Mac, and the project has no external package dependencies or online account requirement for everyday use.

## Features

- **Today** — check in to habits, add tasks, track daily completion, and carry unfinished tasks forward.
- **History** — view your habit check-ins in month and year heatmaps, with filtering by individual habit.
- **Reminders** — schedule something once on a chosen date or repeat it on a chosen day each month.
- **Desktop widget** — check in to habits and complete open tasks from your desktop. The add button opens DailyDots when you need to enter a new task.
- **Native macOS design** — light and dark appearance support, a custom app icon, and consistent, compact controls.

## Requirements

- macOS 14 Sonoma or later.
- Xcode 15 or later, installed with macOS development tools.
- An Apple Account configured in Xcode with a development team available for code signing.

## Get started from a fork

### 1. Fork and clone

On GitHub, select **Fork** to create your own copy of this repository. Clone your fork and open the Xcode project.

```bash
git clone https://github.com/YOUR-GITHUB-USERNAME/DailyDots.git
cd DailyDots
open DailyDots.xcodeproj
```

Replace `YOUR-GITHUB-USERNAME` with your GitHub username.

### 2. Configure signing

1. In Xcode, open **Settings → Accounts** and sign in with your Apple Account if necessary.
2. Select the **DailyDots** project in the Project navigator, then open **Signing & Capabilities** for the **DailyDots** app target.
3. Enable **Automatically manage signing** and select your own **Team**.
4. Repeat the previous step for the **DailyDotsWidget** target, using the same team. Apply the settings to both Debug and Release configurations.

The app and widget use the same sandboxed App Group, derived automatically from the selected development team by the `PLANNER_APP_GROUP` build setting. The macOS team-prefixed group identifier can be used without registering a separate App Group in the developer portal. [Apple's App Groups documentation](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.application-groups) explains this format.

If Xcode reports a bundle identifier conflict, choose a unique reverse-DNS bundle identifier for the app and give the widget the same identifier with `.widget` appended. For example, `com.yourname.dailydots` and `com.yourname.dailydots.widget`.

### 3. Build and run

Select the **DailyDots** scheme and **My Mac** as the destination, then choose **Product → Run** (`⌘R`). Open the app once to initialize its shared data and make the widget available to macOS.

## Install DailyDots as a standalone app

After completing the signing setup above, build a signed Release version from the repository root.

```bash
xcodebuild \
  -project DailyDots.xcodeproj \
  -scheme DailyDots \
  -configuration Release \
  -destination 'generic/platform=macOS' \
  -derivedDataPath .build \
  build
```

The application bundle is generated at `.build/Build/Products/Release/DailyDots.app`.

1. Open the build output folder in Finder.

   ```bash
   open .build/Build/Products/Release
   ```

2. Drag `DailyDots.app` into **Applications**.
3. Launch **DailyDots** from Applications, Spotlight, or the Dock. Daily use no longer requires opening Xcode.

To update your local installation after pulling changes, build again and replace the installed app bundle. Quit any running copy of DailyDots before replacing it. Using the same signing team and App Group keeps the existing planner data accessible to the new build.

## Add the desktop widget

1. Launch DailyDots once before adding the widget.
2. Control-click the desktop wallpaper and choose **Edit Widgets**.
3. Search for **DailyDots** and add **DailyDots Today**.
4. Position the medium-sized widget where you prefer and click **Done**.

The widget displays up to four habits and three open tasks. Click a habit's circle to toggle its check-in, click a to-do item to complete it, and use the plus button to open the app. It uses the same planner data as the app. For additional details about the widget gallery, see [Apple's guide to desktop widgets](https://support.apple.com/guide/mac-help/mchl52be5da5/mac).

## Using DailyDots

### Today

Enter a habit or task and click **Add** (or press Return). A habit's circle records whether you checked in today. Completed tasks remain crossed out for the day, and unfinished tasks remain visible on subsequent days.

The trash button removes a habit or task. Deleting a habit also removes its check-in history.

### History

Switch between **Month** and **Year** to explore habit activity. Each cell represents a calendar day, and its color intensity reflects the number of check-ins. Use the habit picker to focus on a single habit and the arrow buttons to navigate previous periods.

### Reminders

- **Repeats every month** — enter a title and a day of the month. The reminder generates a task each month, on or after the date the rule was created. If a month is shorter than the chosen day, its task is due on that month's final day.
- **Happens once** — enter a title and select a specific calendar date. The task appears in Today on that date.

Reminders remain open in Today until completed or deleted. Deleting an occurrence of a monthly reminder from Today skips just that occurrence. Delete the rule from the Reminders tab to stop future occurrences. Reminders appear as tasks within the app and widget. System notification alerts are not implemented yet.

## Your data

DailyDots stores its habits, tasks, reminders, and completion history locally in `planner.json`, inside the shared macOS App Group container. The app and widget coordinate writes to that file, so check-ins and completed tasks stay in sync.

The App Group identifier is `<DEVELOPMENT_TEAM>.com.dailydots.planner` by default. Building with a different signing team or changing `PLANNER_APP_GROUP` selects a different shared container. To continue using the same data across builds, retain the same team and group identifier. If you maintain multiple forks under the same signing team and want them to have independent data, give each one its own group name in the project-level build setting.

## Troubleshooting

| Issue | What to check |
| --- | --- |
| Xcode cannot sign the app | Select your own development team for both targets and enable automatic signing in Debug and Release. |
| The app reports that shared storage is unavailable | Verify both targets use the same development team and `PLANNER_APP_GROUP`. Launch the signed app once to initialize the shared container. |
| The widget is missing from the gallery | Launch the signed app, then reopen Edit Widgets and search for DailyDots. |
| The widget still shows an older design or data | Quit any development copies of DailyDots and reopen the latest installed version, which requests a WidgetKit refresh. If needed, remove the widget from the desktop and add it again. macOS schedules widget refreshes. |
| The widget and app display different data | Check that you built both targets with the same team and App Group, and that you opened the expected installed app. |

## Project structure

```text
DailyDots/
├── App/             SwiftUI app, calendar history views, and app icon
├── Shared/          Planner model, local storage, entitlements, and accent color
├── Widget/          Interactive WidgetKit extension and App Intents
└── DailyDots.xcodeproj/
```

The `DailyDots` scheme builds and embeds the widget extension automatically. You can work on a branch in your fork, build and test both the app and widget, then open a pull request with your changes.

## Future ideas

- Local notification alerts and advance reminder visibility.
- Daily task priorities and a global quick-add shortcut.
- Backdated habit check-ins.

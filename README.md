# DailyDots

A native macOS planner for habit check-ins, daily tasks, and monthly reminders. The SwiftUI app and WidgetKit desktop widget share a local store. There are no package dependencies or online accounts in the app itself.

## Run locally

1. Use Xcode 15 or later and macOS 14 or later. If Xcode prompts for a license, review it in Xcode before building.
2. Open `DailyDots.xcodeproj`. In **Signing & Capabilities**, set the same signing Team for **DailyDots** and **DailyDotsWidget**. The macOS App Group identifier is derived from your development team. If you change the app’s bundle identifier, update the widget identifier to use the new app identifier as its prefix.
3. Select the **DailyDots** scheme and run it on **My Mac**. Open the app once to initialize the shared store.
4. Control-click the Mac desktop, select **Edit Widgets**, and add **DailyDots Today**. Check off a habit or a task in the widget. The plus button opens the Today tab for adding a task.

## What works in the starter

- Today lists daily habits and tasks. Completed tasks appear crossed out for the rest of the day, and open tasks stay visible after their due date. A trash icon removes a habit or task. Deleting a habit removes its history, and deleting a task from a monthly reminder skips only that occurrence.
- History shows month and year heatmaps with a per-habit filter.
- A one-time reminder appears as a task on the calendar date you select. A monthly rule generates one checkable task per due date starting from the day it is created. If the selected day exceeds the length of a month, the task is due on that month’s last day.
- The medium widget shows up to four habits and three open tasks. WidgetKit controls when it refreshes across midnight.

Notifications, early visibility, today's priorities, backdated check-ins, and a global shortcut are follow-up features.

## Publish to GitHub

Create an empty repository on your GitHub account, then run from this folder:

```bash
git remote add origin <your-repository-url>
git push -u origin main
```

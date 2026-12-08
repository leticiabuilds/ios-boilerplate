# Widgets

## What it is

One widget for the home screen (small) and lock screen (rectangular and circular). It shows data the app shares.

## Set up

For a real device, register the App Group `group.<bundle_id>` for the app and widget identifiers.

## Change

- Data: `App/Shared/WidgetData.swift`. After writing, call `WidgetCenter.shared.reloadAllTimelines()`.
- Layout: `Widgets/AppWidgets.swift`.

## Remove

Delete the `Widgets` target and the app's dependency on it in `project.yml`.

## Test

Run the app, add the widget, change the data in the app and check that the widget follows.

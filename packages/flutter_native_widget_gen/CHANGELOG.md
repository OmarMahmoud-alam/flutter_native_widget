## 0.2.0

Needs flutter_native_widget 0.2.0.

- `init` now does the whole setup: packages, a first widget, `main.dart`, the
  native projects and the first build. `init --native-only` is the old one.
- `add <widget>`: eight ready-made widgets.
- Reads the variables of the widget class, typed values, text formats and
  `NWButton.filled` / `.icon`.
- Suggests the right name for a misspelled field.
- `doctor` checks that `initializeHomeWidgets()` is called.
- Fixed: an error in a widget file deleted the generated native code until the
  next successful build.
- Fixed: `read()` did not compile for repeated number and date fields.

## 0.1.1

- Link the website (guide, video, examples) from pub.dev.

## 0.1.0

First release.

- `build_runner` builders that turn `@HomeScreenWidget` declarations into a
  typed Dart API, RemoteViews XML + Kotlin (Android) and SwiftUI + WidgetKit
  (iOS).
- Material icons become vector drawables of just the icons used; fonts are
  copied into `res/font` and the widget extension.
- CLI: `init` (adds the iOS widget extension to the Xcode project), `sync`,
  `doctor`, `clean`.

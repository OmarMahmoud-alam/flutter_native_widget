## 0.2.0

Less to write, less to set up. Upgrade both packages together, then run
`dart run build_runner build`.

- Declare data as variables of the widget class (`int count = 0;`) instead of
  `fields:`, which still works. `NWImagePath` is the type of images.
- `NWButton.filled('+', action: ...)` and `NWButton.icon(Icons.add, ...)`.
- `<Name>Widget.edit(...)`, `watch()`, and `clear(title: true)` for one value.
- Formats in text: `{steps:,}`, `{price:0.00}`, `{progress:%}`, `{at:HH:mm}`.
- `<Name>Widget.preview()` draws the widget inside the app.
- `NWAction.set`, `NWAction.cycle` and `NWCondition`s take `true` or `10`, not
  only text.
- A debug message when `initializeHomeWidgets()` was not called.
- **Changed:** what `read()` returns is no longer nullable where there is an
  initial value, so `data.count ?? 0` now warns about the unneeded `?? 0`. The
  `<Name>Data` classes are mutable and no longer `const`.

## 0.1.1

- Link the website (guide, video, examples) from pub.dev.
- README: when to use home_widget directly instead of this package.
- Screenshots and an example page on pub.dev.

## 0.1.0

First release. Home screen widgets for Android and iOS, written in Dart.

- Layout DSL: `NWColumn`, `NWRow`, `NWStack`, `NWBox`, `NWSpacer`, `NWText`,
  `NWRichText`, `NWImage`, `NWIcon`, `NWProgress` (bar and ring), `NWClock`,
  `NWAnalogClock`, `NWDateText`, `NWTimer`, `NWButton`, `NWIf`, `NWRepeat`,
  `NWList` (scrolls on Android 12+).
- Styles: light/dark colors, gradients, borders, radius, padding, font
  weights, italic, tabular digits, custom font files.
- Typed fields, timelines, Flutter widgets rendered to images.
- Native actions (increment, toggle, set, cycle) and Dart callbacks that run
  without opening the app.
- Per-copy options chosen by the user (`NWOption`) and data downloaded on a
  schedule with the app closed (`NWRefresh`).
- iOS Lock Screen sizes (`circular`, `rectangular`, `inline`).

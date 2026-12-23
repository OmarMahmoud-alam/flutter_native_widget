/// Ready-made widgets for `init` and `add`.
library;

class WidgetTemplate {
  /// Name of the class in [body], e.g. `PrayerTimes`.
  final String className;
  final String description;

  /// Everything after the `part` directive.
  final String body;

  /// Sends data to the widget, shown after the template is added.
  final String usage;
  final bool usesIcons;

  const WidgetTemplate({
    required this.className,
    required this.description,
    required this.body,
    required this.usage,
    this.usesIcons = false,
  });

  /// The whole file; [fileName] is its name without `.dart`.
  String source(String fileName) =>
      '''
${usesIcons ? "import 'package:flutter/material.dart' show Icons;\n" : ''}import 'package:flutter_native_widget/flutter_native_widget.dart';

part '$fileName.fnw.dart';

$body''';
}

const widgetTemplates = <String, WidgetTemplate>{
  'counter': WidgetTemplate(
    className: 'Counter',
    description: 'A number with + and − buttons',
    usage: 'await CounterWidget.edit((d) => d.count += 10);',
    body: r'''
@HomeScreenWidget(
  displayName: 'Counter',
  description: 'Tap + and − right on the home screen',
  layout: NWColumn(
    mainAxisAlignment: NWMainAxisAlignment.spaceBetween,
    children: [
      NWText('Counter', style: NWTextStyle(color: NWColor.secondaryLabel)),
      NWText(
        '{count}',
        style: NWTextStyle(size: 44, weight: NWFontWeight.bold),
      ),
      NWRow(
        spacing: 12,
        children: [
          NWButton.filled('−', action: NWAction.decrement('count', min: 0)),
          NWButton.filled('+', action: NWAction.increment('count')),
        ],
      ),
    ],
  ),
)
class Counter {
  int count = 0;
}
''',
  ),
  'clock': WidgetTemplate(
    className: 'Clock',
    description: 'Live time and date, also on the iOS Lock Screen',
    usage: '// Nothing to send: the system keeps the clock running.',
    body: r'''
@HomeScreenWidget(
  displayName: 'Clock',
  description: 'Live time and date',
  sizes: [NWSize.small, NWSize.medium, NWSize.circular, NWSize.inline],
  circularLayout: NWAnalogClock(size: 64),
  inlineLayout: NWDateText(pattern: 'EEE d MMM'),
  layout: NWColumn(
    mainAxisAlignment: NWMainAxisAlignment.center,
    spacing: 4,
    children: [
      NWClock(),
      NWDateText(
        pattern: 'EEE d MMM',
        style: NWTextStyle(color: NWColor.secondaryLabel),
      ),
    ],
  ),
)
class Clock {}
''',
  ),
  'countdown': WidgetTemplate(
    className: 'Countdown',
    description: 'Days, hours and seconds until an event',
    usage:
        "await CountdownWidget.save(event: 'Trip', "
        'at: DateTime.now().add(const Duration(hours: 5)));',
    body: r'''
@HomeScreenWidget(
  displayName: 'Countdown',
  description: 'Time left until an event',
  layout: NWColumn(
    mainAxisAlignment: NWMainAxisAlignment.center,
    spacing: 6,
    children: [
      NWText('{event}', maxLines: 1, style: NWTextStyle(size: 15)),
      NWIf(
        condition: NWCondition.notEmpty('at'),
        child: NWTimer(
          field: 'at',
          style: NWTextStyle(
            size: 32,
            weight: NWFontWeight.bold,
            monospacedDigits: true,
          ),
        ),
      ),
      NWText(
        '{at:d MMM, HH:mm}',
        style: NWTextStyle(size: 12, color: NWColor.secondaryLabel),
      ),
    ],
  ),
)
class Countdown {
  String event = 'Set an event in the app';
  DateTime? at;
}
''',
  ),
  'photo': WidgetTemplate(
    className: 'Photo',
    description: 'A picture, or any Flutter widget as an image',
    usage:
        'await PhotoWidget.renderImage(const FlutterLogo(), '
        'size: const Size(300, 300));',
    body: r'''
@HomeScreenWidget(
  displayName: 'Photo',
  description: 'A picture from the app',
  padding: NWInsets.zero,
  layout: NWStack(
    alignment: NWAlignment.bottomStart,
    children: [
      NWImage(field: 'image'),
      NWBox(
        padding: NWInsets.all(12),
        child: NWText('{caption}', style: NWTextStyle(size: 13)),
      ),
    ],
  ),
)
class Photo {
  NWImagePath image = '';
  String caption = 'No picture yet';
}
''',
  ),
  'progress': WidgetTemplate(
    className: 'Progress',
    description: 'A ring that fills up towards a goal',
    usage: 'await ProgressWidget.save(done: 0.75, steps: 7500);',
    body: r'''
@HomeScreenWidget(
  displayName: 'Progress',
  description: 'How far you are today',
  layout: NWColumn(
    mainAxisAlignment: NWMainAxisAlignment.center,
    spacing: 8,
    children: [
      NWStack(
        children: [
          NWProgress.circular(field: 'done', size: 80, thickness: 10),
          NWText(
            '{done:%}',
            style: NWTextStyle(size: 18, weight: NWFontWeight.bold),
          ),
        ],
      ),
      NWText(
        '{steps:,} steps',
        style: NWTextStyle(size: 13, color: NWColor.secondaryLabel),
      ),
    ],
  ),
)
class Progress {
  double done = 0;
  int steps = 0;
}
''',
  ),
  'quote': WidgetTemplate(
    className: 'Quote',
    description: 'A quote on a gradient',
    usage: "await QuoteWidget.save(text: 'Stay hungry.', author: 'S. Jobs');",
    body: r'''
@HomeScreenWidget(
  displayName: 'Quote',
  description: 'A few good words',
  sizes: [NWSize.medium, NWSize.small],
  padding: NWInsets.zero,
  layout: NWBox(
    expand: true,
    padding: NWInsets.all(16),
    gradient: NWGradient(colors: [NWColor('#1E3A8A'), NWColor('#7C3AED')]),
    child: NWColumn(
      spacing: 8,
      children: [
        NWText(
          '{text}',
          maxLines: 4,
          align: NWTextAlign.center,
          style: NWTextStyle(
            size: 17,
            weight: NWFontWeight.semibold,
            color: NWColor.white,
          ),
        ),
        NWText(
          '{author}',
          style: NWTextStyle(size: 12, color: NWColor('#C7D2FE')),
        ),
      ],
    ),
  ),
)
class Quote {
  String text = 'Small steps every day.';
  String author = '';
}
''',
  ),
  'tasks': WidgetTemplate(
    className: 'Tasks',
    description: 'A to-do list whose items are checked on the home screen',
    usage:
        "await TasksWidget.save(title: ['Buy bread', 'Call mom'], "
        'done: [false, true]);',
    usesIcons: true,
    body: r'''
@HomeScreenWidget(
  displayName: 'Tasks',
  description: 'Check them off from the home screen',
  sizes: [NWSize.medium, NWSize.large],
  layout: NWColumn(
    crossAxisAlignment: NWCrossAxisAlignment.stretch,
    spacing: 8,
    children: [
      NWText(
        'Tasks',
        style: NWTextStyle(size: 15, weight: NWFontWeight.semibold),
      ),
      NWRepeat(
        count: 4,
        spacing: 6,
        child: NWIf(
          condition: NWCondition.notEmpty('title#'),
          child: NWButton(
            action: NWAction.toggle('done#'),
            child: NWRow(
              spacing: 8,
              children: [
                NWIf(
                  condition: NWCondition.isTrue('done#'),
                  child: NWIcon(
                    Icons.check_circle,
                    size: 18,
                    color: NWColor.accent,
                  ),
                  orElse: NWIcon(
                    Icons.radio_button_unchecked,
                    size: 18,
                    sfSymbol: 'circle',
                    color: NWColor.secondaryLabel,
                  ),
                ),
                NWText('{title#}', maxLines: 1),
              ],
            ),
          ),
        ),
      ),
    ],
  ),
)
class Tasks {
  List<String> title = ['Add tasks from the app'];
  List<bool> done = [];
}
''',
  ),
  'weather': WidgetTemplate(
    className: 'Weather',
    description: 'Weather of a chosen city, downloaded with the app closed',
    usage:
        '// Nothing to send: it downloads from wttr.in every 30 minutes.\n'
        '// Put your own API in `refresh:` before you publish.',
    usesIcons: true,
    body: r'''
@HomeScreenWidget(
  displayName: 'Weather',
  description: 'Pick a city',
  sizes: [NWSize.small],
  options: [
    NWOption('city', label: 'City', choices: ['Cairo', 'London', 'Tokyo']),
  ],
  refresh: NWRefresh(
    url: 'https://wttr.in/{city}?format=j1',
    values: {
      'temp': 'current_condition.0.temp_C',
      'sky': 'current_condition.0.weatherDesc.0.value',
    },
  ),
  padding: NWInsets.zero,
  layout: NWBox(
    expand: true,
    padding: NWInsets.all(14),
    alignment: NWAlignment.topStart,
    gradient: NWGradient(colors: [NWColor('#2F80ED'), NWColor('#56CCF2')]),
    child: NWColumn(
      crossAxisAlignment: NWCrossAxisAlignment.start,
      mainAxisAlignment: NWMainAxisAlignment.spaceBetween,
      children: [
        NWRow(
          spacing: 4,
          children: [
            NWIcon(Icons.location_on, size: 14, color: NWColor.white),
            NWText('{city}', style: NWTextStyle(color: NWColor.white)),
          ],
        ),
        NWText(
          '{temp}°',
          style: NWTextStyle(size: 44, color: NWColor.white),
        ),
        NWText(
          '{sky}',
          maxLines: 1,
          style: NWTextStyle(size: 12, color: NWColor.white),
        ),
      ],
    ),
  ),
)
class Weather {
  String temp = '--';
  String sky = '';
}
''',
  ),
};

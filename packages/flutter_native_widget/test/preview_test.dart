import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_widget/flutter_native_widget.dart';
import 'package:flutter_native_widget/src/runtime/format.dart';
import 'package:flutter_test/flutter_test.dart';

const _definition = HomeScreenWidget(
  sizes: [NWSize.medium],
  layout: NWColumn(
    crossAxisAlignment: NWCrossAxisAlignment.stretch,
    children: [
      NWText('{count:,} glasses'),
      NWRow(
        spacing: 4,
        children: [
          NWButton.filled('+', action: NWAction.increment('count', by: 1000)),
          NWButton.icon(Icons.refresh, action: NWAction.set('count', 0)),
          NWSpacer(),
          NWProgress.circular(field: 'count', max: 10, size: 30),
        ],
      ),
      NWRepeat(
        count: 2,
        child: NWButton(
          action: NWAction.toggle('done#'),
          child: NWIf(
            condition: NWCondition.isTrue('done#'),
            child: NWText('yes#'),
            orElse: NWText('no#'),
          ),
        ),
      ),
      NWBox(expand: true, child: NWClock()),
    ],
  ),
);

const _initial = {'count': '1500', 'done0': 'false', 'done1': 'true'};

void main() {
  final stored = <String, Object?>{};

  setUp(() {
    stored.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('home_widget'), (
          call,
        ) async {
          final arguments = call.arguments as Map?;
          switch (call.method) {
            case 'saveWidgetData':
              stored[arguments!['id'] as String] = arguments['data'];
              return true;
            case 'getWidgetData':
              return stored[arguments!['id']] ?? arguments['defaultValue'];
          }
          return true;
        });
  });

  Future<void> pump(WidgetTester tester, NWSize? size) async {
    await FlutterNativeWidget.configure(
      widgets: const [WidgetSpec(name: 'Water', initialValues: _initial)],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: NWPreview(
            definition: _definition,
            name: 'Water',
            initialValues: _initial,
            size: size,
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('draws every size with the initial values', (tester) async {
    await pump(tester, NWSize.medium);
    expect(find.text('1,500 glasses'), findsOneWidget);
    expect(find.text('no0'), findsOneWidget);
    expect(find.text('yes1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('buttons run their actions and the preview follows', (
    tester,
  ) async {
    await pump(tester, null);
    await tester.tap(find.text('+'));
    await tester.pumpAndSettle();
    expect(stored['fnw.Water.count'], '2500');
    expect(find.text('2,500 glasses'), findsOneWidget);

    await tester.tap(find.text('no0'));
    await tester.pumpAndSettle();
    expect(find.text('yes0'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pumpAndSettle();
    expect(find.text('0 glasses'), findsOneWidget);
  });

  testWidgets('watch gives each listener the value now, then changes', (
    tester,
  ) async {
    final stream = FlutterNativeWidget.watch(
      'Water',
      () => FlutterNativeWidget.read('Water', 'count'),
    );
    final first = <String?>[];
    final second = <String?>[];
    final a = stream.listen(first.add);
    await tester.pump();
    await FlutterNativeWidget.save('Water', {'count': '7'});
    await FlutterNativeWidget.save('Other', {'count': '9'});
    await tester.pump();
    final b = stream.listen(second.add);
    await tester.pump();
    expect(first, ['1500', '7']);
    expect(second, ['7']);

    // A button on the home screen changes the store behind the app's back.
    stored['fnw.Water.count'] = '8';
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(first.last, '8');
    unawaited(a.cancel());
    unawaited(b.cancel());
  });

  test('formats', () {
    expect(formatValue('12500', ','), '12,500');
    expect(formatValue('0.756', '0.0%'), '75.6%');
    expect(formatValue('—', ','), '—');
    expect(
      formatDate(DateTime(2026, 3, 5, 18, 7), 'EEE d MMM, HH:mm'), //
      'Thu 5 Mar, 18:07',
    );
    expect(
      formatDate(DateTime(2026, 3, 5, 0, 7), "h:mm a 'at' yy"), //
      '12:07 AM at 26',
    );
  });
}

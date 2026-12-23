import 'package:flutter_native_widget_gen/src/config.dart';
import 'package:flutter_native_widget_gen/src/emit/android_emitter.dart';
import 'package:flutter_native_widget_gen/src/emit/dart_emitter.dart';
import 'package:flutter_native_widget_gen/src/ir.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  group('variables of the class', () {
    test('give fields their type and initial value', () async {
      final w = await readWidget('''
const layout = NWText('{count} {title}');
@HomeScreenWidget(fields: [NWField.string('extra', initial: 'x')], layout: layout)
class Everything {
  int count = -3;
  double ratio = 1;
  String title = 'a' "b\\'";
  bool on = true;
  DateTime? at;
  NWImagePath photo = '';
  int? maybe;
  late String later;
  static int ignored = 4;
  int get alsoIgnored => 5;
}
''');
      expect(
        {for (final f in w.fields) f.key: f.type},
        {
          'extra': FieldType.string,
          'count': FieldType.integer,
          'ratio': FieldType.decimal,
          'title': FieldType.string,
          'on': FieldType.boolean,
          'at': FieldType.dateTime,
          'photo': FieldType.image,
          'maybe': FieldType.integer,
          'later': FieldType.string,
        },
      );
      expect(w.initialValues, {
        'extra': 'x',
        'count': '-3',
        'ratio': '1.0',
        'title': "ab'",
        'on': 'true',
        'at': '',
        'photo': '',
        'maybe': '',
        'later': '',
      });
    });

    test('lists take their length from the layout', () async {
      final w = await readWidget('''
@HomeScreenWidget(
  layout: NWColumn(children: [
    NWText('{tag1}'),
    NWRepeat(count: 3, child: NWIf(
      condition: NWCondition.isTrue('done#'),
      child: NWButton.filled('{title#}', action: NWAction.toggle('done#')),
    )),
  ]),
)
class Tasks {
  List<String> title = ['First'];
  List<bool> done = [];
  List<String> tag = [];
  List<int> fixed = [1, 2];
}
''');
      expect(w.initialValues, {
        'title0': 'First', 'title1': '', 'title2': '', //
        'done0': 'false', 'done1': 'false', 'done2': 'false',
        'tag0': '', 'tag1': '',
        'fixed0': '1', 'fixed1': '2',
      });
      expect(
        WidgetIR.fromJson(w.toJson()).initialValues,
        w.initialValues,
        reason: 'survives the cache',
      );
    });

    test('mistakes', () async {
      Future<String> error(String variable) => errorOf('''
int f() => 1;
@HomeScreenWidget(layout: NWText('x'))
class A { $variable }
''');
      expect(await error('Map<int, int> m = {};'), contains('cannot store'));
      expect(await error('int n = f();'), contains('must be a plain value'));
      expect(await error('int update = 1;'), contains('reserved'));
      expect(await error('List<String> l = [];'), contains('is unknown'));
    });
  });

  test('typed values in actions and conditions', () async {
    final w = await readWidget('''
@HomeScreenWidget(
  layout: NWColumn(children: [
    NWButton.filled('a', action: NWAction.set('on', true)),
    NWButton.filled('b', action: NWAction.cycle('n', [1, 2])),
    NWButton.filled('c', action: NWAction.set('d', 2)),
    NWButton.filled('d', action: NWAction.set('n', '7')),
    NWIf(condition: NWCondition.greaterThan('n', 4.5), child: NWText('')),
  ]),
)
class A { bool on = false; int n = 0; double d = 0; }
''');
    expect(w.layout.children[0].action.value, 'true');
    expect(w.layout.children[1].action.values, ['1', '2']);
    expect(w.layout.children[2].action.value, '2.0');
    expect(w.layout.children[3].action.value, '7');
    expect(w.layout.children[4].condition.value, '4.5');
    expect(
      await errorOf('''
@HomeScreenWidget(layout: NWButton.filled('a', action: NWAction.set('on', 1)))
class A { bool on = false; }
'''),
      contains('needs a value of type bool'),
    );
  });

  test('NWButton.filled is a box with a text', () async {
    final w = await readWidget('''
@HomeScreenWidget(layout: NWButton.filled('Go', action: NWAction.openApp()))
class A {}
''');
    final box = w.layout.children.single;
    expect(box.type, 'box');
    expect(box.insets('padding').start, 16);
    expect(box.children.single.prop<String>('text'), 'Go');
  });

  test('suggests the name a typo was meant to be', () async {
    expect(
      await errorOf('''
@HomeScreenWidget(layout: NWText('{cuont}'))
class A { int count = 0; String title = ''; }
'''),
      contains('Did you mean `count`?'),
    );
  });

  group('formats', () {
    test('formatValue', () {
      expect(formatValue('12500', ','), '12,500');
      expect(formatValue('-1234567.5', ','), '-1,234,567.5');
      expect(formatValue('100', ','), '100');
      expect(formatValue('3.5', '0.00'), '3.50');
      expect(formatValue('1234.5', ',0.00'), '1,234.50');
      expect(formatValue('0.75', '%'), '75%');
      expect(formatValue('0.756', '0.0%'), '75.6%');
      expect(formatValue('—', ','), '—');
    });

    test('are checked against the type and used in the first frame', () async {
      final w = await readWidget('''
@HomeScreenWidget(layout: NWText('{steps:,} at {at:HH:mm}'))
class A { int steps = 12500; DateTime? at; }
''');
      final out = emitAndroid(
        [w],
        const ProjectConfig(
          root: '/tmp/app',
          iosAppGroup: null,
          iosDeploymentTarget: '16.0',
          androidNamespace: 'com.example.app',
          androidMainActivity: 'com.example.app.MainActivity',
        ),
      );
      expect(
        out.files['res/layout/fnw_a_main.xml'],
        contains('android:text="12,500 at "'),
      );
      expect(
        await errorOf('''
@HomeScreenWidget(layout: NWText('{on:,}'))
class A { bool on = false; }
'''),
        contains('does not format the boolean'),
      );
      expect(
        await errorOf('''
@HomeScreenWidget(layout: NWText('{n:HH:mm}'))
class A { int n = 0; }
'''),
        contains('Numbers take'),
      );
    });
  });

  test(
    'the Dart API reads non-null values, edits, watches and clears',
    () async {
      final library = await readSource('''
@HomeScreenWidget(layout: NWRepeat(count: 2, child: NWText('{count} {at} {title#}')))
class A { int count = 5; DateTime? at; List<String> title = []; }
''');
      final part = emitDartPart(library, 'widgets.dart');
      expect(part, contains('  int count;'));
      expect(part, contains('  DateTime? at;'));
      expect(part, contains('  List<String> title;'));
      expect(part, contains("int.parse(initialValues['count']!)"));
      expect(part, contains('static Future<AData> edit('));
      expect(part, contains('static Stream<AData> watch()'));
      expect(part, contains('bool title = false,'));
      expect(part, contains(r'const _$fnwADefinition = HomeScreenWidget('));
    },
  );
}

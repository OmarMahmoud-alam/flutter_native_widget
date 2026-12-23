import 'package:flutter_native_widget_gen/src/project/main_dart.dart';
import 'package:flutter_native_widget_gen/src/templates.dart';
import 'package:test/test.dart';

import 'support.dart';

void main() {
  group('addInitializeCall', () {
    test('a new Flutter app', () {
      expect(
        addInitializeCall('''
import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}
'''),
        '''
import 'package:flutter/material.dart';
import 'home_widgets.g.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeHomeWidgets();
  runApp(const MyApp());
}
''',
      );
    });

    test('an arrow main', () {
      expect(
        addInitializeCall('''
import 'package:flutter/material.dart';

void main() => runApp(const MyApp());
'''),
        '''
import 'package:flutter/material.dart';
import 'home_widgets.g.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeHomeWidgets();
  runApp(const MyApp());
}
''',
      );
    });

    test('goes after a binding that is already set up', () {
      final result = addInitializeCall('''
import 'package:flutter/material.dart';

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized(); // splash
  await Firebase.initializeApp();
  runApp(const MyApp());
}
''')!;
      expect(
        result,
        contains(
          'ensureInitialized();\n  await initializeHomeWidgets(); // splash\n'
          '  await Firebase',
        ),
      );
      expect('ensureInitialized'.allMatches(result), hasLength(1));
      expect('async'.allMatches(result), hasLength(1));
    });

    test('does nothing the second time', () {
      final once = addInitializeCall('''
import 'a.dart';
void main() { runApp(const MyApp()); }
''')!;
      expect(addInitializeCall(once), same(once));
    });

    test('leaves unusual mains alone', () {
      expect(
        addInitializeCall('''
import 'a.dart';
void main() {
  runZonedGuarded(() { WidgetsFlutterBinding.ensureInitialized(); }, log);
}
'''),
        isNull,
      );
      expect(
        addInitializeCall('''
import 'a.dart';
void main() {
  if (kIsWeb) { WidgetsFlutterBinding.ensureInitialized(); }
  runApp(const MyApp());
}
'''),
        isNull,
      );
      expect(addInitializeCall("import 'a.dart';"), isNull);
    });
  });

  group('ready-made widgets', () {
    for (final MapEntry(:key, :value) in widgetTemplates.entries) {
      test(key, () async {
        // The test DSL has no Flutter, so stand in for `Icons`.
        final w = await readWidget('''
class IconData {
  final int codePoint;
  final String? fontFamily;
  const IconData(this.codePoint, {this.fontFamily});
}
class Icons {
  static const check_circle = IconData(0xe156, fontFamily: 'MaterialIcons');
  static const radio_button_unchecked = IconData(0xe504, fontFamily: 'MaterialIcons');
  static const location_on = IconData(0xe3ab, fontFamily: 'MaterialIcons');
}
${value.body}''');
        expect(w.name, value.className);
      });
    }
  });
}

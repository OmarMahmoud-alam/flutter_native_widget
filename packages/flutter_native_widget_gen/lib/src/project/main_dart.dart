import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';

const _init = 'initializeHomeWidgets';

/// Adds the import and the `await initializeHomeWidgets()` call to the
/// source of `lib/main.dart`.
///
/// Returns [source] itself when the call is already there, and `null` when
/// `main` is written in a way that is not safe to edit (the binding is set up
/// in another function or zone, or there is no plain `main`).
String? addInitializeCall(String source) {
  final unit = parseString(content: source, throwIfDiagnostics: false).unit;
  final main = unit.declarations
      .whereType<FunctionDeclaration>()
      .where((f) => f.name.lexeme == 'main')
      .firstOrNull;
  if (main == null) return null;
  final body = main.functionExpression.body;
  final bodySource = body.toSource();
  if (bodySource.contains('$_init(')) return source;
  if (bodySource.contains('runZonedGuarded')) return null;
  if (body is! BlockFunctionBody && body is! ExpressionFunctionBody) {
    return null;
  }

  final edits = <(int, int, String)>[];

  final returnType = main.returnType;
  if (returnType == null) {
    edits.add((main.name.offset, main.name.offset, 'Future<void> '));
  } else if (returnType.toSource() == 'void') {
    edits.add((returnType.offset, returnType.end, 'Future<void>'));
  }
  if (!body.isAsynchronous && body is BlockFunctionBody) {
    edits.add((body.offset, body.offset, 'async '));
  }

  const binding = 'WidgetsFlutterBinding.ensureInitialized();';
  if (body is ExpressionFunctionBody) {
    // A literal copy keeps the comments and layout of the expression.
    final expression = source.substring(
      body.expression.offset,
      body.expression.end,
    );
    edits.add((
      body.offset,
      body.end,
      'async {\n  $binding\n  await $_init();\n  $expression;\n}',
    ));
  } else if (body is BlockFunctionBody) {
    final statements = body.block.statements;
    final setup = statements
        .where((s) => s.toSource().contains('ensureInitialized('))
        .toList();
    if (setup.length > 1) return null;
    if (setup.isEmpty) {
      final at = body.block.leftBracket.end;
      edits.add((at, at, '\n  $binding\n  await $_init();'));
    } else {
      final statement = setup.single;
      if (statement is! ExpressionStatement &&
          statement is! VariableDeclarationStatement) {
        return null;
      }
      edits.add((statement.end, statement.end, '\n  await $_init();'));
    }
  }

  const import = "import 'home_widgets.g.dart';";
  if (!source.contains('home_widgets.g.dart')) {
    final last = unit.directives.whereType<ImportDirective>().lastOrNull;
    if (last == null) return null;
    edits.add((last.end, last.end, '\n$import'));
  }

  var result = source;
  for (final (start, end, text) in edits..sort((a, b) => b.$1 - a.$1)) {
    result = result.replaceRange(start, end, text);
  }
  return result;
}

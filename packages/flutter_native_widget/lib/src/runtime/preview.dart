import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../dsl/actions.dart';
import '../dsl/annotation.dart';
import '../dsl/nodes.dart';
import '../dsl/style.dart';
import 'format.dart';
import 'protocol.dart';
import 'runtime.dart';

/// A home screen widget drawn by Flutter, inside the app.
///
/// Use the generated `<Name>Widget.preview()`:
///
/// ```dart
/// runApp(MaterialApp(home: Scaffold(body: Center(
///   child: CounterWidget.preview(size: NWSize.medium),
/// ))));
/// ```
///
/// With `dart run build_runner watch` running, a saved change of the layout
/// shows after a hot reload. It shows the values the app saved, and its
/// buttons run their native actions and callbacks for real.
///
/// The home screen itself is drawn by Android and iOS, so expect small
/// differences (fonts, line heights). Custom fonts are not loaded, dates are
/// in English and `NWOption`s show their initial choice.
class NWPreview extends StatefulWidget {
  final HomeScreenWidget definition;

  /// Storage name of the widget.
  final String name;
  final Map<String, String> initialValues;

  /// Defaults to the first of the widget's sizes.
  final NWSize? size;

  const NWPreview({
    super.key,
    required this.definition,
    required this.name,
    this.initialValues = const {},
    this.size,
  });

  /// Typical size of a widget on a phone, in logical pixels.
  static Size sizeOf(NWSize size) => switch (size) {
    NWSize.small => const Size(158, 158),
    NWSize.medium => const Size(338, 158),
    NWSize.large => const Size(338, 354),
    NWSize.circular => const Size(76, 76),
    NWSize.rectangular => const Size(172, 76),
    NWSize.inline => const Size(234, 26),
  };

  @override
  State<NWPreview> createState() => _NWPreviewState();
}

class _NWPreviewState extends State<NWPreview> {
  Map<String, String> _stored = const {};
  StreamSubscription<Map<String, String>>? _values;
  Timer? _clock;

  @override
  void initState() {
    super.initState();
    _listen();
    // For clocks and timers.
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  void _listen() {
    _values?.cancel();
    final keys = [...widget.initialValues.keys];
    final name = widget.name;
    _values = FlutterNativeWidget.watch(name, () async {
      final values = <String, String>{};
      try {
        for (final key in keys) {
          final value = await FlutterNativeWidget.read(name, key);
          if (value != null) values[key] = value;
        }
      } on MissingPluginException {
        // Desktop, web or a test: show the initial values.
      }
      return values;
    }).listen((values) => setState(() => _stored = values));
  }

  @override
  void didUpdateWidget(NWPreview old) {
    super.didUpdateWidget(old);
    if (old.name != widget.name ||
        !_sameKeys(old.initialValues, widget.initialValues)) {
      _listen();
    }
  }

  static bool _sameKeys(Map<String, String> a, Map<String, String> b) =>
      a.length == b.length && a.keys.every(b.containsKey);

  @override
  void dispose() {
    _values?.cancel();
    _clock?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.definition;
    final size = widget.size ?? d.sizes.first;
    final layout =
        switch (size) {
          NWSize.small => d.smallLayout,
          NWSize.medium => d.mediumLayout,
          NWSize.large => d.largeLayout,
          NWSize.circular => d.circularLayout,
          NWSize.rectangular => d.rectangularLayout,
          NWSize.inline => d.inlineLayout,
        } ??
        d.layout;
    final onLockScreen = size.index >= NWSize.circular.index;
    final renderer = _Renderer(
      dark: Theme.of(context).brightness == Brightness.dark,
      widgetName: widget.name,
      values: {...widget.initialValues, ..._stored},
    );
    return SizedBox.fromSize(
      size: NWPreview.sizeOf(size),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: onLockScreen ? null : renderer.color(d.background),
          borderRadius: BorderRadius.circular(onLockScreen ? 0 : 22),
          boxShadow: [
            if (!onLockScreen)
              const BoxShadow(color: Color(0x33000000), blurRadius: 12),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(onLockScreen ? 0 : 22),
          child: MediaQuery.withNoTextScaling(
            child: DefaultTextStyle(
              style: TextStyle(color: renderer.color(NWColor.label)),
              child: Padding(
                padding: onLockScreen ? EdgeInsets.zero : _insets(d.padding),
                child: renderer.root(layout),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

EdgeInsetsGeometry _insets(NWInsets i) =>
    EdgeInsetsDirectional.fromSTEB(i.start, i.top, i.end, i.bottom);

AlignmentDirectional _alignment(NWAlignment a) => switch (a) {
  NWAlignment.topStart => AlignmentDirectional.topStart,
  NWAlignment.topCenter => AlignmentDirectional.topCenter,
  NWAlignment.topEnd => AlignmentDirectional.topEnd,
  NWAlignment.centerStart => AlignmentDirectional.centerStart,
  NWAlignment.center => AlignmentDirectional.center,
  NWAlignment.centerEnd => AlignmentDirectional.centerEnd,
  NWAlignment.bottomStart => AlignmentDirectional.bottomStart,
  NWAlignment.bottomCenter => AlignmentDirectional.bottomCenter,
  NWAlignment.bottomEnd => AlignmentDirectional.bottomEnd,
};

class _Renderer {
  final bool dark;
  final String widgetName;
  final Map<String, String> values;

  /// Replaces `#` inside NWRepeat and NWList.
  final int? index;

  const _Renderer({
    required this.dark,
    required this.widgetName,
    required this.values,
    this.index,
  });

  _Renderer _at(int index) => _Renderer(
    dark: dark,
    widgetName: widgetName,
    values: values,
    index: index,
  );

  String _sub(String text) =>
      index == null ? text : text.replaceAll('#', '$index');

  String _value(String key) => values[_sub(key)] ?? '';

  double _number(String key) => double.tryParse(_value(key)) ?? 0;

  DateTime? _date(String key) {
    final millis = int.tryParse(_value(key));
    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  }

  String _text(String template) => resolveTemplate(_sub(template), _value);

  Color color(NWColor c) {
    var hex = (dark ? c.dark ?? c.light : c.light).replaceFirst('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    return Color(int.tryParse(hex, radix: 16) ?? 0xFFFF00FF);
  }

  Widget root(NWNode n) => switch (n) {
    // Fill the widget, so the main axis alignment has room to act.
    NWColumn() || NWRow() => SizedBox.expand(child: node(n, fill: true)),
    NWStack(:final alignment) || NWBox(:final alignment) => Align(
      alignment: _alignment(alignment),
      child: node(n),
    ),
    _ => Center(child: node(n)),
  };

  Widget node(NWNode n, {bool fill = false}) => switch (n) {
    NWColumn() => _flex(
      Axis.vertical,
      n.children,
      n.mainAxisAlignment,
      n.crossAxisAlignment,
      n.spacing,
      fill,
    ),
    NWRow() => _flex(
      Axis.horizontal,
      n.children,
      n.mainAxisAlignment,
      n.crossAxisAlignment,
      n.spacing,
      fill,
    ),
    NWStack() => Stack(
      alignment: _alignment(n.alignment),
      children: [for (final c in n.children) node(c)],
    ),
    NWBox() => _box(n),
    NWSpacer() => const SizedBox.shrink(),
    NWText() => Text(
      _text(n.text),
      style: _style(n.style),
      maxLines: n.maxLines,
      overflow: n.maxLines == null ? null : TextOverflow.ellipsis,
      textAlign: _textAlign(n.align),
    ),
    NWRichText() => Text.rich(
      TextSpan(
        children: [
          for (final s in n.spans)
            TextSpan(
              text: _text(s.text),
              style: _style(
                NWTextStyle(
                  size: s.size ?? n.style.size,
                  weight: s.weight ?? n.style.weight,
                  color: s.color ?? n.style.color,
                  italic: s.italic ?? n.style.italic,
                  monospacedDigits: n.style.monospacedDigits,
                ),
              ),
            ),
        ],
      ),
      maxLines: n.maxLines,
      overflow: n.maxLines == null ? null : TextOverflow.ellipsis,
      textAlign: _textAlign(n.align),
    ),
    NWImage() => _image(n),
    NWIcon() => _icon(n.icon, n.size, n.color ?? NWColor.label),
    NWProgress() => _progress(n),
    NWClock() => Text(
      formatDate(
        DateTime.now(),
        '${n.use24Hour == false ? 'h' : 'HH'}:mm${n.showSeconds ? ':ss' : ''}',
      ),
      style: _style(n.style),
      textAlign: _textAlign(n.align),
    ),
    NWAnalogClock() => CustomPaint(
      size: Size.square(n.size),
      painter: _ClockPainter(n, DateTime.now(), color),
    ),
    NWDateText() => Text(
      switch (n.field == null ? DateTime.now() : _date(n.field!)) {
        final date? => formatDate(date, n.pattern),
        null => '',
      },
      style: _style(n.style),
      textAlign: _textAlign(n.align),
    ),
    NWTimer() => Text(
      _elapsed(_date(n.field)),
      style: _style(n.style),
      textAlign: _textAlign(n.align),
    ),
    NWButton() => _button(n),
    NWIf() =>
      _check(n.condition)
          ? node(n.child, fill: fill)
          : n.orElse == null
          ? const SizedBox.shrink()
          : node(n.orElse!, fill: fill),
    NWRepeat() => _flex(
      n.horizontal ? Axis.horizontal : Axis.vertical,
      List.filled(n.count, n.child),
      NWMainAxisAlignment.start,
      NWCrossAxisAlignment.stretch,
      n.spacing,
      false,
      repeated: true,
    ),
    NWList() => ListView.separated(
      padding: EdgeInsets.zero,
      itemCount: n.count,
      itemBuilder: (_, i) => _at(i).node(n.child),
      separatorBuilder: (_, _) => SizedBox(height: n.spacing),
    ),
    _ => Text('${n.runtimeType}'),
  };

  Widget _flex(
    Axis axis,
    List<NWNode> children,
    NWMainAxisAlignment main,
    NWCrossAxisAlignment cross,
    double spacing,
    bool fill, {
    bool repeated = false,
  }) {
    final flex = Flex(
      direction: axis,
      mainAxisSize:
          fill ||
              main == NWMainAxisAlignment.spaceBetween ||
              children.any(_grows)
          ? MainAxisSize.max
          : MainAxisSize.min,
      spacing: spacing,
      mainAxisAlignment: switch (main) {
        NWMainAxisAlignment.start => MainAxisAlignment.start,
        NWMainAxisAlignment.center => MainAxisAlignment.center,
        NWMainAxisAlignment.end => MainAxisAlignment.end,
        NWMainAxisAlignment.spaceBetween => MainAxisAlignment.spaceBetween,
      },
      crossAxisAlignment: switch (cross) {
        NWCrossAxisAlignment.start => CrossAxisAlignment.start,
        NWCrossAxisAlignment.center => CrossAxisAlignment.center,
        NWCrossAxisAlignment.end => CrossAxisAlignment.end,
        NWCrossAxisAlignment.stretch => CrossAxisAlignment.stretch,
      },
      children: [
        for (final (i, c) in children.indexed)
          if (c is NWSpacer)
            Spacer(flex: c.flex)
          else if (_grows(c))
            Expanded(child: (repeated ? _at(i) : this).node(c))
          else if (axis == Axis.horizontal && _wraps(c))
            Flexible(child: (repeated ? _at(i) : this).node(c))
          else
            (repeated ? _at(i) : this).node(c),
      ],
    );
    // A stretching row is as tall as its tallest child.
    return axis == Axis.horizontal &&
            cross == NWCrossAxisAlignment.stretch &&
            !fill
        ? IntrinsicHeight(child: flex)
        : flex;
  }

  static bool _grows(NWNode n) =>
      n is NWSpacer || n is NWList || (n is NWBox && n.expand);

  /// Children of a row that shrink instead of overflowing.
  static bool _wraps(NWNode n) =>
      n is NWText ||
      n is NWRichText ||
      n is NWColumn ||
      n is NWDateText ||
      n is NWIf ||
      (n is NWProgress && !n.circular);

  Widget _box(NWBox n) {
    final gradient = n.gradient;
    final alignment = _alignment(n.alignment);
    return Container(
      width: n.width ?? (n.expand ? double.infinity : null),
      height: n.height ?? (n.expand ? double.infinity : null),
      padding: _insets(n.padding),
      decoration: BoxDecoration(
        color: gradient == null && n.color != null ? color(n.color!) : null,
        gradient: gradient == null
            ? null
            : LinearGradient(
                colors: [for (final c in gradient.colors) color(c)],
                begin: _alignment(gradient.begin),
                end: _alignment(gradient.end),
              ),
        border: n.borderColor == null
            ? null
            : Border.all(color: color(n.borderColor!), width: n.borderWidth),
        borderRadius: BorderRadius.circular(n.radius),
      ),
      child: n.child == null
          ? null
          : Align(
              alignment: alignment,
              widthFactor: n.width == null && !n.expand ? 1 : null,
              heightFactor: n.height == null && !n.expand ? 1 : null,
              child: node(n.child!),
            ),
    );
  }

  Widget _image(NWImage n) {
    final path = _value(n.field);
    if (path.isEmpty) return SizedBox(width: n.width, height: n.height);
    return Image.file(
      File(path),
      width: n.width,
      height: n.height,
      fit: switch (n.fit) {
        NWImageFit.contain => BoxFit.contain,
        NWImageFit.cover => BoxFit.cover,
        NWImageFit.fill => BoxFit.fill,
      },
      errorBuilder: (_, _, _) => SizedBox(width: n.width, height: n.height),
    );
  }

  Widget _icon(Object icon, double size, NWColor c) =>
      Icon(icon as IconData, size: size, color: color(c));

  Widget _progress(NWProgress n) {
    final value = n.max <= 0 ? 0.0 : (_number(n.field) / n.max).clamp(0.0, 1.0);
    final main = color(n.color ?? const NWColor('#007AFF', dark: '#0A84FF'));
    final track = color(
      n.trackColor ?? const NWColor('#336C6C70', dark: '#40AEAEB2'),
    );
    if (!n.circular) {
      return LinearProgressIndicator(
        value: value,
        color: main,
        backgroundColor: track,
        minHeight: 4,
        borderRadius: BorderRadius.circular(2),
      );
    }
    return Padding(
      padding: EdgeInsets.all(n.thickness / 2),
      child: SizedBox.square(
        dimension: n.size - n.thickness,
        child: CircularProgressIndicator(
          value: value,
          color: main,
          backgroundColor: track,
          strokeWidth: n.thickness,
          strokeCap: StrokeCap.round,
        ),
      ),
    );
  }

  Widget _button(NWButton n) {
    final foreground = n.foreground ?? NWColor.white;
    final Widget child;
    if (n.child case final custom?) {
      child = node(custom);
    } else {
      child = Container(
        width: n.width,
        height: n.height,
        padding: n.label != null && n.width == null
            ? const EdgeInsets.symmetric(horizontal: 16)
            : null,
        decoration: BoxDecoration(
          color: color(n.color ?? NWColor.accent),
          borderRadius: BorderRadius.circular(n.radius),
        ),
        child: Align(
          widthFactor: n.width == null ? 1 : null,
          child: n.label != null
              ? Text(
                  _text(n.label!),
                  maxLines: 1,
                  style: _style(
                    NWTextStyle(
                      size: n.fontSize,
                      weight: NWFontWeight.semibold,
                      color: foreground,
                    ),
                  ),
                )
              : _icon(n.iconData!, n.fontSize, foreground),
        ),
      );
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _run(n.action),
      child: child,
    );
  }

  /// Does what the widget would. Opening the app has nothing to do here.
  void _run(NWAction a) {
    if (a.kind == NWActionKind.openApp) return;
    final value = a.value == null ? null : _sub('${a.value}');
    final uri = Uri(
      scheme: fnwScheme,
      host: a.kind == NWActionKind.callback ? 'callback' : 'action',
      queryParameters: a.kind == NWActionKind.callback
          ? {'w': widgetName, 'n': _sub(a.key), 'p': ?value}
          : {
              'w': widgetName,
              'k': _sub(a.key),
              'op': switch (a.kind) {
                NWActionKind.increment => 'inc',
                NWActionKind.decrement => 'dec',
                _ => a.kind.name,
              },
              'by': '${a.by}',
              if (a.min != null) 'min': '${a.min}',
              if (a.max != null) 'max': '${a.max}',
              'v': ?value,
              if (a.values != null)
                'vs': jsonEncode([for (final v in a.values!) '$v']),
            },
    );
    unawaited(FlutterNativeWidget.handleUri(uri));
  }

  bool _check(NWCondition c) {
    final value = _value(c.key);
    final other = c.value;
    return switch (c.kind) {
      NWConditionKind.isTrue => value == 'true',
      NWConditionKind.isFalse => value != 'true',
      NWConditionKind.isEmpty => value.isEmpty,
      NWConditionKind.notEmpty => value.isNotEmpty,
      NWConditionKind.equals =>
        other is num
            ? double.tryParse(value) == other.toDouble()
            : value == '$other',
      NWConditionKind.greaterThan =>
        _number(c.key) > (double.tryParse('$other') ?? 0),
    };
  }

  static String _elapsed(DateTime? target) {
    if (target == null) return '0:00';
    final seconds = target.difference(DateTime.now()).inSeconds.abs();
    String two(int n) => '$n'.padLeft(2, '0');
    final hours = seconds ~/ 3600;
    final minutes = seconds ~/ 60 % 60;
    return hours > 0
        ? '$hours:${two(minutes)}:${two(seconds % 60)}'
        : '$minutes:${two(seconds % 60)}';
  }

  static TextAlign _textAlign(NWTextAlign a) => switch (a) {
    NWTextAlign.start => TextAlign.start,
    NWTextAlign.center => TextAlign.center,
    NWTextAlign.end => TextAlign.end,
  };

  TextStyle _style(NWTextStyle s) => TextStyle(
    fontSize: s.size,
    height: 1.2,
    color: color(s.color ?? NWColor.label),
    fontStyle: s.italic ? FontStyle.italic : null,
    fontWeight: switch (s.weight) {
      NWFontWeight.light => FontWeight.w300,
      NWFontWeight.regular => FontWeight.w400,
      NWFontWeight.medium => FontWeight.w500,
      NWFontWeight.semibold => FontWeight.w600,
      NWFontWeight.bold => FontWeight.w700,
    },
    fontFeatures: [if (s.monospacedDigits) const FontFeature.tabularFigures()],
  );
}

class _ClockPainter extends CustomPainter {
  final NWAnalogClock clock;
  final DateTime now;
  final Color Function(NWColor) color;

  _ClockPainter(this.clock, this.now, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    canvas.translate(r, r);
    canvas.drawCircle(Offset.zero, r, Paint()..color = color(clock.face));
    if (clock.border case final border?) {
      canvas.drawCircle(
        Offset.zero,
        r - r * 0.02,
        Paint()
          ..color = color(border)
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.04,
      );
    }
    void line(double turns, double from, double to, double width, NWColor c) {
      final angle = turns * 2 * math.pi;
      final direction = Offset(math.sin(angle), -math.cos(angle));
      canvas.drawLine(
        direction * from * r,
        direction * to * r,
        Paint()
          ..color = color(c)
          ..strokeWidth = width * r
          ..strokeCap = StrokeCap.round,
      );
    }

    for (var i = 0; i < 12; i++) {
      if (clock.allTicks || i % 3 == 0) {
        line(i / 12, 0.82, 0.9, 0.03, clock.ticks);
      }
    }
    final minutes = now.minute / 60;
    line((now.hour % 12 + minutes) / 12, 0, 0.5, 0.07, clock.hands);
    line(minutes, 0, 0.75, 0.05, clock.hands);
    if (clock.secondHand case final second?) {
      line(now.second / 60, -0.12, 0.8, 0.025, second);
    }
  }

  @override
  bool shouldRepaint(_ClockPainter old) =>
      old.now.second != now.second || old.clock != clock;
}

import 'dart:io' show Platform;

import 'package:material_ui/material_ui.dart';

import 'i18n.dart';

String get appFont => switch (language) {
  AppLanguage.ko => Platform.isMacOS ? 'Apple SD Gothic Neo' : 'Malgun Gothic',
  AppLanguage.ja => Platform.isMacOS ? 'Hiragino Sans' : 'Yu Gothic UI',
  AppLanguage.en => Platform.isMacOS ? '.AppleSystemUIFont' : 'Segoe UI',
};

const appFontFallback = [
  'Apple SD Gothic Neo',
  'Malgun Gothic',
  'Hiragino Sans',
  'Yu Gothic UI',
];

const ink = Color(0xff10101e),
    panel = Color(0xff1b1c30),
    raised = Color(0xff292a40),
    line = Color(0xff393b56),
    mint = Color(0xffa8b7ff),
    blue = Color(0xff657de9),
    green = Color(0xff48af61),
    coral = Color(0xffff686b),
    gold = Color(0xffffdf48),
    muted = Color(0xffadaec6),
    red = Color(0xffff8184);
String digits(int value) => value.toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
  (m) => '${m[1]},',
);

Widget label(
  String value, {
  double size = 14,
  Color color = Colors.white,
  FontWeight weight = FontWeight.w700,
}) {
  final text = Text(
    value,
    style: TextStyle(
      fontSize: size,
      color: color,
      fontWeight: weight,
      height: 1.25,
    ),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
  );
  // Keep short names and actions legible inside the fixed-width console.
  // Longer logs and file paths retain the normal ellipsis.
  if (language == AppLanguage.ko || value.length > 48) return text;
  return FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: text,
  );
}

Widget infoRow(List<Widget> fields) => Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  spacing: 5,
  children: [for (final field in fields) Flexible(child: field)],
);

Widget gap([double size = 8]) => SizedBox(height: size, width: size);
Widget tile(
  Widget child, {
  double pad = 12,
  Color color = panel,
  Color stroke = Colors.transparent,
  Gradient? gradient,
}) => DecoratedBox(
  decoration: BoxDecoration(
    color: color,
    gradient: gradient,
    border: Border.all(color: stroke),
    borderRadius: BorderRadius.circular(12),
  ),
  child: Padding(padding: EdgeInsets.all(pad), child: child),
);
Widget click(Widget child, VoidCallback? onTap, {String? tip}) {
  final button = Semantics(
    button: true,
    enabled: onTap != null,
    child: MouseRegion(
      cursor: onTap == null
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      child: Opacity(
        opacity: onTap == null ? 0.46 : 1.0,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: onTap,
            child: child,
          ),
        ),
      ),
    ),
  );
  return tip == null ? button : Tooltip(message: tip, child: button);
}

Widget button(
  String title,
  VoidCallback? action, {
  bool primary = false,
  double height = 38,
  IconData? icon,
  Color? accent,
}) => click(
  Container(
    height: height,
    decoration: BoxDecoration(
      color: accent ?? (primary ? blue : panel),
      border: Border.all(color: accent ?? (primary ? blue : line)),
      borderRadius: BorderRadius.circular(9),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 8),
    alignment: Alignment.center,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 17, color: primary ? Colors.white : mint),
          gap(5),
        ],
        Flexible(child: label(title, size: 13)),
      ],
    ),
  ),
  action,
);
Widget dangerButton(String title, VoidCallback? action) => click(
  Container(
    height: 38,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xff3a1d2a),
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: const Color(0xff8d3947)),
    ),
    child: label(title, size: 13, color: red),
  ),
  action,
);

Widget bar(double value, {Color? color, double height = 7}) => ClipRRect(
  borderRadius: BorderRadius.circular(6),
  child: LinearProgressIndicator(
    value: value,
    backgroundColor: const Color(0xff090d1b),
    minHeight: height,
    color:
        color ??
        (value < .25
            ? red
            : value < .5
            ? gold
            : const Color(0xff58bf69)),
  ),
);
Widget heading(String title, [Widget? right]) => SizedBox(
  height: 34,
  child: Row(
    children: [
      Expanded(child: label(title, size: 17)),
      ?right,
    ],
  ),
);

Widget badge(
  String text, {
  Color color = raised,
  Color textColor = Colors.white,
  double size = 11,
}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
  decoration: BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(7),
  ),
  child: label(text, size: size, color: textColor),
);

const affinity = {
  '노말': 0xff756f66,
  '불꽃': 0xffc45521,
  '물': 0xff4077ca,
  '풀': 0xff42864e,
  '전기': 0xffb7810e,
  '얼음': 0xff358a9a,
  '격투': 0xffab493c,
  '독': 0xff974caa,
  '땅': 0xffaa723c,
  '비행': 0xff6d84cf,
  '에스퍼': 0xffc34a7a,
  '벌레': 0xff7a9028,
  '바위': 0xff987e44,
  '고스트': 0xff6650a5,
  '드래곤': 0xff7451d0,
  '악': 0xff635062,
  '강철': 0xff636f90,
  '페어리': 0xffb95591,
};

Widget types(String names, {double endPadding = 4}) => FittedBox(
  fit: BoxFit.scaleDown,
  alignment: Alignment.centerLeft,
  child: Padding(
    padding: EdgeInsets.only(right: endPadding),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        for (final name in names.split(' · '))
          badge(
            term(name),
            color: Color(affinity[name] ?? 0xff53587c),
            size: 10,
          ),
      ],
    ),
  ),
);

Widget wallet(int points) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    const Icon(Icons.star_rounded, color: gold, size: 20),
    gap(3),
    label(digits(points), color: gold),
  ],
);

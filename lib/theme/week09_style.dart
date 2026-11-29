import 'package:flutter/material.dart';

import 'week06_style.dart';

abstract final class Week09Style {
  static const background = Week06Style.background;
  static const accent = Color(0xFF63519F);
  static const border = Color(0xFFD9D3E1);
  static const posterPlaceholder = Color(0xFFEDE8F2);
  static const pagePadding = 24.0;

  static AppBar appBar(
    String title, {
    VoidCallback? onBack,
    List<Widget>? actions,
  }) => AppBar(
    title: Text(
      title,
      style: Week06Style.text(20, color: accent, weight: FontWeight.w700),
    ),
    toolbarHeight: 64,
    backgroundColor: background,
    centerTitle: true,
    leading: onBack == null
        ? null
        : BackButton(color: Week06Style.ink, onPressed: onBack),
    actions: actions,
  );
}

import 'package:flutter/material.dart';
import '../models/reader_settings.dart';

class AppTheme {
  static ThemeData light() => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF5B7FD4),
          brightness: Brightness.light,
        ),
        fontFamily: 'Georgia',
      );

  static ThemeData dark() => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF5B7FD4),
          brightness: Brightness.dark,
        ),
        fontFamily: 'Georgia',
      );

  static ColorScheme readerColorScheme(ReaderTheme theme) =>
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF5B7FD4),
        brightness: theme == ReaderTheme.dark ? Brightness.dark : Brightness.light,
        surface: theme.background,
        onSurface: theme.foreground,
      );
}

import 'package:flutter/material.dart';

enum ReaderTheme { light, dark, sepia }

enum FontSize { small, medium, large }

extension ReaderThemeColors on ReaderTheme {
  Color get background => switch (this) {
        ReaderTheme.light => const Color(0xFFFFFFFF),
        ReaderTheme.dark => const Color(0xFF1A1A2E),
        ReaderTheme.sepia => const Color(0xFFF4ECD8),
      };

  Color get foreground => switch (this) {
        ReaderTheme.light => const Color(0xFF1A1A1A),
        ReaderTheme.dark => const Color(0xFFE8E8F0),
        ReaderTheme.sepia => const Color(0xFF3D2B1F),
      };
}

extension FontSizeValue on FontSize {
  double get points => switch (this) {
        FontSize.small => 14.0,
        FontSize.medium => 18.0,
        FontSize.large => 22.0,
      };
}

class ReaderSettings {
  final bool bionicEnabled;
  final FontSize fontSize;
  final ReaderTheme theme;
  final double ttsSpeed;
  final int ttsVoiceId;

  const ReaderSettings({
    this.bionicEnabled = false,
    this.fontSize = FontSize.medium,
    this.theme = ReaderTheme.light,
    this.ttsSpeed = 1.0,
    this.ttsVoiceId = 0,
  });

  ReaderSettings copyWith({
    bool? bionicEnabled,
    FontSize? fontSize,
    ReaderTheme? theme,
    double? ttsSpeed,
    int? ttsVoiceId,
  }) {
    return ReaderSettings(
      bionicEnabled: bionicEnabled ?? this.bionicEnabled,
      fontSize: fontSize ?? this.fontSize,
      theme: theme ?? this.theme,
      ttsSpeed: ttsSpeed ?? this.ttsSpeed,
      ttsVoiceId: ttsVoiceId ?? this.ttsVoiceId,
    );
  }
}

/// Five curated Kokoro speakers exposed to the UI.
const Map<int, String> kokoroVoices = {
  0: 'Sarah',
  1: 'James',
  2: 'Aria',
  3: 'River',
  4: 'Nova',
};

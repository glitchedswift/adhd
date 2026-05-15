import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/document.dart';
import '../models/reader_settings.dart';
import '../models/reading_position.dart';

// ── Settings ─────────────────────────────────────────────────────────────────

class SettingsNotifier extends Notifier<ReaderSettings> {
  static const _key = 'reader_settings';

  @override
  ReaderSettings build() {
    _load();
    return const ReaderSettings();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_key);
    if (json == null) return;
    final map = jsonDecode(json) as Map<String, dynamic>;
    state = ReaderSettings(
      bionicEnabled: map['bionicEnabled'] as bool? ?? false,
      fontSize: FontSize.values[map['fontSize'] as int? ?? 1],
      theme: ReaderTheme.values[map['theme'] as int? ?? 0],
      ttsSpeed: (map['ttsSpeed'] as num?)?.toDouble() ?? 1.0,
      ttsVoiceId: map['ttsVoiceId'] as int? ?? 0,
    );
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'bionicEnabled': state.bionicEnabled,
        'fontSize': state.fontSize.index,
        'theme': state.theme.index,
        'ttsSpeed': state.ttsSpeed,
        'ttsVoiceId': state.ttsVoiceId,
      }),
    );
  }

  void setBionic(bool v) {
    state = state.copyWith(bionicEnabled: v);
    _save();
  }

  void setFontSize(FontSize v) {
    state = state.copyWith(fontSize: v);
    _save();
  }

  void setTheme(ReaderTheme v) {
    state = state.copyWith(theme: v);
    _save();
  }

  void setTtsSpeed(double v) {
    state = state.copyWith(ttsSpeed: v);
    _save();
  }

  void setTtsVoice(int id) {
    state = state.copyWith(ttsVoiceId: id);
    _save();
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, ReaderSettings>(SettingsNotifier.new);

// ── Reading position ──────────────────────────────────────────────────────────

class PositionNotifier extends Notifier<Map<String, ReadingPosition>> {
  static const _prefix = 'pos_';

  @override
  Map<String, ReadingPosition> build() => {};

  Future<ReadingPosition?> load(String docId) async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString('$_prefix$docId');
    if (json == null) return null;
    return ReadingPosition.fromJson(
        jsonDecode(json) as Map<String, dynamic>);
  }

  Future<void> save(String docId, String value) async {
    final pos = ReadingPosition(value: value, savedAt: DateTime.now());
    state = {...state, docId: pos};
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefix$docId', jsonEncode(pos.toJson()));
  }
}

final positionProvider =
    NotifierProvider<PositionNotifier, Map<String, ReadingPosition>>(
        PositionNotifier.new);

// ── Recent documents ──────────────────────────────────────────────────────────

class RecentDocumentsNotifier extends Notifier<List<Document>> {
  static const _key = 'recent_docs';

  @override
  List<Document> build() {
    _load();
    return [];
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    state = raw
        .map((s) => Document.fromJson(jsonDecode(s) as Map<String, dynamic>))
        .toList();
  }

  Future<void> add(Document doc) async {
    final updated = [doc, ...state.where((d) => d.id != doc.id)];
    state = updated.take(20).toList(); // keep last 20
    await _persist();
  }

  Future<void> remove(String docId) async {
    state = state.where((d) => d.id != docId).toList();
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _key,
      state.map((d) => jsonEncode(d.toJson())).toList(),
    );
  }
}

final recentDocsProvider =
    NotifierProvider<RecentDocumentsNotifier, List<Document>>(
        RecentDocumentsNotifier.new);

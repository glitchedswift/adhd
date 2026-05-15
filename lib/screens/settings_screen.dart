import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/reader_settings.dart';
import '../providers/settings_providers.dart';
import '../providers/tts_providers.dart';
import '../tts/model_store.dart';
import '../tts/model_store_impl.dart';
import '../tts/tts_engine.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final ttsStatus =
        ref.watch(ttsStatusProvider).valueOrNull ?? TtsStatus.unavailable;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          // ── Reading ────────────────────────────────────────────────────────
          _SectionHeader('Reading'),
          SwitchListTile(
            title: const Text('Bionic Reading'),
            subtitle: const Text('Bold the start of each word'),
            value: settings.bionicEnabled,
            onChanged: notifier.setBionic,
          ),
          ListTile(
            title: const Text('Font size'),
            trailing: SegmentedButton<FontSize>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: FontSize.small, label: Text('S')),
                ButtonSegment(value: FontSize.medium, label: Text('M')),
                ButtonSegment(value: FontSize.large, label: Text('L')),
              ],
              selected: {settings.fontSize},
              onSelectionChanged: (s) {
                if (s.isNotEmpty) notifier.setFontSize(s.first);
              },
            ),
          ),
          ListTile(
            title: const Text('Theme'),
            trailing: SegmentedButton<ReaderTheme>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: ReaderTheme.light, label: Text('Light')),
                ButtonSegment(value: ReaderTheme.dark, label: Text('Dark')),
                ButtonSegment(value: ReaderTheme.sepia, label: Text('Sepia')),
              ],
              selected: {settings.theme},
              onSelectionChanged: (s) {
                if (s.isNotEmpty) notifier.setTheme(s.first);
              },
            ),
          ),

          // ── Voice ──────────────────────────────────────────────────────────
          _SectionHeader('Voice'),
          if (ttsStatus == TtsStatus.ready || ttsStatus == TtsStatus.playing) ...[
            ListTile(
              title: const Text('Voice'),
              trailing: DropdownButton<int>(
                value: settings.ttsVoiceId,
                isDense: true,
                underline: const SizedBox.shrink(),
                items: kokoroVoices.entries
                    .map((e) => DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value),
                        ))
                    .toList(),
                onChanged: (id) {
                  if (id != null) notifier.setTtsVoice(id);
                },
              ),
            ),
            ListTile(
              title: const Text('Default speed'),
              subtitle: Slider(
                value: settings.ttsSpeed,
                min: 0.75,
                max: 1.5,
                divisions: 3,
                label: '${settings.ttsSpeed}×',
                onChanged: notifier.setTtsSpeed,
              ),
            ),
          ],

          // ── TTS model ──────────────────────────────────────────────────────
          _SectionHeader('Voice model'),
          _TtsModelTile(ttsStatus: ttsStatus),
        ],
      ),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}

class _TtsModelTile extends ConsumerWidget {
  final TtsStatus ttsStatus;
  const _TtsModelTile({required this.ttsStatus});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.read(modelStoreProvider);
    return _TtsModelTileStateful(store: store, ttsStatus: ttsStatus);
  }
}

class _TtsModelTileStateful extends ConsumerStatefulWidget {
  final ModelStore store;
  final TtsStatus ttsStatus;
  const _TtsModelTileStateful(
      {required this.store, required this.ttsStatus});

  @override
  _TtsModelTileStatefulState createState() => _TtsModelTileStatefulState();
}

class _TtsModelTileStatefulState
    extends ConsumerState<_TtsModelTileStateful> {
  bool _exists = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final exists = await widget.store.exists('kokoro-82m-int8');
    if (mounted) setState(() => _exists = exists);
  }

  @override
  Widget build(BuildContext context) {
    final statusLabel = switch (widget.ttsStatus) {
      TtsStatus.unavailable => 'Not downloaded',
      TtsStatus.downloading => 'Downloading…',
      TtsStatus.ready => 'Ready (on-device)',
      TtsStatus.playing => 'Ready (playing)',
      TtsStatus.paused => 'Ready (paused)',
    };

    return ListTile(
      title: const Text('Kokoro-82M (int8)'),
      subtitle: Text(statusLabel),
      trailing: _exists
          ? TextButton.icon(
              icon: const Icon(Icons.refresh),
              label: const Text('Re-download'),
              onPressed: () async {
                await widget.store.delete('kokoro-82m-int8');
                await ref.read(ttsEngineProvider).init();
              },
            )
          : null,
    );
  }
}

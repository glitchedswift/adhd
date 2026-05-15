import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/reader_settings.dart';
import '../providers/settings_providers.dart';
import '../providers/tts_providers.dart';
import '../tts/tts_engine.dart';

/// Floating bottom bar that drives TTS playback.
/// When [TtsStatus.unavailable] it renders fully disabled with an explanatory
/// label — no crash, no silent failure.
class TtsBottomBar extends ConsumerStatefulWidget {
  /// Called to get the sentence list when playback starts.
  final List<String> Function() onGetSentences;

  const TtsBottomBar({super.key, required this.onGetSentences});

  @override
  TtsBottomBarState createState() => TtsBottomBarState();
}

class TtsBottomBarState extends ConsumerState<TtsBottomBar> {
  List<String> _sentences = [];

  @override
  Widget build(BuildContext context) {
    final statusAsync = ref.watch(ttsStatusProvider);
    final status = statusAsync.valueOrNull ?? TtsStatus.unavailable;
    final settings = ref.watch(settingsProvider);
    final engine = ref.read(ttsEngineProvider);

    final isUnavailable = status == TtsStatus.unavailable;
    final isPlaying = status == TtsStatus.playing;
    final isPaused = status == TtsStatus.paused;
    final isReady = status == TtsStatus.ready;

    return SafeArea(
      child: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(blurRadius: 12, color: Colors.black26, offset: Offset(0, 4))
          ],
        ),
        child: isUnavailable
            ? _unavailableBanner(context)
            : _controls(context, engine, settings, isPlaying, isPaused, isReady),
      ),
    );
  }

  Widget _unavailableBanner(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(Icons.volume_off,
              color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Text(
            'Voice not available',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _controls(
    BuildContext context,
    TtsEngine engine,
    ReaderSettings settings,
    bool isPlaying,
    bool isPaused,
    bool isReady,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Previous sentence
              IconButton(
                icon: const Icon(Icons.skip_previous),
                onPressed: (isPlaying || isPaused) ? _prevSentence : null,
                tooltip: 'Previous sentence',
              ),
              // Play / Pause
              IconButton.filled(
                icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow),
                iconSize: 32,
                onPressed: () => _togglePlayback(engine, settings),
                tooltip: isPlaying ? 'Pause' : 'Play',
              ),
              // Next sentence
              IconButton(
                icon: const Icon(Icons.skip_next),
                onPressed: (isPlaying || isPaused) ? _nextSentence : null,
                tooltip: 'Next sentence',
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Speed selector
              _SpeedSelector(
                current: settings.ttsSpeed,
                onSelected: (speed) {
                  ref.read(settingsProvider.notifier).setTtsSpeed(speed);
                  if (isPlaying) {
                    // Restart from current sentence with new speed
                    final idx =
                        ref.read(ttsSentenceIndexProvider).valueOrNull ?? 0;
                    engine.speak(
                      _sentences,
                      fromIndex: idx,
                      speed: speed,
                      speakerId: settings.ttsVoiceId,
                    );
                  }
                },
              ),
              // Voice picker
              _VoicePicker(
                currentVoice: settings.ttsVoiceId,
                onSelected: (id) {
                  ref.read(settingsProvider.notifier).setTtsVoice(id);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _togglePlayback(TtsEngine engine, ReaderSettings settings) {
    final status = ref.read(ttsStatusProvider).valueOrNull ?? TtsStatus.unavailable;

    if (status == TtsStatus.playing) {
      engine.pause();
    } else if (status == TtsStatus.paused) {
      engine.resume();
    } else {
      _sentences = widget.onGetSentences();
      if (_sentences.isEmpty) return;
      engine.speak(
        _sentences,
        speed: settings.ttsSpeed,
        speakerId: settings.ttsVoiceId,
      );
    }
  }

  void _prevSentence() {
    final current =
        ref.read(ttsSentenceIndexProvider).valueOrNull ?? 0;
    if (current <= 0 || _sentences.isEmpty) return;
    final settings = ref.read(settingsProvider);
    ref.read(ttsEngineProvider).speak(
      _sentences,
      fromIndex: current - 1,
      speed: settings.ttsSpeed,
      speakerId: settings.ttsVoiceId,
    );
  }

  void _nextSentence() {
    final current =
        ref.read(ttsSentenceIndexProvider).valueOrNull ?? 0;
    if (current >= _sentences.length - 1) return;
    final settings = ref.read(settingsProvider);
    ref.read(ttsEngineProvider).speak(
      _sentences,
      fromIndex: current + 1,
      speed: settings.ttsSpeed,
      speakerId: settings.ttsVoiceId,
    );
  }
}

// ── Speed selector ────────────────────────────────────────────────────────────

class _SpeedSelector extends StatelessWidget {
  final double current;
  final void Function(double) onSelected;

  const _SpeedSelector({required this.current, required this.onSelected});

  static const speeds = [0.75, 1.0, 1.25, 1.5];

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<double>(
      showSelectedIcon: false,
      segments: speeds
          .map((s) => ButtonSegment(
                value: s,
                label: Text('${s}×',
                    style: const TextStyle(fontSize: 12)),
              ))
          .toList(),
      selected: {current},
      onSelectionChanged: (set) {
        if (set.isNotEmpty) onSelected(set.first);
      },
    );
  }
}

// ── Voice picker ──────────────────────────────────────────────────────────────

class _VoicePicker extends StatelessWidget {
  final int currentVoice;
  final void Function(int) onSelected;

  const _VoicePicker({required this.currentVoice, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return DropdownButton<int>(
      value: currentVoice,
      isDense: true,
      underline: const SizedBox.shrink(),
      items: kokoroVoices.entries
          .map((e) =>
              DropdownMenuItem(value: e.key, child: Text(e.value)))
          .toList(),
      onChanged: (id) {
        if (id != null) onSelected(id);
      },
    );
  }
}

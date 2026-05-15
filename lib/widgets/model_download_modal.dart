import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/tts_providers.dart';
import '../tts/tts_engine.dart';

/// Non-dismissable modal shown during the one-time Kokoro model download.
/// Driven by [modelDownloadProvider] for progress and [ttsStatusProvider] for
/// state transitions.
class ModelDownloadModal extends ConsumerWidget {
  const ModelDownloadModal({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(modelDownloadProvider);
    final ttsStatus = ref.watch(ttsStatusProvider).valueOrNull;

    if (ttsStatus != TtsStatus.downloading) return const SizedBox.shrink();

    return PopScope(
      canPop: false,
      child: Dialog(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'One-time voice setup',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              const Text(
                'Focus uses an on-device AI voice model (~150 MB). '
                'Downloaded once, works offline forever.',
              ),
              const SizedBox(height: 20),
              LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 8),
              Text(
                progress != null
                    ? '${(progress * 100).toStringAsFixed(0)} %'
                    : 'Preparing…',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    ref.read(ttsEngineProvider).stop();
                    // Engine sets itself to unavailable on cancel
                  },
                  child: const Text('Cancel'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

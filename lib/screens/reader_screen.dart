import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/document.dart';
import '../providers/settings_providers.dart';
import '../reader/content_renderer.dart';
import '../reader/renderer_factory.dart';
import '../widgets/tts_bottom_bar.dart';

class ReaderScreen extends ConsumerStatefulWidget {
  final Document document;

  const ReaderScreen({super.key, required this.document});

  @override
  ReaderScreenState createState() => ReaderScreenState();
}

class ReaderScreenState extends ConsumerState<ReaderScreen> {
  final _rendererKey = GlobalKey<ContentRendererState>();
  ContentRenderer? _renderer;
  bool _showControls = true;

  @override
  void initState() {
    super.initState();
    _buildRenderer();
  }

  Future<void> _buildRenderer() async {
    final position =
        await ref.read(positionProvider.notifier).load(widget.document.id);
    if (!mounted) return;
    setState(() {
      _renderer = buildRenderer(
        doc: widget.document,
        key: _rendererKey,
        savedPosition: position?.value,
      );
    });
  }

  // ── Settings reactions ────────────────────────────────────────────────────

  void _applySettings() {
    final settings = ref.read(settingsProvider);
    final state = _rendererKey.currentState;
    if (state == null) return;
    state.applyBionic(settings.bionicEnabled);
    state.setFontSize(settings.fontSize.points);
    state.setTheme(settings.theme);
  }

  // ── Widget build ──────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    // React to settings changes and push them to the renderer
    ref.listen(settingsProvider, (_, __) => _applySettings());

    final settings = ref.watch(settingsProvider);

    return Scaffold(
      backgroundColor: settings.theme.background,
      appBar: _showControls
          ? AppBar(
              backgroundColor: settings.theme.background,
              foregroundColor: settings.theme.foreground,
              title: Text(
                widget.document.title,
                overflow: TextOverflow.ellipsis,
              ),
              actions: [
                IconButton(
                  icon: Icon(
                    settings.bionicEnabled
                        ? Icons.format_bold
                        : Icons.format_bold_outlined,
                  ),
                  tooltip: 'Bionic Reading',
                  onPressed: () => ref
                      .read(settingsProvider.notifier)
                      .setBionic(!settings.bionicEnabled),
                ),
              ],
            )
          : null,
      body: GestureDetector(
        onTap: () => setState(() => _showControls = !_showControls),
        child: _renderer == null
            ? const Center(child: CircularProgressIndicator())
            : _renderer!,
      ),
      bottomNavigationBar: _showControls
          ? TtsBottomBar(
              onGetSentences: () =>
                  _rendererKey.currentState?.extractSentences() ?? [],
            )
          : null,
    );
  }
}

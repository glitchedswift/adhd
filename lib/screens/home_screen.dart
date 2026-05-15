import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/document.dart';
import '../providers/settings_providers.dart';
import '../providers/tts_providers.dart';
import '../reader/web_file_store.dart';
import '../tts/tts_engine.dart';
import '../widgets/document_card.dart';
import '../widgets/model_download_modal.dart';
import 'reader_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  HomeScreenState createState() => HomeScreenState();
}

class HomeScreenState extends ConsumerState<HomeScreen> {
  final _urlController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Kick off TTS init immediately so model download can start early
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(ttsEngineProvider).init();
    });
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final docs = ref.watch(recentDocsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Focus'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: Stack(
        children: [
          _buildBody(docs),
          // Model download modal overlays everything
          Positioned.fill(
            child: Align(
              alignment: Alignment.center,
              child: Builder(builder: (_) {
                final status =
                    ref.watch(ttsStatusProvider).valueOrNull;
                if (status == TtsStatus.downloading) {
                  return const ModelDownloadModal();
                }
                return const SizedBox.shrink();
              }),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Open'),
        onPressed: _showOpenOptions,
        tooltip: 'Open book or URL',
      ),
    );
  }

  Widget _buildBody(List<Document> docs) {
    if (docs.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.library_books_outlined, size: 64),
            const SizedBox(height: 16),
            Text(
              'Your library is empty',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text('Open an EPUB, PDF or a web URL to get started.'),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 80),
      itemCount: docs.length,
      itemBuilder: (ctx, i) {
        final doc = docs[i];
        return DocumentCard(
          doc: doc,
          onTap: () => _openDocument(doc),
          onDelete: () =>
              ref.read(recentDocsProvider.notifier).remove(doc.id),
        );
      },
    );
  }

  void _showOpenOptions() {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.menu_book),
              title: const Text('Open EPUB'),
              onTap: () {
                Navigator.pop(ctx);
                _pickFile(DocumentType.epub);
              },
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf),
              title: const Text('Open PDF'),
              onTap: () {
                Navigator.pop(ctx);
                _pickFile(DocumentType.pdf);
              },
            ),
            ListTile(
              leading: const Icon(Icons.language),
              title: const Text('Open URL'),
              onTap: () {
                Navigator.pop(ctx);
                _showUrlDialog();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickFile(DocumentType type) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: type == DocumentType.epub ? ['epub'] : ['pdf'],
      // Request bytes on web; path on mobile
      withData: kIsWeb,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.first;

    // On web, file.path is null — use a hash of the filename as the ID.
    // On mobile, file.path is the canonical source.
    final source = kIsWeb ? _hashSource(file.name) : file.path!;
    final id = _hashSource(source);

    if (kIsWeb && file.bytes != null) {
      // Cache bytes so the web renderer can read them without a file system.
      storeBytes(id, file.bytes!);
    }

    final doc = Document(
      id: id,
      title: file.name
          .replaceAll(RegExp(r'\.(epub|pdf)$', caseSensitive: false), ''),
      type: type,
      source: kIsWeb ? id : source,
      lastOpened: DateTime.now(),
    );
    await ref.read(recentDocsProvider.notifier).add(doc);
    if (mounted) _openDocument(doc);
  }

  void _showUrlDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Open URL'),
        content: TextField(
          controller: _urlController,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            hintText: 'https://…',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final url = _urlController.text.trim();
              if (url.isEmpty) return;
              Navigator.pop(ctx);
              _openUrl(url);
              _urlController.clear();
            },
            child: const Text('Open'),
          ),
        ],
      ),
    );
  }

  Future<void> _openUrl(String url) async {
    final id = _hashSource(url);
    final uri = Uri.tryParse(url);
    final title = uri?.host ?? url;
    final doc = Document(
      id: id,
      title: title,
      type: DocumentType.webpage,
      source: url,
      lastOpened: DateTime.now(),
    );
    await ref.read(recentDocsProvider.notifier).add(doc);
    if (mounted) _openDocument(doc);
  }

  void _openDocument(Document doc) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ReaderScreen(document: doc)),
    );
  }

  String _hashSource(String source) =>
      sha256.convert(utf8.encode(source)).toString().substring(0, 16);
}

import 'dart:io';
import 'package:archive/archive_io.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'model_store.dart';

/// Stores model files under [getApplicationDocumentsDirectory]/models/.
class PlatformModelStore implements ModelStore {
  Future<Directory> _modelsDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/models');
    if (!dir.existsSync()) await dir.create(recursive: true);
    return dir;
  }

  @override
  Future<bool> exists(String modelId) async {
    final dir = await _modelsDir();
    return Directory('${dir.path}/$modelId').existsSync();
  }

  @override
  Future<String> localPath(String modelId) async {
    final dir = await _modelsDir();
    return '${dir.path}/$modelId';
  }

  @override
  Future<void> download(
    String modelId,
    String url,
    void Function(double) onProgress,
  ) async {
    final dir = await _modelsDir();
    final dest = Directory('${dir.path}/$modelId');
    if (!dest.existsSync()) await dest.create(recursive: true);

    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(url));
      final response = await client.send(request);
      final total = response.contentLength ?? 0;
      var received = 0;

      final archivePath = '${dest.path}/archive.tar.bz2';
      final sink = File(archivePath).openWrite();

      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0) onProgress(received / total);
      }
      await sink.close();

      // Extract bz2-wrapped tar using pure-Dart archive package
      final archiveBytes = await File(archivePath).readAsBytes();
      final decompressed = BZip2Decoder().decodeBytes(archiveBytes);
      final tarArchive = TarDecoder().decodeBytes(decompressed);
      for (final entry in tarArchive) {
        final outPath = '${dest.path}/${entry.name}';
        if (entry.isFile) {
          final outFile = File(outPath);
          await outFile.parent.create(recursive: true);
          await outFile.writeAsBytes(entry.content as List<int>);
        }
      }
      await File(archivePath).delete();
    } finally {
      client.close();
    }
  }

  @override
  Future<void> delete(String modelId) async {
    final dir = await _modelsDir();
    final modelDir = Directory('${dir.path}/$modelId');
    if (modelDir.existsSync()) await modelDir.delete(recursive: true);
  }
}

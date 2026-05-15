import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/document.dart';
import '../reader/content_renderer.dart';
import 'package:flutter/material.dart';

/// The document currently open in the reader.
final activeDocumentProvider = StateProvider<Document?>((ref) => null);

/// A stable [GlobalKey] shared between the reader screen and the TTS bar,
/// used to call imperative methods on the active [ContentRendererState].
final rendererKeyProvider =
    Provider<GlobalKey<ContentRendererState>>((ref) => GlobalKey());

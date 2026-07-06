import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

class EnvConfig {
  static String newsApiKey = '';
  static String geminiApiKey = '';
  static final Completer<void> _loaded = Completer<void>();
  static Future<void> get ready => _loaded.future;

  /// Loads keys from instant sources only (--dart-define, platform env).
  /// Call before [runApp] — returns immediately.
  static void loadFast() {
    newsApiKey = const String.fromEnvironment('NEWS_API_KEY');
    geminiApiKey = const String.fromEnvironment('GEMINI_API_KEY');

    try {
      final platformEnv = Platform.environment;
      if (newsApiKey.isEmpty) newsApiKey = platformEnv['NEWS_API_KEY'] ?? '';
      if (geminiApiKey.isEmpty) geminiApiKey = platformEnv['GEMINI_API_KEY'] ?? '';
    } catch (_) {}

    if (newsApiKey.isNotEmpty && geminiApiKey.isNotEmpty) {
      _loaded.complete();
    }
  }

  /// Tries slower sources (asset bundle, local file). Call after [runApp].
  static Future<void> loadSlow() async {
    if (_loaded.isCompleted) return;

    // Bundled asset (mobile: bundled at build time via pubspec.yaml assets)
    try {
      final jsonStr = await rootBundle.loadString('assets/env.json');
      final json = jsonDecode(jsonStr) as Map<String, dynamic>;
      if (newsApiKey.isEmpty) newsApiKey = json['NEWS_API_KEY'] as String? ?? '';
      if (geminiApiKey.isEmpty) geminiApiKey = json['GEMINI_API_KEY'] as String? ?? '';
    } catch (_) {}

    if (newsApiKey.isNotEmpty && geminiApiKey.isNotEmpty) {
      _loaded.complete();
      return;
    }

    // Local file (desktop: working directory; mobile: app documents directory)
    for (final path in ['env.json', 'assets/env.json']) {
      if (newsApiKey.isNotEmpty && geminiApiKey.isNotEmpty) break;
      try {
        final file = File(path);
        if (await file.exists()) {
          final json = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
          if (newsApiKey.isEmpty) newsApiKey = json['NEWS_API_KEY'] as String? ?? '';
          if (geminiApiKey.isEmpty) geminiApiKey = json['GEMINI_API_KEY'] as String? ?? '';
        }
      } catch (_) {}
    }

    if (!_loaded.isCompleted) _loaded.complete();
  }
}

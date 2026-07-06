import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

import '../env_config.dart';
import '../models/chat_message.dart';

// ignore_for_file: prefer_initializing_formals

class ChatProvider extends ChangeNotifier {
  ChatProvider({
    required String articleTitle,
    required String articleSummary,
    required String articleContent,
    required String articleSource,
  })  : _articleTitle = articleTitle,
        _articleSummary = articleSummary,
        _articleContent = articleContent,
        _articleSource = articleSource;

  final String _articleTitle;
  final String _articleSummary;
  final String _articleContent;
  final String _articleSource;

  final List<ChatMessage> _messages = [];
  List<ChatMessage> get messages => List.unmodifiable(_messages);

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String _lastQuestion = '';

  Future<void> sendMessage(String question) async {
    final text = question.trim();
    if (text.isEmpty) return;

    _lastQuestion = text;

    _messages.add(ChatMessage(text: text, sender: MessageSender.user));
    notifyListeners();

    await _fetchResponse(text);
  }

  void retry() {
    if (_messages.isNotEmpty && _messages.last.isError) {
      _messages.removeLast();
      notifyListeners();
    }
    if (_lastQuestion.isNotEmpty) {
      _fetchResponse(_lastQuestion);
    }
  }

  Future<void> _fetchResponse(String question) async {
    _isLoading = true;
    notifyListeners();

    await EnvConfig.ready;

    if (EnvConfig.geminiApiKey.isEmpty) {
      _addError('Gemini API key is not configured.');
      _isLoading = false;
      notifyListeners();
      return;
    }

    try {
      final model = GenerativeModel(
        model: 'gemini-2.5-flash',
        apiKey: EnvConfig.geminiApiKey,
      );

      final prompt = _buildPrompt(question);

      final response = await model
          .generateContent([Content.text(prompt)])
          .timeout(const Duration(seconds: 30));

      final answer = response.text?.trim().isNotEmpty == true
          ? response.text!.trim()
          : 'Could not generate a response.';

      _messages.add(ChatMessage(text: answer, sender: MessageSender.ai));
    } on TimeoutException {
      _addError('Gemini took too long. Please try again.');
    } catch (_) {
      _addError('Something went wrong. Please try again.');
    }

    _isLoading = false;
    notifyListeners();
  }

  String _buildPrompt(String question) {
    final conversationMessages =
        _messages.where((m) => !m.isError).toList();

    if (conversationMessages.isNotEmpty &&
        conversationMessages.last.sender == MessageSender.user) {
      conversationMessages.removeLast();
    }

    final history = conversationMessages
        .map((m) => '${m.sender == MessageSender.user ? "User" : "Assistant"}: ${m.text}')
        .join('\n');

    return '''
You are a helpful assistant for the app "Spill the News". Answer questions about the news article below. Base your answers only on the article context provided. If the answer is not in the article, say so.

Article Title: $_articleTitle
Source: $_articleSource
Summary: $_articleSummary
Full Content: ${_articleContent.isEmpty ? 'Not available' : _articleContent}

Conversation so far:
$history

User: $question
Assistant:
''';
  }

  void _addError(String message) {
    _messages.add(ChatMessage(
      text: message,
      sender: MessageSender.ai,
      isError: true,
    ));
  }
}

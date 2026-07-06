import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_settings.dart';
import '../env_config.dart';
import '../models/news_article.dart';
import '../utils/helpers.dart';
import '../widgets/chat_sheet.dart';
import '../widgets/state_message.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key, required this.article, required this.settings});

  final NewsArticle article;
  final AppSettings settings;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  String aiExplanation = '';
  String? aiError;
  bool isLoadingAI = true;

  @override
  void initState() {
    super.initState();
    getAIExplanation();
  }

  Future<void> getAIExplanation() async {
    await EnvConfig.ready;
    if (EnvConfig.geminiApiKey.isEmpty) {
      _showAIError('Add GEMINI_API_KEY with --dart-define, env.json, or platform env to generate spills.');
      return;
    }

    final cachedSpill = AppSettings.spillCache[widget.article.cacheKey];
    if (cachedSpill != null) {
      setState(() {
        aiExplanation = cachedSpill;
        isLoadingAI = false;
        aiError = null;
      });
      return;
    }

    setState(() {
      isLoadingAI = true;
      aiError = null;
    });

    try {
      final model = GenerativeModel(
        model: 'gemini-2.5-flash',
        apiKey: EnvConfig.geminiApiKey,
      );

      final prompt =
          '''
You explain news for Spill the News. Write a short, friendly breakdown that ANYONE can understand — even if they know nothing about this topic.

Pretend you are texting a friend who just asked "wait, what happened?" Keep it real, no fluff.

Rules:
- 3 sections only: The tea, Why it matters, Quick catch-up
- Keep it under 140 words total
- Explain like the reader is smart but has zero context — define any jargon
- NEVER make up facts, names, numbers, or quotes
- Natural casual English — skip emojis, hashtags, and cringe slang
- If the news is serious, match the tone and skip jokes

Article:
Title: ${widget.article.title}
Source: ${widget.article.source}
Published: ${formatTime(widget.article.time)}
Summary: ${widget.article.summary}
Available article context: ${widget.article.content.isEmpty ? 'No extra context provided.' : widget.article.content}
''';

      final response = await model
          .generateContent([Content.text(prompt)])
          .timeout(const Duration(seconds: 20));

      if (!mounted) return;
      setState(() {
        aiExplanation = response.text?.trim().isNotEmpty == true
            ? response.text!.trim()
            : 'Could not generate an explanation for this one.';
        AppSettings.spillCache[widget.article.cacheKey] = aiExplanation;
        isLoadingAI = false;
      });
    } on TimeoutException {
      _showAIError('Gemini took too long with this spill. Try again?');
    } catch (_) {
      _showAIError('Could not generate the spill right now. Please try again.');
    }
  }

  void _showAIError(String message) {
    if (!mounted) return;
    setState(() {
      aiError = message;
      isLoadingAI = false;
    });
  }

  Future<void> _openOriginalArticle() async {
    final articleUri = Uri.tryParse(widget.article.url);
    if (articleUri == null) return;

    final opened = await launchUrl(
      articleUri,
      mode: LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the original article.')),
      );
    }
  }

  void _openChatSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChatSheet(article: widget.article),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final isDark = theme.brightness == Brightness.dark;

    final isSaved = widget.settings.isSaved(widget.article.cacheKey);

    return Scaffold(
      appBar: AppBar(
        title: const Text('More into it'),
        actions: [
          IconButton(
            icon: Icon(
              isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
            ),
            tooltip: isSaved ? 'Remove from saved' : 'Save article',
            onPressed: () => widget.settings.toggleSaved(widget.article),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openChatSheet,
        icon: const Icon(Icons.chat_bubble_outline_rounded),
        label: const Text('Ask about this'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.article.title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              '${widget.article.source} - ${formatTime(widget.article.time)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (widget.article.url.isNotEmpty) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _openOriginalArticle,
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('Original article'),
              ),
            ],
            const SizedBox(height: 20),
            if (widget.article.imageUrl.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.network(
                    widget.article.imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => ColoredBox(
                      color: theme.colorScheme.primaryContainer.withAlpha(80),
                      child: const Center(
                        child: Icon(Icons.image_not_supported_rounded),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
            if (isLoadingAI)
              const Center(child: CircularProgressIndicator())
            else if (aiError != null)
              StateMessage(
                icon: Icons.auto_fix_off_rounded,
                title: 'Spill generator paused',
                message: aiError!,
                actionLabel: 'Try again',
                onAction: getAIExplanation,
              )
            else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF1A1A1A)
                      : const Color(0xFFF8F6F0),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: MarkdownBody(
                  data: aiExplanation,
                  styleSheet: MarkdownStyleSheet(
                    h3: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      height: 1.4,
                    ),
                    p: TextStyle(
                      fontSize: 15,
                      height: 1.55,
                      color: isDark
                          ? const Color(0xFFE0D8C8)
                          : const Color(0xFF1C1C1C),
                    ),
                    strong: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                    listBullet: TextStyle(
                      color: accent,
                      fontSize: 15,
                    ),
                    horizontalRuleDecoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          width: 1,
                          color: accent.withAlpha(80),
                        ),
                      ),
                    ),
                  ),

                ),
              ),
          ],
        ),
      ),
    );
  }
}

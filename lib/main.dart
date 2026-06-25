import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

const String newsApiKey = String.fromEnvironment('NEWS_API_KEY');
const String geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');

const List<NewsCategory> newsCategories = [
  NewsCategory('general', 'For You'),
  NewsCategory('business', 'Money'),
  NewsCategory('entertainment', 'Culture'),
  NewsCategory('health', 'Health'),
  NewsCategory('science', 'Science'),
  NewsCategory('sports', 'Sports'),
  NewsCategory('technology', 'Tech'),
];

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await NotificationBootstrapper.initializeFirebase();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
  unawaited(NotificationBootstrapper.initialize());
}

class NotificationBootstrapper {
  static bool _firebaseReady = false;

  static Future<void> initializeFirebase() async {
    if (_firebaseReady) return;

    try {
      await Firebase.initializeApp();
      _firebaseReady = true;
    } catch (_) {
      _firebaseReady = false;
    }
  }

  static Future<void> initialize() async {
    await initializeFirebase();
    if (!_firebaseReady) return;

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      await messaging.subscribeToTopic('breaking-news');
    } catch (_) {
      // Firebase is intentionally best-effort until project config is added.
    }
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Spill the News',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class NewsCategory {
  const NewsCategory(this.apiValue, this.label);

  final String apiValue;
  final String label;
}

class NewsArticle {
  const NewsArticle({
    required this.title,
    required this.source,
    required this.summary,
    required this.content,
    required this.time,
    required this.url,
    required this.imageUrl,
    required this.category,
  });

  final String title;
  final String source;
  final String summary;
  final String content;
  final String time;
  final String url;
  final String imageUrl;
  final String category;

  String get cacheKey => url.isNotEmpty ? url : '$source-$title';
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<NewsArticle> articles = [];
  bool isLoading = true;
  String? errorMessage;
  String selectedCategory = newsCategories.first.apiValue;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => fetchNews());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> fetchNews() async {
    if (newsApiKey.isEmpty) {
      _showNewsError(
        'Add NEWS_API_KEY with --dart-define to load live headlines.',
      );
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final uri = Uri.https('newsapi.org', '/v2/top-headlines', {
        'country': 'us',
        'category': selectedCategory,
        if (searchQuery.trim().isNotEmpty) 'q': searchQuery.trim(),
        'apiKey': newsApiKey,
      });

      final response = await http.get(uri).timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) {
        throw Exception('NewsAPI returned ${response.statusCode}');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final fetchedArticles = (data['articles'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList();

      if (!mounted) return;
      setState(() {
        articles = fetchedArticles
            .map(
              (article) => NewsArticle(
                title: article['title'] as String? ?? 'No title yet',
                source:
                    (article['source'] as Map<String, dynamic>?)?['name']
                        as String? ??
                    'Unknown source',
                summary:
                    article['description'] as String? ??
                    'No quick summary available yet.',
                content: article['content'] as String? ?? '',
                time: article['publishedAt'] as String? ?? '',
                url: article['url'] as String? ?? '',
                imageUrl: article['urlToImage'] as String? ?? '',
                category: selectedCategory,
              ),
            )
            .toList();
        isLoading = false;
      });
    } on TimeoutException {
      _showNewsError('The news feed took too long to respond. Try again?');
    } catch (_) {
      _showNewsError(
        'Could not load the tea right now. Check your connection and try again.',
      );
    }
  }

  void _showNewsError(String message) {
    if (!mounted) return;
    setState(() {
      errorMessage = message;
      isLoading = false;
    });
  }

  void _selectCategory(String category) {
    if (selectedCategory == category) return;
    setState(() {
      selectedCategory = category;
    });
    fetchNews();
  }

  void _runSearch(String value) {
    setState(() {
      searchQuery = value.trim();
    });
    fetchNews();
  }

  void _clearSearch() {
    if (_searchController.text.isEmpty && searchQuery.isEmpty) return;
    _searchController.clear();
    _runSearch('');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Spill the News'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: isLoading ? null : fetchNews,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: fetchNews,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildSearchAndCategoryBar()),
            if (isLoading)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (errorMessage != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _StateMessage(
                  icon: Icons.wifi_off_rounded,
                  title: 'Feed needs a refresh',
                  message: errorMessage!,
                  actionLabel: 'Try again',
                  onAction: fetchNews,
                ),
              )
            else if (articles.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _StateMessage(
                  icon: Icons.search_off_rounded,
                  title: 'No stories found',
                  message: searchQuery.isEmpty
                      ? 'This category is quiet right now.'
                      : 'Try a broader search term or another category.',
                  actionLabel: searchQuery.isEmpty ? 'Refresh' : 'Clear search',
                  onAction: searchQuery.isEmpty ? fetchNews : _clearSearch,
                ),
              )
            else
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text(
                    searchQuery.isEmpty
                        ? 'Today\'s tea'
                        : 'Spills about "$searchQuery"',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            if (!isLoading && errorMessage == null && articles.isNotEmpty)
              SliverList.builder(
                itemCount: articles.length,
                itemBuilder: (context, index) {
                  final article = articles[index];
                  return NewsArticleCard(
                    article: article,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => DetailScreen(article: article),
                        ),
                      );
                    },
                  );
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndCategoryBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchController,
            textInputAction: TextInputAction.search,
            onSubmitted: _runSearch,
            decoration: InputDecoration(
              hintText: 'Search a topic',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchController.text.isEmpty && searchQuery.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: _clearSearch,
                    ),
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: newsCategories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = newsCategories[index];
                return ChoiceChip(
                  label: Text(category.label),
                  selected: selectedCategory == category.apiValue,
                  onSelected: (_) => _selectCategory(category.apiValue),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class NewsArticleCard extends StatelessWidget {
  const NewsArticleCard({
    super.key,
    required this.article,
    required this.onTap,
  });

  final NewsArticle article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (article.imageUrl.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Image.network(
                      article.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const ColoredBox(
                        color: Color(0xFFFFE0D3),
                        child: Center(
                          child: Icon(Icons.image_not_supported_rounded),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              Text(
                article.title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(article.summary),
              const SizedBox(height: 10),
              Text(
                '${article.source} - ${formatTime(article.time)}',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.grey.shade700),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    size: 16,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Tap for the spill',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key, required this.article});

  final NewsArticle article;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  static final Map<String, String> _spillCache = {};

  String aiExplanation = '';
  String? aiError;
  bool isLoadingAI = true;

  @override
  void initState() {
    super.initState();
    getAIExplanation();
  }

  Future<void> getAIExplanation() async {
    if (geminiApiKey.isEmpty) {
      _showAIError('Add GEMINI_API_KEY with --dart-define to generate spills.');
      return;
    }

    final cachedSpill = _spillCache[widget.article.cacheKey];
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
        apiKey: geminiApiKey,
      );

      final prompt =
          '''
You write for Spill the News, a Gen Z mobile news app. Turn the article below into a casual but accurate "spilling tea" explainer.

Rules:
- Be conversational, clear, and a little witty, like a smart friend catching someone up.
- Do not invent facts, names, motives, quotes, numbers, or outcomes that are not in the title/summary/source.
- Keep slang light and natural. No cringe overload, no emojis, no hashtags.
- If the article is serious, stay respectful and skip jokes.
- Explain context simply without assuming the reader follows politics, finance, or world news.
- Output 4 short labeled sections exactly: The tea, Why people care, Why it matters, Quick catch-up.
- Keep the whole answer under 150 words.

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
        _spillCache[widget.article.cacheKey] = aiExplanation;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('More into it')),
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
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey.shade700),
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
                    errorBuilder: (_, _, _) => const ColoredBox(
                      color: Color(0xFFFFE0D3),
                      child: Center(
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
              _StateMessage(
                icon: Icons.auto_fix_off_rounded,
                title: 'Spill generator paused',
                message: aiError!,
                actionLabel: 'Try again',
                onAction: getAIExplanation,
              )
            else
              Text(
                aiExplanation,
                style: const TextStyle(fontSize: 16, height: 1.45),
              ),
          ],
        ),
      ),
    );
  }
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: Colors.deepOrange),
            const SizedBox(height: 12),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}

String formatTime(String rawTime) {
  try {
    final parsed = DateTime.parse(rawTime);
    final diff = DateTime.now().difference(parsed);

    if (diff.inMinutes < 1) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} mins ago';
    if (diff.inHours < 24) return '${diff.inHours} hours ago';
    if (diff.inDays == 1) return '1 day ago';
    return '${diff.inDays} days ago';
  } catch (_) {
    return 'recently';
  }
}

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;

import '../app_settings.dart';
import '../env_config.dart';
import '../models/news_article.dart';
import '../widgets/news_card.dart';
import '../widgets/spill_logo.dart';
import '../widgets/state_message.dart';
import 'detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.settings});

  final AppSettings settings;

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
  late AppSettings settings;

  @override
  void initState() {
    super.initState();
    settings = widget.settings;
    settings.addListener(_onSettingsChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => fetchNews());
  }

  @override
  void dispose() {
    settings.removeListener(_onSettingsChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onSettingsChanged() {
    if (mounted) setState(() {});
  }

  Future<void> fetchNews() async {
    await EnvConfig.ready;
    if (EnvConfig.newsApiKey.isEmpty) {
      _showNewsError(
        'Add NEWS_API_KEY with --dart-define, env.json, or platform env to load live headlines.',
      );
      return;
    }

    if (!settings.isCategoryEnabled(selectedCategory)) {
      final firstEnabled = settings.preferredCategories.firstOrNull;
      if (firstEnabled != null) {
        selectedCategory = firstEnabled;
      }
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
        'apiKey': EnvConfig.newsApiKey,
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
    final textScale = widget.settings.textScale;
    final theme = Theme.of(context);

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
      child: Scaffold(
        appBar: AppBar(
          leading: Padding(
            padding: const EdgeInsets.only(left: 12),
            child: SpillLogo(size: 28),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: TextSpan(
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    fontSize: 20,
                    color: theme.colorScheme.onSurface,
                  ),
                  children: [
                    const TextSpan(text: 'Spill The '),
                    TextSpan(
                      text: 'News',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFFD32F2F),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'Real News. Real Fast.',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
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
                  child: StateMessage(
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
                  child: StateMessage(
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
                      isSaved: settings.isSaved(article.cacheKey),
                      onToggleSave: () => settings.toggleSaved(article),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => DetailScreen(
                              article: article,
                              settings: settings,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearchAndCategoryBar() {
    final enabledCategories = newsCategories
        .where((c) => settings.isCategoryEnabled(c.apiValue))
        .toList();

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
              itemCount: enabledCategories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = enabledCategories[index];
                final isSelected = selectedCategory == category.apiValue;
                return ChoiceChip(
                  label: Text(category.label),
                  selected: isSelected,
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

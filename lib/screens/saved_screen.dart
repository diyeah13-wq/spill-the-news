import 'package:flutter/material.dart';

import '../app_settings.dart';
import '../widgets/news_card.dart';
import '../widgets/spill_logo.dart';
import 'detail_screen.dart';

class SavedScreen extends StatefulWidget {
  const SavedScreen({super.key, required this.settings});

  final AppSettings settings;

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  late AppSettings settings;

  @override
  void initState() {
    super.initState();
    settings = widget.settings;
    settings.addListener(_onSettingsChanged);
  }

  @override
  void dispose() {
    settings.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final articles = settings.savedArticles;

    return Scaffold(
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsets.only(left: 12),
          child: SpillLogo(size: 28),
        ),
        title: const Text('Saved'),
      ),
      body: articles.isEmpty
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.bookmark_border_rounded,
                    size: 44,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No saved articles',
                    style: Theme.of(context).textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap the bookmark icon on any article to save it here.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          )
        : RefreshIndicator(
            onRefresh: () async => setState(() {}),
            child: ListView.builder(
              padding: const EdgeInsets.only(top: 8),
              itemCount: articles.length,
              itemBuilder: (context, index) {
                final article = articles[index];
                return NewsArticleCard(
                  article: article,
                  isSaved: true,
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
          ),
    );
  }
}

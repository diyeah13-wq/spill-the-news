import 'package:flutter_test/flutter_test.dart';

import 'package:spill_the_news/models/news_article.dart';

void main() {
  test('NewsArticle cacheKey uses url when available', () {
    final article = NewsArticle(
      title: 'Test',
      source: 'Source',
      summary: 'Summary',
      content: 'Content',
      time: '',
      url: 'https://example.com/article',
      imageUrl: '',
      category: 'general',
    );
    expect(article.cacheKey, 'https://example.com/article');
  });

  test('NewsArticle cacheKey falls back to source-title', () {
    final article = NewsArticle(
      title: 'Test Title',
      source: 'My Source',
      summary: 'Summary',
      content: 'Content',
      time: '',
      url: '',
      imageUrl: '',
      category: 'general',
    );
    expect(article.cacheKey, 'My Source-Test Title');
  });
}

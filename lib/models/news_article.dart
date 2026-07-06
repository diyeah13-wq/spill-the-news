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

  Map<String, dynamic> toJson() => {
    'title': title,
    'source': source,
    'summary': summary,
    'content': content,
    'time': time,
    'url': url,
    'imageUrl': imageUrl,
    'category': category,
  };

  factory NewsArticle.fromJson(Map<String, dynamic> json) => NewsArticle(
    title: json['title'] as String? ?? '',
    source: json['source'] as String? ?? '',
    summary: json['summary'] as String? ?? '',
    content: json['content'] as String? ?? '',
    time: json['time'] as String? ?? '',
    url: json['url'] as String? ?? '',
    imageUrl: json['imageUrl'] as String? ?? '',
    category: json['category'] as String? ?? 'general',
  );
}

const List<NewsCategory> newsCategories = [
  NewsCategory('general', 'For You'),
  NewsCategory('business', 'Finance'),
  NewsCategory('entertainment', 'Culture'),
  NewsCategory('health', 'Health'),
  NewsCategory('science', 'Science'),
  NewsCategory('sports', 'Sports'),
  NewsCategory('technology', 'Tech'),
];

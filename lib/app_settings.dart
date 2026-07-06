import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models/news_article.dart';

class AppSettings extends ChangeNotifier {
  // Theme
  static const _themeKey = 'theme_mode';
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;
  bool get isSystemMode => _themeMode == ThemeMode.system;

  // Notifications
  bool dailyDigest = true;
  bool breakingNews = true;

  // Preferred categories (all enabled by default)
  List<String> _preferredCategories = [];
  static const List<String> allCategoryKeys = [
    'general', 'business', 'entertainment', 'health', 'science', 'sports', 'technology',
  ];

  List<String> get preferredCategories =>
      _preferredCategories.isEmpty ? allCategoryKeys : _preferredCategories;

  // Text size
  double textScale = 1.0;

  // Saved articles
  final Set<String> _savedKeys = {};
  final List<NewsArticle> _savedArticlesList = [];

  Set<String> get savedKeys => Set.unmodifiable(_savedKeys);
  List<NewsArticle> get savedArticles => List.unmodifiable(_savedArticlesList);
  int get savedCount => _savedKeys.length;

  bool isSaved(String cacheKey) => _savedKeys.contains(cacheKey);

  Future<void> toggleSaved(NewsArticle article) async {
    if (_savedKeys.contains(article.cacheKey)) {
      _savedKeys.remove(article.cacheKey);
      _savedArticlesList.removeWhere((a) => a.cacheKey == article.cacheKey);
    } else {
      _savedKeys.add(article.cacheKey);
      _savedArticlesList.add(article);
    }
    notifyListeners();
    await _persistSaved();
  }

  Future<void> removeSaved(String cacheKey) async {
    _savedKeys.remove(cacheKey);
    _savedArticlesList.removeWhere((a) => a.cacheKey == cacheKey);
    notifyListeners();
    await _persistSaved();
  }

  Future<void> _persistSaved() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('saved_keys', _savedKeys.toList());
    final articlesJson = _savedArticlesList.map((a) => a.toJson()).toList();
    await prefs.setString('saved_articles', jsonEncode(articlesJson));
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();

    // Theme
    final themeValue = prefs.getString(_themeKey) ?? ThemeMode.system.name;
    _themeMode = ThemeMode.values.firstWhere(
      (e) => e.name == themeValue,
      orElse: () => ThemeMode.system,
    );

    // Notifications
    dailyDigest = prefs.getBool('settings_daily_digest') ?? true;
    breakingNews = prefs.getBool('settings_breaking_news') ?? true;

    // Categories
    final catJson = prefs.getString('settings_preferred_categories');
    if (catJson != null) {
      _preferredCategories = (jsonDecode(catJson) as List<dynamic>).cast<String>();
    }

    // Text size
    textScale = prefs.getDouble('settings_text_scale') ?? 1.0;

    // Saved articles
    final savedKeysList = prefs.getStringList('saved_keys') ?? [];
    _savedKeys.addAll(savedKeysList);
    final savedJson = prefs.getString('saved_articles');
    if (savedJson != null) {
      final list = jsonDecode(savedJson) as List<dynamic>;
      _savedArticlesList.addAll(
        list.map((e) => NewsArticle.fromJson(e as Map<String, dynamic>)),
      );
    }

    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
  }

  Future<void> setDailyDigest(bool value) async {
    dailyDigest = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('settings_daily_digest', value);
  }

  Future<void> setBreakingNews(bool value) async {
    breakingNews = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('settings_breaking_news', value);
  }

  Future<void> toggleCategory(String category) async {
    if (_preferredCategories.contains(category)) {
      _preferredCategories.remove(category);
    } else {
      _preferredCategories.add(category);
    }
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'settings_preferred_categories',
      jsonEncode(_preferredCategories),
    );
  }

  bool isCategoryEnabled(String category) =>
      preferredCategories.contains(category);

  Future<void> setTextScale(double value) async {
    textScale = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('settings_text_scale', value);
  }

  Future<void> clearCache() async {
    _spillCache.clear();
    notifyListeners();
  }

  static final Map<String, String> _spillCache = {};
  static Map<String, String> get spillCache => _spillCache;
}

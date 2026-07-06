# spill_the_news

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Local API keys

You need a [NewsAPI](https://newsapi.org) key and a [Gemini](https://ai.google.dev) key.

### Option 1: env.json (easiest)

```bash
cp env.example.json env.json
# Edit env.json with your real keys
flutter run
```

### Option 2: --dart-define

```bash
flutter run --dart-define=NEWS_API_KEY=your_newsapi_key --dart-define=GEMINI_API_KEY=your_gemini_key
```

### Option 3: Platform environment variables

Set `NEWS_API_KEY` and `GEMINI_API_KEY` in your system environment.

**Do not commit real API keys to source control.** `env.json` is in `.gitignore`.

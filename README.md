Spill the News

Real News. Real Fast.

Spill the News is a Flutter-based news application that combines live headlines with AI-powered explanations and conversational Q&A.

Built to make staying informed simpler, it presents news in a clean, accessible interface and helps readers understand the context behind the headlines.

Features

- Live News Feed — Fetches headlines from NewsAPI, organized by category.
- Search & Filtering — Search for topics and browse news across categories including technology, business, science, and entertainment.
- AI News Breakdowns — Uses Google's Gemini model to explain articles in simple language, covering what happened and why it matters.
- Ask About an Article — An AI-powered chat interface for asking follow-up questions about a selected story.
- Bookmarks — Save articles for later using local device storage.
- Personalization — Configure preferred news categories, text size, and light or dark appearance.
- Notification Integration — Includes Firebase Cloud Messaging initialization and handling for breaking-news notifications.

Tech Stack

Technology| Purpose
Flutter & Dart| Application development and UI
NewsAPI| News retrieval
Google Gemini| AI-generated explanations and article Q&A
Firebase Cloud Messaging| Push notification integration
SharedPreferences| Local persistence of bookmarks and settings
HTTP| API requests

Project Structure

lib/
├── main.dart
├── app_settings.dart
├── env_config.dart
├── models/
├── providers/
├── screens/
│   ├── home_screen.dart
│   ├── detail_screen.dart
│   ├── saved_screen.dart
│   └── settings_screen.dart
├── utils/
└── widgets/

The application separates its screens, data models, state management, and reusable interface components.

Getting Started

Prerequisites

- Flutter SDK compatible with the project's Dart SDK requirements
- A NewsAPI key
- A Google Gemini API key
- An Android device or emulator for Android testing

Installation

Clone the repository:

git clone https://github.com/diyeah13-wq/spill-the-news.git

cd spill-the-news

Install dependencies:

flutter pub get

Configure your API keys using the provided example:

cp env.example.json env.json

Replace the placeholder values in "env.json" with your own API keys.

Alternatively, provide the keys when running the application:

flutter run --dart-define=NEWS_API_KEY=your_newsapi_key --dart-define=GEMINI_API_KEY=your_gemini_api_key

Security: Never commit actual API keys or credentials. The project excludes "env.json" through ".gitignore".

Firebase Messaging also requires appropriate Firebase project configuration for supported platforms.

How It Works

1. The application retrieves news headlines from NewsAPI.
2. Users browse categories, search for topics, and open articles.
3. Gemini generates a concise explanation using the article information available from the news API.
4. Users can ask follow-up questions through an article-specific chat interface.
5. Bookmarks and user preferences are stored locally using SharedPreferences.

Notes

- An internet connection is required to retrieve news and generate AI responses.
- AI-generated explanations may contain inaccuracies and should be checked against the original reporting.
- NewsAPI access and usage limits depend on the API plan.
- Firebase notification delivery depends on external project configuration.

Author

Diya Joy

Computer Science undergraduate interested in software development and AI-powered applications.

"GitHub" (https://github.com/diyeah13-wq) 
"LinkedIn" (https://www.linkedin.com/in/diya-joy-02883a36b/)

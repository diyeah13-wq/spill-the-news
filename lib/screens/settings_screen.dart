import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_settings.dart';
import '../models/news_article.dart';
import '../widgets/spill_logo.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.settings});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsets.only(left: 12),
          child: SpillLogo(size: 28),
        ),
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionHeader(context, 'Notifications'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Daily digest'),
                  subtitle: const Text('A roundup of top stories every morning'),
                  value: settings.dailyDigest,
                  activeTrackColor: accent,
                  onChanged: (v) => settings.setDailyDigest(v),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                SwitchListTile(
                  title: const Text('Breaking news'),
                  subtitle: const Text('Get notified when big stories drop'),
                  value: settings.breakingNews,
                  activeTrackColor: accent,
                  onChanged: (v) => settings.setBreakingNews(v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _sectionHeader(context, 'Topics'),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: newsCategories.map((cat) {
                  final enabled = settings.isCategoryEnabled(cat.apiValue);
                  return FilterChip(
                    label: Text(cat.label),
                    selected: enabled,
                    onSelected: (_) => settings.toggleCategory(cat.apiValue),
                    selectedColor: accent.withAlpha(40),
                    checkmarkColor: accent,
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 24),
          _sectionHeader(context, 'Appearance'),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Theme', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          icon: Icon(Icons.brightness_auto_rounded),
                          label: Text('System'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode_rounded),
                          label: Text('Light'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode_rounded),
                          label: Text('Dark'),
                        ),
                      ],
                      selected: {settings.themeMode},
                      onSelectionChanged: (s) =>
                          settings.setThemeMode(s.first),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text('Text size', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.text_fields, size: 18),
                      Expanded(
                        child: Slider(
                          value: settings.textScale,
                          min: 0.8,
                          max: 1.4,
                          divisions: 6,
                          label: '${settings.textScale.toStringAsFixed(1)}x',
                          activeColor: accent,
                          onChanged: (v) => settings.setTextScale(v),
                        ),
                      ),
                      const Icon(Icons.text_fields, size: 24),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          _sectionHeader(context, 'Saved articles'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.bookmark_outlined, color: accent),
                  title: const Text('Saved articles'),
                  subtitle: Text('${settings.savedCount} article${settings.savedCount == 1 ? '' : 's'} saved'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {},
                ),
                if (settings.savedCount > 0) ...[
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: Icon(Icons.delete_sweep_outlined, color: accent),
                    title: const Text('Clear all saved articles'),
                    onTap: () async {
                      for (final key in List<String>.from(settings.savedKeys)) {
                        await settings.removeSaved(key);
                      }
                      HapticFeedback.lightImpact();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Saved articles cleared'),
                            duration: Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          _sectionHeader(context, 'Data'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.delete_sweep_outlined, color: accent),
                  title: const Text('Clear AI spill cache'),
                  subtitle: const Text('Removes saved explanations to free up space'),
                  onTap: () {
                    settings.clearCache();
                    HapticFeedback.lightImpact();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Cache cleared'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _sectionHeader(context, 'About'),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.info_outline_rounded),
                  title: Text('Version'),
                  subtitle: Text('1.0.0'),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text('Licenses'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: 'Spill the News',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title) {
    final theme = Theme.of(context);
    return Text(
      title,
      style: theme.textTheme.titleSmall?.copyWith(
        color: theme.colorScheme.primary,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

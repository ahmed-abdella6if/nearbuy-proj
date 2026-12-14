import 'package:aha/app_state.dart';
import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  static const routeName = 'settings_screen';
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppState.isDarkMode,
      builder: (context, isDark, _) {
        final colors = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: AppBar(
            title: ValueListenableBuilder<String>(
              valueListenable: AppState.language,
              builder: (context, lang, _) {
                return Text(lang == 'en' ? 'Settings' : 'الإعدادات');
              },
            ),
          ),
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                /// -------- Preferences --------
                ValueListenableBuilder<String>(
                  valueListenable: AppState.language,
                  builder: (context, lang, _) {
                    return Text(
                      lang == 'en' ? 'Preferences' : 'التفضيلات',
                      style: Theme.of(context).textTheme.titleLarge,
                    );
                  },
                ),

                const SizedBox(height: 12),

                /// Notifications toggle
                ValueListenableBuilder<bool>(
                  valueListenable: AppState.notificationsEnabled,
                  builder: (context, enabled, _) {
                    return SwitchListTile(
                      title: ValueListenableBuilder<String>(
                        valueListenable: AppState.language,
                        builder: (context, lang, _) {
                          return Text(
                            lang == 'en' ? 'Enable Notifications' : 'تفعيل الإشعارات',
                          );
                        },
                      ),
                      subtitle: Text(AppState.language.value == 'en'
                          ? 'Show a message when a supermarket sends you an offer'
                          : 'إظهار رسالة عندما يرسل لك سوبر ماركت عرضاً'),
                      value: enabled,
                      activeColor: colors.primary,
                      onChanged: (value) => AppState.toggleNotifications(),
                    );
                  },
                ),

                /// -------- Dark Mode --------
                SwitchListTile(
                  title: ValueListenableBuilder<String>(
                    valueListenable: AppState.language,
                    builder: (context, lang, _) {
                      return Text(
                        lang == 'en' ? 'Dark Mode' : 'الوضع الليلي',
                      );
                    },
                  ),
                  value: AppState.isDarkMode.value,
                  activeColor: colors.primary,
                  onChanged: (value) => AppState.toggleDarkMode(),
                ),

                const Divider(height: 40),

                /// -------- Language --------
                ValueListenableBuilder<String>(
                  valueListenable: AppState.language,
                  builder: (context, lang, _) {
                    return Text(
                      lang == 'en' ? 'Language' : 'اللغة',
                      style: Theme.of(context).textTheme.titleLarge,
                    );
                  },
                ),

                const SizedBox(height: 10),

                ListTile(
                  leading: const Icon(Icons.language),
                  title: ValueListenableBuilder<String>(
                    valueListenable: AppState.language,
                    builder: (context, lang, _) {
                      return Text(
                        lang == 'en' ? 'Language: English' : 'اللغة: العربية',
                      );
                    },
                  ),
                  trailing: ElevatedButton(
                    onPressed: AppState.toggleLanguage,
                    child: ValueListenableBuilder<String>(
                      valueListenable: AppState.language,
                      builder: (context, lang, _) {
                        return Text(lang == 'en' ? 'AR' : 'EN');
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

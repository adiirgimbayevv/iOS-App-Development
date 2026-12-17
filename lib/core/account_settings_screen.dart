import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';

class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  static const _notifKey = 'settings_notifications';
  static const _reminderKey = 'settings_workout_reminders';
  static const _privateKey = 'settings_private_profile';
  static const _langKey = 'settings_language';

  bool _notifications = true;
  bool _workoutReminders = true;
  bool _privateProfile = false;
  String _language = 'English';

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _notifications = prefs.getBool(_notifKey) ?? true;
      _workoutReminders = prefs.getBool(_reminderKey) ?? true;
      _privateProfile = prefs.getBool(_privateKey) ?? false;
      _language = prefs.getString(_langKey) ?? 'English';
    });
  }

  Future<void> _saveBool(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  Future<void> _saveString(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? AppColors.muted : const Color(0xFF6B6280);

    return Scaffold(
      appBar: AppBar(title: const Text('Account Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsCard(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.notifications_outlined, color: AppColors.purpleGlow),
                title: const Text('Push Notifications'),
                subtitle: Text('Order updates and store promos', style: TextStyle(color: muted, fontSize: 12)),
                value: _notifications,
                onChanged: (v) {
                  setState(() => _notifications = v);
                  _saveBool(_notifKey, v);
                },
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(Icons.alarm_outlined, color: AppColors.purpleGlow),
                title: const Text('Workout Reminders'),
                subtitle: Text('Daily training & hydration alerts', style: TextStyle(color: muted, fontSize: 12)),
                value: _workoutReminders,
                onChanged: (v) {
                  setState(() => _workoutReminders = v);
                  _saveBool(_reminderKey, v);
                },
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(Icons.lock_outline, color: AppColors.purpleGlow),
                title: const Text('Private Profile'),
                subtitle: Text('Hide activity from public leaderboard', style: TextStyle(color: muted, fontSize: 12)),
                value: _privateProfile,
                onChanged: (v) {
                  setState(() => _privateProfile = v);
                  _saveBool(_privateKey, v);
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsCard(
            children: [
              ListTile(
                leading: const Icon(Icons.language, color: AppColors.purpleGlow),
                title: const Text('Language'),
                trailing: DropdownButton<String>(
                  value: _language,
                  underline: const SizedBox.shrink(),
                  dropdownColor: scheme.surface,
                  items: const ['English', 'Русский', 'Қазақша']
                      .map((lang) => DropdownMenuItem(value: lang, child: Text(lang)))
                      .toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _language = v);
                    _saveString(_langKey, v);
                  },
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.info_outline, color: AppColors.purpleGlow),
                title: const Text('App Version'),
                trailing: Text('v1.0.0', style: TextStyle(color: muted)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final List<Widget> children;

  const _SettingsCard({required this.children});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outline),
      ),
      child: Column(children: children),
    );
  }
}

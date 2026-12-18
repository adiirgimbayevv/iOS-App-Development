import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_theme.dart';
import '../core/models.dart';
import '../main.dart';

class NotesVaultScreen extends StatefulWidget {
  final String userEmail;

  const NotesVaultScreen({super.key, this.userEmail = 'guest'});

  @override
  State<NotesVaultScreen> createState() => _NotesVaultScreenState();
}

class _NotesVaultScreenState extends State<NotesVaultScreen> {
  static const String _themeKey = 'app_theme_dark_mode';

  String get _usernameKey =>
      'user_display_name_${widget.userEmail.trim().toLowerCase()}';
  String get _notesKey =>
      'offline_notes_json_${widget.userEmail.trim().toLowerCase()}';

  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  String _displayName = 'Guest User';
  List<NoteItem> _notes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadVaultData();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadVaultData() async {
    final prefs = await SharedPreferences.getInstance();
    final savedName = prefs.getString(_usernameKey) ?? 'Guest User';
    final savedNotesJson = prefs.getString(_notesKey);

    List<NoteItem> loadedNotes = [];
    if (savedNotesJson != null && savedNotesJson.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(savedNotesJson);
        loadedNotes = decoded
            .map((item) => NoteItem.fromJson(Map<String, dynamic>.from(item as Map)))
            .toList();
      } catch (_) {
        loadedNotes = [];
      }
    }

    if (!mounted) return;
    setState(() {
      _displayName = savedName;
      _usernameController.text = savedName == 'Guest User' ? '' : savedName;
      _notes = loadedNotes;
      _isLoading = false;
    });
  }

  Future<void> _toggleTheme(bool value) async {
    SportNutritionApp.themeNotifier.value = value;
    setState(() {});
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_themeKey, value);
  }

  Future<void> _saveUsername() async {
    final trimmed = _usernameController.text.trim();
    final newName = trimmed.isEmpty ? 'Guest User' : trimmed;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_usernameKey, newName);

    if (!mounted) return;
    setState(() {
      _displayName = newName;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Username saved as "$newName"')),
    );
  }

  Future<void> _persistNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = jsonEncode(_notes.map((n) => n.toJson()).toList());
    await prefs.setString(_notesKey, jsonString);
  }

  Future<void> _addNote() async {
    final title = _noteController.text.trim();
    if (title.isEmpty) return;

    final now = DateTime.now();
    final twoDigitMin = now.minute.toString().padLeft(2, '0');
    final dateText = '${now.day}.${now.month}.${now.year} ${now.hour}:$twoDigitMin';

    final newNote = NoteItem(
      id: now.millisecondsSinceEpoch.toString(),
      title: title,
      dateText: dateText,
      isCompleted: false,
    );

    setState(() {
      _notes.insert(0, newNote);
      _noteController.clear();
    });

    await _persistNotes();
  }

  Future<void> _toggleNote(int index) async {
    final current = _notes[index];
    setState(() {
      _notes[index] = current.copyWith(isCompleted: !current.isCompleted);
    });
    await _persistNotes();
  }

  Future<void> _deleteNote(int index) async {
    setState(() {
      _notes.removeAt(index);
    });
    await _persistNotes();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = scheme.surface;
    final borderColor = scheme.outline;
    final textColor = scheme.onSurface;
    final mutedColor = isDark ? AppColors.muted : const Color(0xFF6B6280);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notes & Settings Vault'),
        automaticallyImplyLeading: false,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: AppColors.purpleDeep.withValues(alpha: 0.2),
                            child: const Icon(Icons.person, color: AppColors.purpleGlow),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Welcome, $_displayName',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: textColor,
                                  ),
                                ),
                                Text(
                                  'Offline-First Local Vault',
                                  style: TextStyle(fontSize: 13, color: mutedColor),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _usernameController,
                              style: TextStyle(color: textColor),
                              decoration: const InputDecoration(
                                labelText: 'Display Name',
                                hintText: 'Enter your username',
                                prefixIcon: Icon(Icons.badge_outlined),
                              ),
                              onSubmitted: (_) => _saveUsername(),
                            ),
                          ),
                          const SizedBox(width: 10),
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed: _saveUsername,
                              child: const Text('Save'),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Dark Mode',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                        subtitle: Text(
                          'Persisted in SharedPreferences (no launch flicker)',
                          style: TextStyle(fontSize: 12, color: mutedColor),
                        ),
                        secondary: Icon(
                          isDark ? Icons.dark_mode : Icons.light_mode,
                          color: AppColors.purpleGlow,
                        ),
                        value: isDark,
                        onChanged: _toggleTheme,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _noteController,
                        style: TextStyle(color: textColor),
                        decoration: const InputDecoration(
                          labelText: 'New Note',
                          hintText: 'Write a note to store offline...',
                          prefixIcon: Icon(Icons.edit_note),
                        ),
                        onSubmitted: (_) => _addNote(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _addNote,
                        icon: const Icon(Icons.add),
                        label: const Text('Add'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Saved Notes (${_notes.length})',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    Text(
                      'JSON Cached',
                      style: TextStyle(fontSize: 12, color: mutedColor),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (_notes.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.note_alt_outlined, size: 48, color: mutedColor),
                        const SizedBox(height: 10),
                        Text(
                          'No offline notes yet',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Add a note above — it will survive app restarts.',
                          style: TextStyle(color: mutedColor),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _notes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final note = _notes[index];
                      return Container(
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderColor),
                        ),
                        child: ListTile(
                          leading: Checkbox(
                            value: note.isCompleted,
                            onChanged: (_) => _toggleNote(index),
                          ),
                          title: Text(
                            note.title,
                            style: TextStyle(
                              color: textColor,
                              fontWeight: FontWeight.w600,
                              decoration: note.isCompleted
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                            ),
                          ),
                          subtitle: Text(
                            note.dateText,
                            style: TextStyle(fontSize: 12, color: mutedColor),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                            onPressed: () => _deleteNote(index),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
    );
  }
}

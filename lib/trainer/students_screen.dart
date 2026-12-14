import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/models.dart';
import '../core/supabase_service.dart';

class StudentsScreen extends StatefulWidget {
  final AppUser user;

  const StudentsScreen({super.key, required this.user});

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final SupabaseService _supabase = SupabaseService();

  List<StudentResultItem> _students = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadStudents();
  }

  Future<void> _loadStudents() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final fetched = await _supabase.fetchStudentResults(widget.user.email);
      if (!mounted) return;
      setState(() {
        _students = fetched;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _showAddStudentDialog() async {
    final nameController = TextEditingController();
    final goalController = TextEditingController();
    final resultController = TextEditingController();
    int progress = 50;

    final shouldAdd = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text(
            'Add Student',
            style: TextStyle(color: AppColors.text),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  style: const TextStyle(color: AppColors.text),
                  decoration: const InputDecoration(labelText: 'Student Name'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: goalController,
                  style: const TextStyle(color: AppColors.text),
                  decoration: const InputDecoration(labelText: 'Goal (e.g. Muscle Gain)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: resultController,
                  style: const TextStyle(color: AppColors.text),
                  decoration: const InputDecoration(
                    labelText: 'Current Result',
                    hintText: 'Bench 85 kg, Weight 74 kg',
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Progress:', style: TextStyle(color: AppColors.muted)),
                    Text(
                      '$progress%',
                      style: const TextStyle(
                        color: AppColors.purpleGlow,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: progress.toDouble(),
                  min: 0,
                  max: 100,
                  divisions: 20,
                  activeColor: AppColors.purpleGlow,
                  onChanged: (v) => setDialogState(() => progress = v.round()),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (shouldAdd == true && nameController.text.trim().isNotEmpty) {
      try {
        final created = await _supabase.addStudentResult(
          trainerEmail: widget.user.email,
          studentName: nameController.text.trim(),
          goal: goalController.text.trim().isEmpty
              ? 'General Fitness'
              : goalController.text.trim(),
          resultSummary: resultController.text.trim().isEmpty
              ? 'Started program'
              : resultController.text.trim(),
          progressPercent: progress,
        );
        if (!mounted) return;
        setState(() => _students.insert(0, created));
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add student: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }

    nameController.dispose();
    goalController.dispose();
    resultController.dispose();
  }

  Future<void> _showUpdateResultDialog(int index) async {
    final student = _students[index];
    final resultController = TextEditingController(text: student.resultSummary);
    int progress = student.progressPercent;

    final shouldUpdate = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(
            'Update ${student.studentName}',
            style: const TextStyle(color: AppColors.text),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: resultController,
                style: const TextStyle(color: AppColors.text),
                decoration: const InputDecoration(labelText: 'Latest Result'),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Progress:', style: TextStyle(color: AppColors.muted)),
                  Text(
                    '$progress%',
                    style: const TextStyle(
                      color: AppColors.purpleGlow,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Slider(
                value: progress.toDouble(),
                min: 0,
                max: 100,
                divisions: 20,
                activeColor: AppColors.purpleGlow,
                onChanged: (v) => setDialogState(() => progress = v.round()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );

    if (shouldUpdate == true) {
      final newSummary = resultController.text.trim();
      setState(() {
        _students[index] = student.copyWith(
          resultSummary: newSummary,
          progressPercent: progress,
        );
      });
      try {
        await _supabase.updateStudentResult(
          id: student.id,
          resultSummary: newSummary,
          progressPercent: progress,
        );
      } catch (e) {
        if (!mounted) return;
        setState(() => _students[index] = student);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Update failed: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }

    resultController.dispose();
  }

  Future<void> _deleteStudent(int index) async {
    final student = _students[index];
    setState(() => _students.removeAt(index));
    try {
      await _supabase.deleteStudentResult(student.id);
    } catch (_) {
      if (!mounted) return;
      setState(() => _students.insert(index, student));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Students'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_alt_1),
            tooltip: 'Add Student',
            onPressed: _showAddStudentDialog,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.purpleGlow),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.cloud_off, size: 56, color: AppColors.danger),
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.muted),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: _loadStudents,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  color: AppColors.purpleGlow,
                  onRefresh: _loadStudents,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.groups, color: AppColors.purpleGlow, size: 28),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Active Athletes: ${_students.length}',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.text,
                                    ),
                                  ),
                                  const Text(
                                    'Results synced with Supabase PostgreSQL',
                                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_students.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'No students yet. Tap + to add an athlete.',
                              style: TextStyle(color: AppColors.muted),
                            ),
                          ),
                        )
                      else
                        ...List.generate(_students.length, (index) {
                          final s = _students[index];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor: AppColors.purple.withValues(alpha: 0.2),
                                      child: Text(
                                        s.studentName.isNotEmpty
                                            ? s.studentName[0].toUpperCase()
                                            : 'A',
                                        style: const TextStyle(
                                          color: AppColors.purpleGlow,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            s.studentName,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.text,
                                            ),
                                          ),
                                          Text(
                                            s.goal,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: AppColors.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 20,
                                        color: AppColors.purpleGlow,
                                      ),
                                      onPressed: () => _showUpdateResultDialog(index),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 20,
                                        color: AppColors.danger,
                                      ),
                                      onPressed: () => _deleteStudent(index),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  s.resultSummary,
                                  style: const TextStyle(
                                    color: AppColors.text,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(6),
                                        child: LinearProgressIndicator(
                                          value: s.progressPercent.clamp(0, 100) / 100,
                                          minHeight: 7,
                                          backgroundColor: AppColors.surfaceLight,
                                          color: AppColors.purpleGlow,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      '${s.progressPercent}%',
                                      style: const TextStyle(
                                        color: AppColors.purpleGlow,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
    );
  }
}

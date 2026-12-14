import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/models.dart';
import '../core/supabase_service.dart';

class TrainingProgramScreen extends StatefulWidget {
  final AppUser user;

  const TrainingProgramScreen({super.key, required this.user});

  @override
  State<TrainingProgramScreen> createState() => _TrainingProgramScreenState();
}

class _TrainingProgramScreenState extends State<TrainingProgramScreen> {
  final SupabaseService _supabase = SupabaseService();

  List<TrainingProgramItem> _items = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadWorkouts();
  }

  Future<void> _loadWorkouts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final fetched = await _supabase.fetchTrainingPrograms(widget.user.email);
      if (!mounted) return;
      setState(() {
        _items = fetched;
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

  Future<void> _toggleCompleted(int index) async {
    final item = _items[index];
    final next = !item.isCompleted;
    setState(() {
      _items[index] = item.copyWith(isCompleted: next);
    });
    try {
      await _supabase.toggleTrainingCompleted(item.id, next);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _items[index] = item;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sync failed: $e'),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _deleteWorkout(int index) async {
    final item = _items[index];
    setState(() => _items.removeAt(index));
    try {
      await _supabase.deleteTrainingProgram(item.id);
    } catch (_) {
      if (!mounted) return;
      setState(() => _items.insert(index, item));
    }
  }

  Future<void> _showAddWorkoutDialog() async {
    final dayController = TextEditingController(text: 'Saturday');
    final titleController = TextEditingController();
    final exercisesController = TextEditingController();

    final shouldAdd = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text(
          'Add Workout',
          style: TextStyle(color: AppColors.text),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: dayController,
                style: const TextStyle(color: AppColors.text),
                decoration: const InputDecoration(labelText: 'Day (e.g. Monday)'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleController,
                style: const TextStyle(color: AppColors.text),
                decoration: const InputDecoration(labelText: 'Workout Title'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: exercisesController,
                maxLines: 2,
                style: const TextStyle(color: AppColors.text),
                decoration: const InputDecoration(
                  labelText: 'Exercises & Sets',
                  hintText: 'Squats 4x8, Lunges 3x12...',
                ),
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
    );

    if (shouldAdd == true && titleController.text.trim().isNotEmpty) {
      try {
        final created = await _supabase.addTrainingProgram(
          userEmail: widget.user.email,
          dayLabel: dayController.text.trim().isEmpty
              ? 'Workout'
              : dayController.text.trim(),
          title: titleController.text.trim(),
          exercises: exercisesController.text.trim().isEmpty
              ? 'Custom athlete session'
              : exercisesController.text.trim(),
        );
        if (!mounted) return;
        setState(() => _items.add(created));
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save workout: $e'),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }

    dayController.dispose();
    titleController.dispose();
    exercisesController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final completedCount = _items.where((i) => i.isCompleted).length;
    final progress = _items.isEmpty ? 0.0 : completedCount / _items.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Training Program'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Add Workout',
            onPressed: _showAddWorkoutDialog,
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
                          onPressed: _loadWorkouts,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  color: AppColors.purpleGlow,
                  onRefresh: _loadWorkouts,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Weekly Progress',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.text,
                                  ),
                                ),
                                Text(
                                  '$completedCount / ${_items.length} done',
                                  style: const TextStyle(
                                    color: AppColors.purpleGlow,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 8,
                                backgroundColor: AppColors.surfaceLight,
                                color: AppColors.purpleGlow,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Synced with Supabase PostgreSQL',
                              style: TextStyle(fontSize: 12, color: AppColors.muted),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_items.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'No workouts yet. Tap + to add your training plan.',
                              style: TextStyle(color: AppColors.muted),
                            ),
                          ),
                        )
                      else
                        ...List.generate(_items.length, (index) {
                          final item = _items[index];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              leading: Checkbox(
                                value: item.isCompleted,
                                onChanged: (_) => _toggleCompleted(index),
                              ),
                              title: Text(
                                '${item.dayLabel} — ${item.title}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.text,
                                  decoration: item.isCompleted
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                ),
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  item.exercises,
                                  style: const TextStyle(color: AppColors.muted),
                                ),
                              ),
                              trailing: IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: AppColors.danger,
                                ),
                                onPressed: () => _deleteWorkout(index),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
    );
  }
}

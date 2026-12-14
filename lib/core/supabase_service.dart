import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

class SupabaseService {
  static const String projectUrl = 'https://ycecygqacpylomtdapgf.supabase.co';
  static const String publishableKey =
      'sb_publishable_mrf6TmnnI8gEo76fWVTITw_FZFiJOAi';

  static Map<String, String> _headers({bool returnRepresentation = false}) {
    return {
      'apikey': publishableKey,
      'Content-Type': 'application/json',
      if (returnRepresentation) 'Prefer': 'return=representation',
    };
  }

  Future<AppUser?> fetchUserByEmail(String email) async {
    final cleanEmail = Uri.encodeQueryComponent(email.trim().toLowerCase());
    final uri = Uri.parse(
      '$projectUrl/rest/v1/app_users?email=eq.$cleanEmail&select=*',
    );
    final response = await http
        .get(uri, headers: _headers())
        .timeout(const Duration(seconds: 8));

    if (response.statusCode == 200) {
      final List<dynamic> rows = jsonDecode(response.body) as List<dynamic>;
      if (rows.isEmpty) return null;
      final row = Map<String, dynamic>.from(rows.first as Map);
      return AppUser(
        fullName: row['full_name']?.toString() ?? '',
        email: row['email']?.toString() ?? '',
        role: row['role']?.toString() ?? 'Guest',
        password: row['password']?.toString() ?? '',
      );
    }
    throw Exception('Supabase error (${response.statusCode})');
  }

  Future<void> upsertUser(AppUser user) async {
    final uri = Uri.parse('$projectUrl/rest/v1/app_users?on_conflict=email');
    final response = await http
        .post(
          uri,
          headers: {
            ..._headers(),
            'Prefer': 'resolution=merge-duplicates',
          },
          body: jsonEncode({
            'full_name': user.fullName,
            'email': user.email.trim().toLowerCase(),
            'password': user.password,
            'role': user.role,
          }),
        )
        .timeout(const Duration(seconds: 8));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to save user (${response.statusCode})');
    }
  }

  Future<List<TrainingProgramItem>> fetchTrainingPrograms(
    String userEmail,
  ) async {
    final cleanEmail = userEmail.trim().toLowerCase();
    final encoded = Uri.encodeQueryComponent(cleanEmail);
    final uri = Uri.parse(
      '$projectUrl/rest/v1/training_programs?user_email=eq.$encoded&order=created_at.asc',
    );
    final response = await http
        .get(uri, headers: _headers())
        .timeout(const Duration(seconds: 8));

    if (response.statusCode != 200) {
      throw Exception('Failed to load training program (${response.statusCode})');
    }

    final List<dynamic> rows = jsonDecode(response.body) as List<dynamic>;
    if (rows.isEmpty) {
      return _seedDefaultTrainingProgram(cleanEmail);
    }
    return rows
        .map(
          (row) => TrainingProgramItem.fromJson(
            Map<String, dynamic>.from(row as Map),
          ),
        )
        .toList();
  }

  Future<List<TrainingProgramItem>> _seedDefaultTrainingProgram(
    String email,
  ) async {
    final defaults = [
      {
        'user_email': email,
        'day_label': 'Monday',
        'title': 'Push Day (Chest & Triceps)',
        'exercises': 'Bench Press 4x8, Incline Dumbbell 3x10, Dips 3x12',
        'is_completed': true,
      },
      {
        'user_email': email,
        'day_label': 'Wednesday',
        'title': 'Pull Day (Back & Biceps)',
        'exercises': 'Pull-ups 4x10, Barbell Row 4x8, Hammer Curls 3x12',
        'is_completed': false,
      },
      {
        'user_email': email,
        'day_label': 'Friday',
        'title': 'Leg Day & Core',
        'exercises': 'Squats 4x8, Romanian Deadlift 3x10, Plank 3x60s',
        'is_completed': false,
      },
    ];

    final uri = Uri.parse('$projectUrl/rest/v1/training_programs');
    final response = await http
        .post(
          uri,
          headers: _headers(returnRepresentation: true),
          body: jsonEncode(defaults),
        )
        .timeout(const Duration(seconds: 8));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final List<dynamic> rows = jsonDecode(response.body) as List<dynamic>;
      return rows
          .map(
            (row) => TrainingProgramItem.fromJson(
              Map<String, dynamic>.from(row as Map),
            ),
          )
          .toList();
    }
    return [];
  }

  Future<TrainingProgramItem> addTrainingProgram({
    required String userEmail,
    required String dayLabel,
    required String title,
    required String exercises,
  }) async {
    final uri = Uri.parse('$projectUrl/rest/v1/training_programs');
    final response = await http
        .post(
          uri,
          headers: _headers(returnRepresentation: true),
          body: jsonEncode({
            'user_email': userEmail.trim().toLowerCase(),
            'day_label': dayLabel,
            'title': title,
            'exercises': exercises,
            'is_completed': false,
          }),
        )
        .timeout(const Duration(seconds: 8));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to add workout (${response.statusCode})');
    }
    final List<dynamic> rows = jsonDecode(response.body) as List<dynamic>;
    return TrainingProgramItem.fromJson(
      Map<String, dynamic>.from(rows.first as Map),
    );
  }

  Future<void> toggleTrainingCompleted(String id, bool isCompleted) async {
    final uri = Uri.parse(
      '$projectUrl/rest/v1/training_programs?id=eq.${Uri.encodeQueryComponent(id)}',
    );
    final response = await http
        .patch(
          uri,
          headers: _headers(),
          body: jsonEncode({'is_completed': isCompleted}),
        )
        .timeout(const Duration(seconds: 8));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to update workout (${response.statusCode})');
    }
  }

  Future<void> deleteTrainingProgram(String id) async {
    final uri = Uri.parse(
      '$projectUrl/rest/v1/training_programs?id=eq.${Uri.encodeQueryComponent(id)}',
    );
    final response = await http
        .delete(uri, headers: _headers())
        .timeout(const Duration(seconds: 8));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to delete workout (${response.statusCode})');
    }
  }

  Future<List<StudentResultItem>> fetchStudentResults(
    String trainerEmail,
  ) async {
    final cleanEmail = trainerEmail.trim().toLowerCase();
    final encoded = Uri.encodeQueryComponent(cleanEmail);
    final uri = Uri.parse(
      '$projectUrl/rest/v1/student_results?trainer_email=eq.$encoded&order=updated_at.desc',
    );
    final response = await http
        .get(uri, headers: _headers())
        .timeout(const Duration(seconds: 8));

    if (response.statusCode != 200) {
      throw Exception('Failed to load students (${response.statusCode})');
    }

    final List<dynamic> rows = jsonDecode(response.body) as List<dynamic>;
    if (rows.isEmpty) {
      return _seedDefaultStudents(cleanEmail);
    }
    return rows
        .map(
          (row) => StudentResultItem.fromJson(
            Map<String, dynamic>.from(row as Map),
          ),
        )
        .toList();
  }

  Future<List<StudentResultItem>> _seedDefaultStudents(
    String trainerEmail,
  ) async {
    final defaults = [
      {
        'trainer_email': trainerEmail,
        'student_name': 'Alisher K.',
        'goal': 'Muscle Gain (+5 kg)',
        'result_summary': 'Bench 95 kg (+10 kg), Weight 78 kg',
        'progress_percent': 80,
      },
      {
        'trainer_email': trainerEmail,
        'student_name': 'Dana M.',
        'goal': 'Fat Loss & Conditioning',
        'result_summary': '-4.5 kg in 6 weeks, 5 km in 26 min',
        'progress_percent': 65,
      },
      {
        'trainer_email': trainerEmail,
        'student_name': 'Timur S.',
        'goal': 'Strength Prep',
        'result_summary': 'Squat 130 kg, Deadlift 155 kg',
        'progress_percent': 90,
      },
    ];

    final uri = Uri.parse('$projectUrl/rest/v1/student_results');
    final response = await http
        .post(
          uri,
          headers: _headers(returnRepresentation: true),
          body: jsonEncode(defaults),
        )
        .timeout(const Duration(seconds: 8));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final List<dynamic> rows = jsonDecode(response.body) as List<dynamic>;
      return rows
          .map(
            (row) => StudentResultItem.fromJson(
              Map<String, dynamic>.from(row as Map),
            ),
          )
          .toList();
    }
    return [];
  }

  Future<StudentResultItem> addStudentResult({
    required String trainerEmail,
    required String studentName,
    required String goal,
    required String resultSummary,
    required int progressPercent,
  }) async {
    final uri = Uri.parse('$projectUrl/rest/v1/student_results');
    final response = await http
        .post(
          uri,
          headers: _headers(returnRepresentation: true),
          body: jsonEncode({
            'trainer_email': trainerEmail.trim().toLowerCase(),
            'student_name': studentName,
            'goal': goal,
            'result_summary': resultSummary,
            'progress_percent': progressPercent,
          }),
        )
        .timeout(const Duration(seconds: 8));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to add student (${response.statusCode})');
    }
    final List<dynamic> rows = jsonDecode(response.body) as List<dynamic>;
    return StudentResultItem.fromJson(
      Map<String, dynamic>.from(rows.first as Map),
    );
  }

  Future<void> updateStudentResult({
    required String id,
    required String resultSummary,
    required int progressPercent,
  }) async {
    final uri = Uri.parse(
      '$projectUrl/rest/v1/student_results?id=eq.${Uri.encodeQueryComponent(id)}',
    );
    final response = await http
        .patch(
          uri,
          headers: _headers(),
          body: jsonEncode({
            'result_summary': resultSummary,
            'progress_percent': progressPercent,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          }),
        )
        .timeout(const Duration(seconds: 8));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to update student (${response.statusCode})');
    }
  }

  Future<void> deleteStudentResult(String id) async {
    final uri = Uri.parse(
      '$projectUrl/rest/v1/student_results?id=eq.${Uri.encodeQueryComponent(id)}',
    );
    final response = await http
        .delete(uri, headers: _headers())
        .timeout(const Duration(seconds: 8));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Failed to delete student (${response.statusCode})');
    }
  }
}

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/models.dart';
import 'auth_storage.dart';

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class AuthSuccess extends AuthState {
  final String username;
  final String email;
  final AppUser user;

  const AuthSuccess({
    required this.username,
    required this.email,
    required this.user,
  });

  @override
  List<Object?> get props => [username, email, user];
}

class AuthError extends AuthState {
  final String message;

  const AuthError(this.message);

  @override
  List<Object?> get props => [message];
}

class AuthCubit extends Cubit<AuthState> {
  final AuthStorage _authStorage;

  AuthCubit({AuthStorage? authStorage})
      : _authStorage = authStorage ?? AuthStorage(),
        super(const AuthInitial());

  Future<void> login(String email, String password) async {
    final trimmedEmail = email.trim();
    if (trimmedEmail.isEmpty || password.isEmpty) {
      emit(const AuthError('Please enter both email and password.'));
      return;
    }

    emit(const AuthLoading());
    await Future.delayed(const Duration(milliseconds: 600));

    final normalized = trimmedEmail.toLowerCase();
    final demoAccounts = <String, AppUser>{
      'guest@narxoz.kz': const AppUser(
        fullName: 'Guest Shopper',
        email: 'guest@narxoz.kz',
        role: 'Guest',
        password: '123456',
      ),
      'athlete@narxoz.kz': const AppUser(
        fullName: 'Narxoz Athlete',
        email: 'athlete@narxoz.kz',
        role: 'Athlete',
        password: '123456',
      ),
      'student@narxoz.kz': const AppUser(
        fullName: 'Narxoz Student',
        email: 'student@narxoz.kz',
        role: 'Athlete',
        password: '123456',
      ),
      'trainer@narxoz.kz': const AppUser(
        fullName: 'Coach Bekzat',
        email: 'trainer@narxoz.kz',
        role: 'Trainer',
        password: '123456',
      ),
    };

    if (demoAccounts.containsKey(normalized) && password == '123456') {
      final demoUser = demoAccounts[normalized]!;
      await _authStorage.register(demoUser);
      await _authStorage.login(
        email: demoUser.email,
        password: demoUser.password,
      );
      emit(
        AuthSuccess(
          username: demoUser.fullName,
          email: demoUser.email,
          user: demoUser,
        ),
      );
      return;
    }

    final error = await _authStorage.login(
      email: trimmedEmail,
      password: password,
    );

    if (error != null) {
      emit(AuthError(error));
      return;
    }

    final currentUser = await _authStorage.getCurrentUser();
    if (currentUser == null) {
      emit(const AuthError('Failed to load user session.'));
      return;
    }

    emit(
      AuthSuccess(
        username: currentUser.fullName,
        email: currentUser.email,
        user: currentUser,
      ),
    );
  }

  Future<void> logout() async {
    await _authStorage.logout();
    emit(const AuthInitial());
  }
}

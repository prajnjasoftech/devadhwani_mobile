import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/error/failures.dart';
import '../../../data/models/user_model.dart';
import '../../../domain/repositories/auth_repository.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _authRepository;

  AuthBloc({required AuthRepository authRepository})
      : _authRepository = authRepository,
        super(AuthInitial()) {
    on<AuthCheckRequested>(_onAuthCheckRequested);
    on<AuthLoginRequested>(_onAuthLoginRequested);
    on<AuthLogoutRequested>(_onAuthLogoutRequested);
    on<AuthResetPasswordRequested>(_onAuthResetPasswordRequested);
    on<AuthUserUpdated>(_onAuthUserUpdated);
  }

  UserModel? get currentUser {
    final currentState = state;
    if (currentState is AuthAuthenticated) {
      return currentState.user;
    }
    if (currentState is AuthMustResetPassword) {
      return currentState.user;
    }
    return null;
  }

  Future<void> _onAuthCheckRequested(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());

    final isAuthenticated = await _authRepository.isAuthenticated();

    if (!isAuthenticated) {
      emit(AuthUnauthenticated());
      return;
    }

    // Try to get current user from API
    final result = await _authRepository.getCurrentUser();

    result.fold(
      (failure) {
        // If unauthorized, clear and go to login
        if (failure is UnauthorizedFailure) {
          emit(AuthUnauthenticated());
        } else {
          // Try cached user for offline support
          _tryUseCachedUser(emit, failure);
        }
      },
      (user) {
        if (user.mustResetPassword) {
          emit(AuthMustResetPassword(user));
        } else {
          emit(AuthAuthenticated(user));
        }
      },
    );
  }

  Future<void> _tryUseCachedUser(
    Emitter<AuthState> emit,
    Failure failure,
  ) async {
    final cachedUser = await _authRepository.getCachedUser();
    if (cachedUser != null) {
      if (cachedUser.mustResetPassword) {
        emit(AuthMustResetPassword(cachedUser));
      } else {
        emit(AuthAuthenticated(cachedUser));
      }
    } else {
      emit(AuthError(message: failure.message));
    }
  }

  Future<void> _onAuthLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());

    final result = await _authRepository.login(
      phone: event.phone,
      password: event.password,
    );

    result.fold(
      (failure) {
        if (failure is ValidationFailure) {
          emit(AuthError(
            message: failure.message,
            validationErrors: failure.errors,
          ));
        } else {
          emit(AuthError(message: failure.message));
        }
      },
      (authResponse) {
        final user = authResponse.user;
        if (user.mustResetPassword) {
          emit(AuthMustResetPassword(user));
        } else {
          emit(AuthAuthenticated(user));
        }
      },
    );
  }

  Future<void> _onAuthLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    await _authRepository.logout();
    emit(AuthUnauthenticated());
  }

  Future<void> _onAuthResetPasswordRequested(
    AuthResetPasswordRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());

    final result = await _authRepository.resetPassword(
      currentPassword: event.currentPassword,
      newPassword: event.newPassword,
      confirmPassword: event.confirmPassword,
    );

    result.fold(
      (failure) {
        final currentState = state;
        if (failure is ValidationFailure) {
          emit(AuthError(
            message: failure.message,
            validationErrors: failure.errors,
          ));
        } else {
          emit(AuthError(message: failure.message));
        }
        // Restore previous state after showing error briefly
        if (currentState is AuthMustResetPassword) {
          emit(currentState);
        }
      },
      (user) {
        emit(AuthAuthenticated(user));
      },
    );
  }

  void _onAuthUserUpdated(
    AuthUserUpdated event,
    Emitter<AuthState> emit,
  ) {
    if (event.user.mustResetPassword) {
      emit(AuthMustResetPassword(event.user));
    } else {
      emit(AuthAuthenticated(event.user));
    }
  }
}

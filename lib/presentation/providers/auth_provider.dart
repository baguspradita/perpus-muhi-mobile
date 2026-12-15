import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dependency_injection/injection_container.dart';
import '../../core/errors/failures.dart';
import '../../core/services/local_storage_service.dart';
import '../../domain/entities/auth_token_entity.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/usecases/auth_usecases.dart';

class AuthState {
  final bool isLoading;
  final bool isAuthenticated;
  final String errorMessage;
  final UserEntity? user;
  final AuthTokenEntity? authToken;

  const AuthState({
    this.isLoading = false,
    this.isAuthenticated = false,
    this.errorMessage = '',
    this.user,
    this.authToken,
  });

  AuthState copyWith({
    bool? isLoading,
    bool? isAuthenticated,
    String? errorMessage,
    UserEntity? user,
    AuthTokenEntity? authToken,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      errorMessage: errorMessage ?? this.errorMessage,
      user: user ?? this.user,
      authToken: authToken ?? this.authToken,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final LoginUseCase _loginUseCase;
  final RegisterUseCase _registerUseCase;
  final LogoutUseCase _logoutUseCase;
  final GetProfileUseCase _getProfileUseCase;
  final LocalStorageService? _localStorageService;
  bool _initialized = false;

  AuthNotifier({
    required this._loginUseCase,
    required this._registerUseCase,
    required this._logoutUseCase,
    required this._getProfileUseCase,
    LocalStorageService? localStorageService,
  })  : _localStorageService = localStorageService,
        super(const AuthState());

  LocalStorageService get _storage => _localStorageService ?? sl<LocalStorageService>();

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    state = state.copyWith(isLoading: true);

    final token = await _storage.read('access_token');
    if (token == null || token.isEmpty) {
      state = state.copyWith(isLoading: false, isAuthenticated: false);
      return;
    }

    // Retry up to 3 times if API fails (network may be slow after hot restart)
    for (int attempt = 0; attempt < 3; attempt++) {
      final result = await _getProfileUseCase();
      bool success = false;

      result.fold(
        (_) {},
        (user) {
          if (user.role == 'petugas') {
            state = state.copyWith(
              isLoading: false,
              isAuthenticated: false,
              errorMessage: 'Staff accounts cannot access the mobile application. Please use the admin web portal.',
            );
            _storage.delete('access_token');
            success = true; // stop retrying
          } else {
            state = state.copyWith(isLoading: false, isAuthenticated: true, user: user);
            success = true;
          }
        },
      );

      if (success) return;

      // Wait before retry (increasing delay)
      if (attempt < 2) {
        await Future.delayed(Duration(milliseconds: 1000 * (attempt + 1)));
      }
    }

    // All retries failed - keep token but mark as unauthenticated
    state = state.copyWith(isLoading: false, isAuthenticated: false);
  }

  void clearError() {
    state = state.copyWith(errorMessage: '');
  }

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: '');

    final result = await _loginUseCase(email: email, password: password);

    return result.fold(
      (failure) async {
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return false;
      },
      (authToken) => _completeAuthSuccess(
        authToken,
        staffDeniedMessage:
            'Access denied: staff accounts cannot use the mobile application. Please use the admin web portal.',
      ),
    );
  }

  Future<bool> register({
    required String nama,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String noTelp,
    required String alamat,
    required String role,
    String? nisn,
    String? jurusanId,
    String? kelas,
    String? nip,
    String? mapel,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: '');

    final result = await _registerUseCase(
      nama: nama,
      email: email,
      password: password,
      passwordConfirmation: passwordConfirmation,
      noTelp: noTelp,
      alamat: alamat,
      role: role,
      nisn: nisn,
      jurusanId: jurusanId,
      kelas: kelas,
      nip: nip,
      mapel: mapel,
    );

    return result.fold(
      (failure) async {
        state = state.copyWith(isLoading: false, errorMessage: failure.message);
        return false;
      },
      (authToken) => _completeAuthSuccess(
        authToken,
        staffDeniedMessage:
            'Access denied: staff accounts cannot access the mobile application. Please use the admin web portal.',
      ),
    );
  }

  Future<bool> _completeAuthSuccess(
    AuthTokenEntity authToken, {
    required String staffDeniedMessage,
  }) async {
    if (authToken.user?.role == 'petugas') {
      await _storage.delete('access_token');
      state = AuthState(
        isLoading: false,
        isAuthenticated: false,
        errorMessage: staffDeniedMessage,
      );
      return false;
    }

    if (authToken.user != null) {
      state = state.copyWith(
        isLoading: false,
        authToken: authToken,
        user: authToken.user,
        isAuthenticated: true,
        errorMessage: '',
      );
      await loadUserProfile();
    } else {
      state = state.copyWith(authToken: authToken, errorMessage: '');
      await loadUserProfile();
      if (!state.isAuthenticated) {
        return false;
      }
      state = state.copyWith(isLoading: false);
    }

    if (state.user?.role == 'petugas') {
      await _storage.delete('access_token');
      state = AuthState(
        isLoading: false,
        isAuthenticated: false,
        errorMessage: staffDeniedMessage,
      );
      return false;
    }

    return state.isAuthenticated;
  }

  Future<void> loadUserProfile() async {
    final result = await _getProfileUseCase();
    result.fold(
      (failure) {
        if (failure is UnauthorizedFailure) {
          state = AuthState(
            isLoading: false,
            isAuthenticated: false,
            errorMessage: failure.message,
          );
          return;
        }
        if (state.isAuthenticated) {
          state = state.copyWith(errorMessage: failure.message);
        } else {
          state = state.copyWith(
            isLoading: false,
            isAuthenticated: false,
            errorMessage: failure.message,
          );
        }
      },
      (user) {
        state = state.copyWith(
          isLoading: false,
          user: user,
          isAuthenticated: true,
        );
      },
    );
  }

  void updateUser(UserEntity user) {
    state = state.copyWith(user: user);
  }

  Future<void> logout() async {
    state = state.copyWith(isLoading: true, errorMessage: '');

    final result = await _logoutUseCase();

    result.fold(
      (failure) {
        // Even if API fails, local logout should clear auth state
        state = const AuthState();
      },
      (_) {
        state = const AuthState();
      },
    );
  }
}

final authNotifierProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(
    loginUseCase: sl<LoginUseCase>(),
    registerUseCase: sl<RegisterUseCase>(),
    logoutUseCase: sl<LogoutUseCase>(),
    getProfileUseCase: sl<GetProfileUseCase>(),
  )..initialize(),
);

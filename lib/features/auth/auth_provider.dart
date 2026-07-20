import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../core/network/api_client.dart';
import '../../models/driver.dart';
import '../../services/auth_service.dart';
import '../../services/driver_service.dart';
import '../../services/service_providers.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }
enum UserRole { driver, admin }

class AuthState {
  final AuthStatus status;
  final UserRole? role;
  final Driver? driver;
  final String? error;
  final bool loading;

  const AuthState({
    this.status = AuthStatus.unknown,
    this.role,
    this.driver,
    this.error,
    this.loading = false,
  });

  AuthState copyWith({
    AuthStatus? status,
    UserRole? role,
    Driver? driver,
    String? error,
    bool? loading,
  }) {
    return AuthState(
      status: status ?? this.status,
      role: role ?? this.role,
      driver: driver ?? this.driver,
      error: error,
      loading: loading ?? this.loading,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthService _authService;
  final DriverService _driverService;
  final FlutterSecureStorage _storage;

  AuthNotifier(this._authService, this._driverService, this._storage)
      : super(const AuthState()) {
    ApiClient.onUnauthorized = _forceLogout;
    _checkAuth();
  }

  void _forceLogout() {
    logout();
  }

  Future<void> _checkAuth() async {
    final token = await _storage.read(key: 'access_token');
    final role = await _storage.read(key: 'user_role');
    if (token == null) {
      state = state.copyWith(status: AuthStatus.unauthenticated);
      return;
    }

    try {
      if (role == 'admin') {
        state = state.copyWith(
          status: AuthStatus.authenticated,
          role: UserRole.admin,
        );
      } else {
        final driver = await _driverService.getProfile();
        state = state.copyWith(
          status: AuthStatus.authenticated,
          role: UserRole.driver,
          driver: driver,
        );
      }
    } catch (_) {
      await _storage.delete(key: 'access_token');
      await _storage.delete(key: 'user_role');
      state = state.copyWith(status: AuthStatus.unauthenticated);
    }
  }

  Future<void> login(String workerCode, String password) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final result = await _authService.login(
        workerCode: workerCode,
        password: password,
      );
      await _storage.write(key: 'access_token', value: result.token);
      await _storage.write(key: 'user_role', value: 'driver');
      state = state.copyWith(
        status: AuthStatus.authenticated,
        role: UserRole.driver,
        driver: result.driver,
        loading: false,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: e.toString(),
      );
    }
  }

  Future<void> adminLogin(String email, String password) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final result = await _authService.adminLogin(
        email: email,
        password: password,
      );
      await _storage.write(key: 'access_token', value: result.token);
      await _storage.write(key: 'user_role', value: 'admin');
      state = state.copyWith(
        status: AuthStatus.authenticated,
        role: UserRole.admin,
        loading: false,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(
        loading: false,
        error: e.toString(),
      );
    }
  }

  void updateDriver(Driver updated) {
    state = state.copyWith(driver: updated);
  }

  Future<void> logout() async {
    await _storage.delete(key: 'access_token');
    await _storage.delete(key: 'user_role');
    state = const AuthState(status: AuthStatus.unauthenticated);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final authService = ref.watch(authServiceProvider);
  final driverService = ref.watch(driverServiceProvider);
  final storage = ref.watch(secureStorageProvider);
  return AuthNotifier(authService, driverService, storage);
});
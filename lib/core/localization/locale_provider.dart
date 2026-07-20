import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../services/service_providers.dart';

final localeProvider = StateNotifierProvider<LocaleNotifier, Locale>((ref) {
  final storage = ref.watch(secureStorageProvider);
  return LocaleNotifier(storage);
});

class LocaleNotifier extends StateNotifier<Locale> {
  final FlutterSecureStorage _storage;

  LocaleNotifier(this._storage) : super(const Locale('en')) {
    _load();
  }

  Future<void> _load() async {
    final code = await _storage.read(key: 'app_locale');
    if (code == 'ar') {
      state = const Locale('ar');
    }
  }

  Future<void> setLocale(String code) async {
    await _storage.write(key: 'app_locale', value: code);
    state = Locale(code);
  }
}

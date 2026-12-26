import 'package:shared_preferences/shared_preferences.dart';

class SettingsStore {
  static const _backendKey = 'backend_url';
  static const _useAiKey = 'use_ai';
  static const _apiKeyKey = 'ai_api_key';
  static const _apiBaseUrlKey = 'ai_api_base_url';
  static const _apiModelKey = 'ai_api_model';

  Future<String> loadBackendUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_backendKey) ?? 'http://127.0.0.1:8787';
  }

  Future<bool> loadUseExternalAi() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_useAiKey) ?? false;
  }

  Future<String> loadApiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_apiKeyKey) ?? '';
  }

  Future<String> loadApiBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_apiBaseUrlKey) ?? 'https://api.openai.com/v1';
  }

  Future<String> loadApiModel() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_apiModelKey) ?? 'gpt-4o-mini';
  }

  Future<void> save({
    required String backendUrl,
    required bool useExternalAi,
    required String apiKey,
    required String apiBaseUrl,
    required String apiModel,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_backendKey, backendUrl.trim());
    await prefs.setBool(_useAiKey, useExternalAi);
    await prefs.setString(_apiKeyKey, apiKey.trim());
    await prefs.setString(
      _apiBaseUrlKey,
      apiBaseUrl.trim().isEmpty
          ? 'https://api.openai.com/v1'
          : apiBaseUrl.trim(),
    );
    await prefs.setString(
      _apiModelKey,
      apiModel.trim().isEmpty ? 'gpt-4o-mini' : apiModel.trim(),
    );
  }
}

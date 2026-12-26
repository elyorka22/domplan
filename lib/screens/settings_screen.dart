import 'package:flutter/material.dart';

import '../services/settings_store.dart';
import '../theme/dom_theme.dart';
import '../widgets/dom_widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _store = SettingsStore();
  final _apiKeyController = TextEditingController();
  final _apiBaseUrlController = TextEditingController();
  final _apiModelController = TextEditingController();
  final _backendUrlController = TextEditingController();
  bool _useExternalAi = false;
  bool _hideApiKey = true;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final backendUrl = await _store.loadBackendUrl();
    final useExternalAi = await _store.loadUseExternalAi();
    final apiKey = await _store.loadApiKey();
    final apiBaseUrl = await _store.loadApiBaseUrl();
    final apiModel = await _store.loadApiModel();
    setState(() {
      _backendUrlController.text = backendUrl;
      _useExternalAi = useExternalAi;
      _apiKeyController.text = apiKey;
      _apiBaseUrlController.text = apiBaseUrl;
      _apiModelController.text = apiModel;
      _loading = false;
    });
  }

  Future<void> _save() async {
    await _store.save(
      backendUrl: _backendUrlController.text,
      useExternalAi: _useExternalAi,
      apiKey: _apiKeyController.text,
      apiBaseUrl: _apiBaseUrlController.text,
      apiModel: _apiModelController.text,
    );
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Настройки сохранены')));
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _apiBaseUrlController.dispose();
    _apiModelController.dispose();
    _backendUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PaperScaffold(
      appBar: const DomScreenHeader(title: 'Настройки'),
      bottom: FilledButton(
        onPressed: _save,
        child: const Text('Сохранить настройки'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: DomColors.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: DomColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: DomChip(
                          label: 'Внутренний движок',
                          selected: !_useExternalAi,
                          onTap: () {
                            setState(() {
                              _useExternalAi = false;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: DomChip(
                          label: 'Внешний API ключ',
                          selected: _useExternalAi,
                          onTap: () {
                            setState(() {
                              _useExternalAi = true;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                if (_useExternalAi) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Ключ ИИ',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _apiKeyController,
                          obscureText: _hideApiKey,
                          decoration: const InputDecoration(hintText: 'sk-...'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () {
                          setState(() {
                            _hideApiKey = !_hideApiKey;
                          });
                        },
                        child: Text(_hideApiKey ? 'Показать' : 'Скрыть'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Адрес API',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _apiBaseUrlController,
                    decoration: const InputDecoration(
                      hintText: 'https://api.openai.com/v1',
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Модель',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _apiModelController,
                    decoration: const InputDecoration(hintText: 'gpt-4o-mini'),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Локальный сервер для браузера',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _backendUrlController,
                    decoration: const InputDecoration(
                      hintText: 'http://127.0.0.1:8787',
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Нужен только в веб-версии.',
                    style: TextStyle(color: DomColors.muted),
                  ),
                ],
                const SizedBox(height: 16),
                const Text(
                  'Внутренний движок работает без ключа. Если внешний ИИ недоступен, показываются локальные варианты.',
                  style: TextStyle(color: DomColors.muted, height: 1.35),
                ),
              ],
            ),
    );
  }
}

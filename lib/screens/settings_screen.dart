import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/api_key_store.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.store});

  final ApiKeyStore store;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _controller = TextEditingController();
  bool _obscure = true;
  bool _saving = false;
  bool _hasCompileTimeKey = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    _hasCompileTimeKey = ApiKeyStore.compileTimeKey.isNotEmpty;
    final key = await widget.store.load();
    if (!mounted) return;
    if (key != null && !_hasCompileTimeKey) {
      _controller.text = key;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final value = _controller.text.trim();
    if (value.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Wklej klucz API Gemini (AIza...).')),
      );
      return;
    }
    setState(() => _saving = true);
    await widget.store.save(value);
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Klucz zapisany na tym urządzeniu.')),
    );
    Navigator.of(context).pop(true);
  }

  Future<void> _clear() async {
    await widget.store.clear();
    _controller.clear();
    if (!mounted) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Klucz usunięty.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Klucz API')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            'Google Gemini',
            style: GoogleFonts.fraunces(
              fontSize: 28,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Aplikacja używa modelu gemini-2.0-flash do opisu zdjęć. '
            'Klucz zostaje tylko na tym urządzeniu (SharedPreferences).',
            style: TextStyle(color: AppColors.textMuted, height: 1.45),
          ),
          const SizedBox(height: 24),
          if (_hasCompileTimeKey) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: const Text(
                'Klucz jest ustawiony przez --dart-define=GEMINI_API_KEY. '
                'Pole poniżej jest zbędne przy tym sposobie uruchomienia.',
                style: TextStyle(color: AppColors.textMuted, height: 1.4),
              ),
            ),
            const SizedBox(height: 20),
          ],
          TextField(
            controller: _controller,
            obscureText: _obscure,
            enabled: !_hasCompileTimeKey,
            decoration: InputDecoration(
              labelText: 'Klucz Gemini',
              hintText: 'AIza...',
              suffixIcon: IconButton(
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.textMuted,
                ),
              ),
            ),
            autofillHints: const [AutofillHints.password],
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: (_saving || _hasCompileTimeKey) ? null : _save,
            child: Text(_saving ? 'Zapisywanie…' : 'Zapisz klucz'),
          ),
          const SizedBox(height: 10),
          if (!_hasCompileTimeKey)
            OutlinedButton(
              onPressed: _clear,
              child: const Text('Usuń zapisany klucz'),
            ),
        ],
      ),
    );
  }
}

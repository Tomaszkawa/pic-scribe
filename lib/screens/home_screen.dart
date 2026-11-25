import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../services/api_key_store.dart';
import '../services/vision_service.dart';
import '../theme/app_theme.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.apiKeyStore,
    required this.visionService,
  });

  final ApiKeyStore apiKeyStore;
  final VisionService visionService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _picker = ImagePicker();

  Uint8List? _imageBytes;
  String? _mimeType;
  String? _description;
  String? _error;
  bool _loading = false;
  bool _hasKey = false;

  @override
  void initState() {
    super.initState();
    _refreshKeyState();
  }

  Future<void> _refreshKeyState() async {
    final key = await widget.apiKeyStore.load();
    if (!mounted) return;
    setState(() => _hasKey = key != null && key.isNotEmpty);
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(store: widget.apiKeyStore),
      ),
    );
    await _refreshKeyState();
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      final mime = _guessMime(file.name, file.mimeType);

      setState(() {
        _imageBytes = bytes;
        _mimeType = mime;
        _description = null;
        _error = null;
      });
    } catch (e) {
      setState(() => _error = 'Nie udało się wczytać zdjęcia: $e');
    }
  }

  String _guessMime(String name, String? reported) {
    if (reported != null && reported.startsWith('image/')) return reported;
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    return 'image/jpeg';
  }

  Future<void> _describe() async {
    final bytes = _imageBytes;
    if (bytes == null) return;

    final key = await widget.apiKeyStore.load();
    if (key == null || key.isEmpty) {
      setState(() {
        _error =
            'Najpierw dodaj klucz API Gemini — ikona klucza w prawym górnym rogu.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
      _description = null;
    });

    try {
      final text = await widget.visionService.describeImage(
        imageBytes: bytes,
        apiKey: key,
        mimeType: _mimeType ?? 'image/jpeg',
      );
      if (!mounted) return;
      setState(() {
        _description = text;
        _loading = false;
      });
    } on VisionException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error =
            'Nie udało się połączyć z API. Na webie Gemini może blokować CORS — '
            'uruchom aplikację na Androidzie/iOS albo przez backend. ($e)';
        _loading = false;
      });
    }
  }

  void _showSourceSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: const Icon(Icons.photo_library_outlined),
                  title: const Text('Galeria'),
                  onTap: () {
                    Navigator.pop(context);
                    _pick(ImageSource.gallery);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo_camera_outlined),
                  title: const Text('Aparat'),
                  onTap: () {
                    Navigator.pop(context);
                    _pick(ImageSource.camera);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = _imageBytes != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Opisz zdjęcie'),
        actions: [
          IconButton(
            tooltip: 'Klucz API',
            onPressed: _openSettings,
            icon: Icon(
              _hasKey ? Icons.key : Icons.key_off_outlined,
              color: _hasKey ? AppColors.accent : AppColors.textMuted,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 840;
            final content = wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _buildImagePane(hasImage)),
                      const SizedBox(width: 24),
                      Expanded(child: _buildResultPane(hasImage)),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildImagePane(hasImage),
                      const SizedBox(height: 20),
                      _buildResultPane(hasImage),
                    ],
                  );

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight - 36),
                child: content,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildImagePane(bool hasImage) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Co widać na foto?',
          style: GoogleFonts.fraunces(
            fontSize: 32,
            height: 1.15,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Wczytaj zdjęcie — Gemini przygotuje opis po polsku.',
          style: TextStyle(color: AppColors.textMuted, height: 1.4),
        ),
        const SizedBox(height: 20),
        AspectRatio(
          aspectRatio: 4 / 3,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: hasImage
                ? Image.memory(
                    _imageBytes!,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                  )
                : _EmptyImagePlaceholder(onTap: _showSourceSheet),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              onPressed: _showSourceSheet,
              icon: const Icon(Icons.add_photo_alternate_outlined, size: 20),
              label: Text(hasImage ? 'Zmień zdjęcie' : 'Wybierz zdjęcie'),
            ),
            FilledButton.tonalIcon(
              onPressed: hasImage && !_loading ? _describe : null,
              icon: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome, size: 20),
              label: Text(_loading ? 'Opisuję…' : 'Opisz zdjęcie'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.surfaceElevated,
                foregroundColor: AppColors.text,
                disabledForegroundColor: AppColors.textMuted,
              ),
            ),
          ],
        ),
        if (!_hasKey) ...[
          const SizedBox(height: 14),
          _HintBanner(
            icon: Icons.key_outlined,
            text: 'Dodaj klucz Gemini w ustawieniach, żeby włączyć opis AI.',
            actionLabel: 'Ustaw klucz',
            onAction: _openSettings,
          ),
        ],
      ],
    );
  }

  Widget _buildResultPane(bool hasImage) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Opis',
          style: GoogleFonts.fraunces(
            fontSize: 22,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _error != null
              ? _StatusBox(
                  key: const ValueKey('error'),
                  color: AppColors.danger.withValues(alpha: 0.12),
                  borderColor: AppColors.danger.withValues(alpha: 0.35),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: AppColors.danger, height: 1.45),
                  ),
                )
              : _loading
                  ? const _StatusBox(
                      key: ValueKey('loading'),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.4),
                          ),
                          SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              'Model ogląda zdjęcie…',
                              style: TextStyle(color: AppColors.textMuted),
                            ),
                          ),
                        ],
                      ),
                    )
                  : _description != null
                      ? _StatusBox(
                          key: const ValueKey('desc'),
                          child: Text(
                            _description!,
                            style: const TextStyle(
                              fontSize: 16,
                              height: 1.55,
                            ),
                          ),
                        )
                      : _StatusBox(
                          key: const ValueKey('idle'),
                          child: Text(
                            hasImage
                                ? 'Naciśnij „Opisz zdjęcie”, żeby dostać opis.'
                                : 'Tu pojawi się opis po wczytaniu zdjęcia.',
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                        ),
        ),
      ],
    );
  }
}

class _EmptyImagePlaceholder extends StatelessWidget {
  const _EmptyImagePlaceholder({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.image_outlined,
                  size: 48,
                  color: AppColors.textMuted.withValues(alpha: 0.85),
                ),
                const SizedBox(height: 12),
                Text(
                  'Dotknij, aby wybrać zdjęcie',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.dmSans(
                    color: AppColors.textMuted,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBox extends StatelessWidget {
  const _StatusBox({
    super.key,
    required this.child,
    this.color = AppColors.surface,
    this.borderColor = AppColors.border,
  });

  final Widget child;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: child,
    );
  }
}

class _HintBanner extends StatelessWidget {
  const _HintBanner({
    required this.icon,
    required this.text,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final String text;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.accent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13.5, height: 1.35),
            ),
          ),
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}

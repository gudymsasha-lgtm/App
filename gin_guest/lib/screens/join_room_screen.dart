import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../data/repo.dart';
import '../util/errors.dart';

/// Вхід у кімнату: за кодом або скануванням QR.
/// Геолокацію надсилаємо завжди, якщо дозволили; сервер сам вирішує, чи вона потрібна
/// (для тестового бару HomeTest перевірка вимкнена).
class JoinRoomScreen extends StatefulWidget {
  const JoinRoomScreen({super.key, required this.repo, required this.onJoined});

  final Repo repo;
  final VoidCallback onJoined;

  @override
  State<JoinRoomScreen> createState() => _JoinRoomScreenState();
}

class _JoinRoomScreenState extends State<JoinRoomScreen> {
  final _code = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<Position?> _position() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied ||
          perm == LocationPermission.deniedForever) {
        return null;
      }
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _join(String raw) async {
    final code = raw.trim().toUpperCase();
    if (code.isEmpty) return;
    setState(() => _busy = true);
    try {
      final pos = await _position();
      await widget.repo
          .joinRoom(code, lat: pos?.latitude, lng: pos?.longitude);
      widget.onJoined();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(friendlyError(e))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _scan() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const _ScanScreen()),
    );
    if (code != null) {
      _code.text = code;
      await _join(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Вхід у кімнату'),
        actions: [
          IconButton(
            tooltip: 'Вийти з акаунта',
            onPressed: widget.repo.signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(Icons.tv, size: 56, color: theme.colorScheme.primary),
                const SizedBox(height: 16),
                Text(
                  'Скануйте QR-код на екрані в барі або введіть код кімнати',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _busy ? null : _scan,
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Сканувати QR'),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _code,
                  textCapitalization: TextCapitalization.characters,
                  textAlign: TextAlign.center,
                  maxLength: 12,
                  style: theme.textTheme.headlineSmall
                      ?.copyWith(letterSpacing: 4),
                  decoration: const InputDecoration(
                    labelText: 'Код кімнати',
                    border: OutlineInputBorder(),
                    counterText: '',
                  ),
                  onSubmitted: _busy ? null : _join,
                ),
                const SizedBox(height: 12),
                FilledButton.tonal(
                  onPressed: _busy ? null : () => _join(_code.text),
                  child: _busy
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Зайти'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScanScreen extends StatefulWidget {
  const _ScanScreen();

  @override
  State<_ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<_ScanScreen> {
  bool _done = false;

  /// QR може містити просто код або посилання з кодом в кінці.
  String _extractCode(String raw) {
    final text = raw.trim();
    final uri = Uri.tryParse(text);
    if (uri != null && uri.hasScheme) {
      final fromQuery = uri.queryParameters['code'] ?? uri.queryParameters['room'];
      if (fromQuery != null && fromQuery.isNotEmpty) return fromQuery;
      if (uri.pathSegments.isNotEmpty) return uri.pathSegments.last;
    }
    return text;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Скануйте QR')),
      body: MobileScanner(
        onDetect: (capture) {
          if (_done) return;
          final raw = capture.barcodes.first.rawValue;
          if (raw == null || raw.isEmpty) return;
          _done = true;
          Navigator.of(context).pop(_extractCode(raw));
        },
      ),
    );
  }
}

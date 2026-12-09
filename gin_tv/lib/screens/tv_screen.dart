import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../tv_controller.dart';
import 'player_pane.dart';

/// Єдиний екран приставки. Показує одне з чотирьох станів:
/// помилка, код прив'язки, очікування (QR + порожня черга), відтворення.
class TvScreen extends StatelessWidget {
  const TvScreen({super.key, required this.controller});

  final TvController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final c = controller;
        return Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              Positioned.fill(child: _body(context, c)),
              if (c.offline && c.fatal == null)
                const Positioned(top: 0, left: 0, right: 0, child: _OfflineBanner()),
              if (c.videoUnsupported && c.fatal == null)
                const Positioned(
                    top: 0, left: 0, right: 0, child: _NoVideoBanner()),
            ],
          ),
        );
      },
    );
  }

  Widget _body(BuildContext context, TvController c) {
    if (c.fatal != null) return _Message(icon: Icons.error_outline, text: c.fatal!);
    if (c.pairingCode == null) {
      return const _Message(icon: Icons.sync, text: 'Підключення…');
    }
    if (c.roomId == null) return _Pairing(code: c.pairingCode!);

    final now = c.now;
    if (now == null) return _Idle(controller: c);

    return _Playing(controller: c, now: now);
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.red.shade800,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.wifi_off, color: Colors.white),
          SizedBox(width: 12),
          Text('Немає зв\'язку. Замовлення тимчасово недоступні.',
              style: TextStyle(color: Colors.white, fontSize: 22)),
        ],
      ),
    );
  }
}

/// На пристрої не працює системний WebView, тому відео не відтворюється.
class _NoVideoBanner extends StatelessWidget {
  const _NoVideoBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.orange.shade900,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 48),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.videocam_off, color: Colors.white),
          SizedBox(width: 12),
          Flexible(
            child: Text(
              'На цьому пристрої не працює відтворення відео (немає системного WebView). '
              'Замовлення пропускаються, Джинбакси повертаються гостям.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 22),
            ),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 96, color: Colors.white54),
            const SizedBox(height: 24),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 32, color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

/// Приставка ще не прив'язана до кімнати: показуємо код для адміністратора.
class _Pairing extends StatelessWidget {
  const _Pairing({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Gin TV',
              style: TextStyle(fontSize: 56, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          const Text('Код приставки для адміністратора',
              style: TextStyle(fontSize: 28, color: Colors.white70)),
          const SizedBox(height: 24),
          Text(code,
              style: const TextStyle(
                  fontSize: 120, fontWeight: FontWeight.bold, letterSpacing: 16)),
          const SizedBox(height: 24),
          const Text('Очікуємо прив\'язки до кімнати…',
              style: TextStyle(fontSize: 24, color: Colors.white54)),
        ],
      ),
    );
  }
}

/// Нічого не грає: великий QR для входу в кімнату.
class _Idle extends StatelessWidget {
  const _Idle({required this.controller});

  final TvController controller;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _JoinCard(controller: c, size: 360),
          const SizedBox(width: 80),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.barName ?? 'Gin',
                    style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold)),
                if (c.roomName != null)
                  Text(c.roomName!,
                      style: const TextStyle(fontSize: 28, color: Colors.white70)),
                const SizedBox(height: 32),
                const Text('Замовляй пісню або караоке в застосунку Gin',
                    style: TextStyle(fontSize: 32)),
                const SizedBox(height: 16),
                const Text('Скануй QR або введи код кімнати',
                    style: TextStyle(fontSize: 24, color: Colors.white70)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Playing extends StatelessWidget {
  const _Playing({required this.controller, required this.now});

  final TvController controller;
  final NowPlaying now;

  @override
  Widget build(BuildContext context) {
    final c = controller;
    return Row(
      children: [
        Expanded(
          flex: 7,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Center(
                  child: PlayerPane(
                    key: ValueKey(now.itemId),
                    track: now,
                    onEnded: c.onEnded,
                    onFailed: c.onFailed,
                    onUnsupported: c.onUnsupported,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 8, 32, 24),
                child: Row(
                  children: [
                    Icon(now.type == 'karaoke' ? Icons.mic : Icons.music_note,
                        size: 36),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(now.displayTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 32, fontWeight: FontWeight.bold)),
                          Text(now.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 22, color: Colors.white70)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 420,
          color: const Color(0xFF111111),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Далі в черзі',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Expanded(
                child: c.upcoming.isEmpty
                    ? const Text('Черга порожня. Замов свою пісню!',
                        style: TextStyle(fontSize: 22, color: Colors.white70))
                    : ListView.builder(
                        itemCount: c.upcoming.length,
                        itemBuilder: (context, i) {
                          final u = c.upcoming[i];
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${i + 1}. ${u.title}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 22)),
                                Text(u.artist,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 16, color: Colors.white60)),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 12),
              Center(child: _JoinCard(controller: c, size: 160)),
            ],
          ),
        ),
      ],
    );
  }
}

/// QR із кодом кімнати на білому тлі (темний QR на світлому читається найкраще).
class _JoinCard extends StatelessWidget {
  const _JoinCard({required this.controller, required this.size});

  final TvController controller;
  final double size;

  @override
  Widget build(BuildContext context) {
    final code = controller.joinCode;
    if (code == null) return SizedBox(width: size, height: size);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.all(12),
          child: QrImageView(
            data: code,
            size: size,
            backgroundColor: Colors.white,
            eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square, color: Colors.black),
            dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square, color: Colors.black),
          ),
        ),
        const SizedBox(height: 8),
        Text(code,
            style: TextStyle(
                fontSize: size > 200 ? 48 : 28,
                fontWeight: FontWeight.bold,
                letterSpacing: 6)),
      ],
    );
  }
}

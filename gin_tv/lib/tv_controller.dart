import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';

class NowPlaying {
  const NowPlaying({
    required this.itemId,
    required this.youtubeId,
    required this.title,
    required this.artist,
    required this.type,
  });

  final int itemId;
  final String youtubeId;
  final String title;
  final String artist;

  /// 'music' або 'karaoke'
  final String type;

  String get displayTitle =>
      title.replaceAll(RegExp(r'\s*\(karaoke\)$'), '');

  factory NowPlaying.fromMap(Map<String, dynamic> m) => NowPlaying(
        itemId: (m['queue_item_id'] as num).toInt(),
        youtubeId: m['youtube_id'] as String,
        title: m['title'] as String,
        artist: m['artist'] as String,
        type: m['type'] as String,
      );
}

class UpcomingItem {
  const UpcomingItem(this.title, this.artist);

  final String title;
  final String artist;
}

/// Уся логіка приставки: реєстрація, прив'язка до кімнати, черга, відтворення.
///
/// Приставка входить анонімно й викликає функції бази:
///   tv_register  — отримати код прив'язки;
///   tv_heartbeat — сигнал "я онлайн" + дізнатись, до якої кімнати прив'язана;
///   tv_next_track — взяти наступний трек (або той, що вже грає);
///   tv_finish / tv_skip — трек зіграв / не зіграв (тоді Джинбакси повертаються).
class TvController extends ChangeNotifier {
  SupabaseClient get _c => Supabase.instance.client;

  String? pairingCode;
  String? roomId;
  String? roomName;
  String? barName;
  String? joinCode;

  NowPlaying? now;
  List<UpcomingItem> upcoming = [];

  /// Немає зв'язку з сервером.
  bool offline = false;

  /// На цьому пристрої не працює системний WebView, тож відео не зіграє.
  /// Замовлення тоді одразу пропускаємо з поверненням Джинбаксів.
  bool videoUnsupported = false;

  /// Текст критичної помилки (наприклад, вимкнено анонімний вхід).
  String? fatal;

  Timer? _timer;
  StreamSubscription<List<Map<String, dynamic>>>? _queueSub;
  bool _disposed = false;
  bool _fetching = false;
  Map<String, Map<String, dynamic>> _tracks = {};

  // ---------- запуск ----------

  Future<void> start() async {
    try {
      if (_c.auth.currentSession == null) {
        await _c.auth.signInAnonymously();
      }
      pairingCode = await _c.rpc('tv_register') as String;
      fatal = null;
      offline = false;
      _notify();
      _schedule(Duration.zero);
    } catch (e) {
      final text = e.toString();
      if (text.contains('anonymous') || text.contains('Anonymous')) {
        fatal = 'У Supabase вимкнено анонімний вхід (Authentication → Sign In / Providers → Anonymous).';
      } else {
        offline = true;
      }
      _notify();
      _timer?.cancel();
      _timer = Timer(const Duration(seconds: 10), start);
    }
  }

  void _schedule(Duration after) {
    _timer?.cancel();
    _timer = Timer(after, _tick);
  }

  Future<void> _tick() async {
    if (_disposed) return;
    try {
      final r = await _c.rpc('tv_heartbeat');
      offline = false;
      final room = r as String?;
      if (room != roomId) await _onRoomChanged(room);
      if (roomId != null && now == null) await _fetchNext();
    } catch (e) {
      if (e.toString().contains('device_not_registered')) {
        // рядок приставки видалили в адмінці — реєструємось знову
        await start();
        return;
      }
      offline = true;
    }
    _notify();
    _schedule(roomId == null
        ? AppConfig.heartbeatUnbound
        : AppConfig.heartbeatBound);
  }

  // ---------- кімната й черга ----------

  Future<void> _onRoomChanged(String? newRoom) async {
    await _queueSub?.cancel();
    _queueSub = null;
    roomId = newRoom;
    now = null;
    upcoming = [];
    roomName = barName = joinCode = null;
    if (newRoom == null) return;

    final room = await _c
        .from('rooms')
        .select('name, join_code, bars(name)')
        .eq('id', newRoom)
        .single();
    roomName = room['name'] as String?;
    joinCode = room['join_code'] as String?;
    final bar = room['bars'];
    barName = bar is Map ? bar['name'] as String? : null;

    final rows = await _c
        .from('tracks')
        .select('id, title, artist')
        .eq('is_active', true);
    _tracks = {for (final t in rows) t['id'] as String: t};

    _queueSub = _c
        .from('queue_items')
        .stream(primaryKey: ['id'])
        .eq('room_id', newRoom)
        .order('id')
        .listen(_onQueue, onError: (_) {
      offline = true;
      _notify();
    });
  }

  void _onQueue(List<Map<String, dynamic>> rows) {
    upcoming = [
      for (final r in rows.where((r) => r['status'] == 'waiting'))
        UpcomingItem(
          _trackField(r['track_id'] as String, 'title'),
          _trackField(r['track_id'] as String, 'artist'),
        ),
    ];
    _notify();
    // якщо щось нове з'явилось, а ми нічого не граємо, одразу беремо трек
    if (now == null && upcoming.isNotEmpty) _fetchNext();
  }

  String _trackField(String trackId, String field) {
    final t = _tracks[trackId];
    final v = t == null ? null : t[field] as String?;
    if (field == 'title' && v != null) {
      return v.replaceAll(RegExp(r'\s*\(karaoke\)$'), '');
    }
    return v ?? '';
  }

  // ---------- відтворення ----------

  Future<void> _fetchNext() async {
    if (_fetching || now != null || roomId == null) return;
    _fetching = true;
    try {
      final r = await _c.rpc('tv_next_track');
      offline = false;
      if (r != null) {
        now = NowPlaying.fromMap(Map<String, dynamic>.from(r as Map));
      }
    } catch (_) {
      offline = true;
    } finally {
      _fetching = false;
      _notify();
    }
  }

  /// WebView на пристрої не запускається: пропускаємо трек і всі наступні
  /// одразу, без 25-секундного очікування, а на екрані показуємо причину.
  Future<void> onUnsupported() async {
    videoUnsupported = true;
    await onFailed('webview_missing');
  }

  /// Трек доіграв до кінця.
  Future<void> onEnded() async {
    final item = now;
    if (item == null) return;
    now = null;
    videoUnsupported = false; // раз відео дограло, WebView працює
    _notify();
    try {
      await _c.rpc('tv_finish', params: {'p_item_id': item.itemId});
      offline = false;
    } catch (_) {
      offline = true;
    }
    await _fetchNext();
  }

  /// Відео не зіграло (заблоковане, недоступне, завислo): пропускаємо,
  /// сервер сам повертає Джинбакси гостю.
  Future<void> onFailed(String reason) async {
    final item = now;
    if (item == null) return;
    now = null;
    _notify();
    try {
      await _c.rpc('tv_skip',
          params: {'p_item_id': item.itemId, 'p_reason': reason});
      offline = false;
    } catch (_) {
      offline = true;
    }
    await _fetchNext();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _queueSub?.cancel();
    super.dispose();
  }
}

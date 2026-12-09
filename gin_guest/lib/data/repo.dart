import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';

class SessionData {
  const SessionData(this.profile, this.room);

  final Profile profile;
  final Room? room;
}

/// Усі запити до Supabase в одному місці.
/// Гроші й черга змінюються лише через функції (rpc) на сервері.
class Repo {
  SupabaseClient get _c => Supabase.instance.client;

  String get uid => _c.auth.currentUser!.id;
  String get email => _c.auth.currentUser?.email ?? '';

  Future<SessionData> loadSession() async {
    final row = await _c
        .from('profiles')
        .select('display_name, role, current_room_id')
        .eq('user_id', uid)
        .maybeSingle();
    final profile =
        row == null ? const Profile(role: 'guest') : Profile.fromMap(row);

    Room? room;
    final roomId = profile.currentRoomId;
    if (roomId != null) {
      final r = await _c
          .from('rooms')
          .select('id, name, join_code, bars(name)')
          .eq('id', roomId)
          .maybeSingle();
      if (r != null) room = Room.fromMap(r);
    }
    return SessionData(profile, room);
  }

  Future<void> joinRoom(String code, {double? lat, double? lng}) async {
    await _c.rpc('join_room', params: {
      'p_join_code': code,
      'p_lat': lat,
      'p_lng': lng,
    });
  }

  Future<void> leaveRoom() async {
    await _c.rpc('leave_room');
  }

  Future<List<Track>> tracks() async {
    final rows = await _c
        .from('tracks')
        .select('id, type, title, artist')
        .eq('is_active', true)
        .order('title');
    return rows.map<Track>((m) => Track.fromMap(m)).toList();
  }

  Future<int> songPrice() async {
    final row = await _c
        .from('app_settings')
        .select('value')
        .eq('key', 'song_price')
        .maybeSingle();
    return row == null ? 25 : (row['value'] as num).toInt();
  }

  Future<void> enqueue(String trackId) async {
    await _c.rpc('enqueue_track', params: {'p_track_id': trackId});
  }

  Stream<List<QueueItem>> queue(String roomId) {
    return _c
        .from('queue_items')
        .stream(primaryKey: ['id'])
        .eq('room_id', roomId)
        .order('id')
        .map((rows) => rows.map(QueueItem.fromMap).toList());
  }

  Stream<int> balance() {
    return _c
        .from('wallets')
        .stream(primaryKey: ['user_id'])
        .eq('user_id', uid)
        .map((rows) =>
            rows.isEmpty ? 0 : (rows.first['balance'] as num).toInt());
  }

  Future<List<WalletTx>> transactions() async {
    final rows = await _c
        .from('transactions')
        .select('id, amount, kind, created_at')
        .order('created_at', ascending: false)
        .limit(50);
    return rows.map<WalletTx>((m) => WalletTx.fromMap(m)).toList();
  }

  Future<void> signOut() => _c.auth.signOut();
}

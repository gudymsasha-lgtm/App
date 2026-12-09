class Profile {
  const Profile({required this.role, this.displayName, this.currentRoomId});

  final String role;
  final String? displayName;
  final String? currentRoomId;

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
        role: m['role'] as String? ?? 'guest',
        displayName: m['display_name'] as String?,
        currentRoomId: m['current_room_id'] as String?,
      );
}

class Room {
  const Room({
    required this.id,
    required this.name,
    required this.joinCode,
    required this.barName,
  });

  final String id;
  final String name;
  final String joinCode;
  final String barName;

  factory Room.fromMap(Map<String, dynamic> m) {
    final bar = m['bars'];
    return Room(
      id: m['id'] as String,
      name: m['name'] as String,
      joinCode: m['join_code'] as String,
      barName: bar is Map ? (bar['name'] as String? ?? '') : '',
    );
  }
}

class Track {
  const Track({
    required this.id,
    required this.type,
    required this.title,
    required this.artist,
  });

  final String id;

  /// 'music' або 'karaoke'
  final String type;
  final String title;
  final String artist;

  /// Назва без технічного суфікса "(karaoke)".
  String get displayTitle =>
      title.replaceAll(RegExp(r'\s*\(karaoke\)$'), '');

  factory Track.fromMap(Map<String, dynamic> m) => Track(
        id: m['id'] as String,
        type: m['type'] as String,
        title: m['title'] as String,
        artist: m['artist'] as String,
      );
}

class QueueItem {
  const QueueItem({
    required this.id,
    required this.trackId,
    required this.userId,
    required this.status,
  });

  final int id;
  final String trackId;
  final String userId;

  /// waiting | playing | played | skipped
  final String status;

  factory QueueItem.fromMap(Map<String, dynamic> m) => QueueItem(
        id: (m['id'] as num).toInt(),
        trackId: m['track_id'] as String,
        userId: m['user_id'] as String,
        status: m['status'] as String,
      );
}

class WalletTx {
  const WalletTx({
    required this.id,
    required this.amount,
    required this.kind,
    required this.createdAt,
  });

  final int id;
  final int amount;

  /// topup | spend | refund | adjust
  final String kind;
  final DateTime createdAt;

  factory WalletTx.fromMap(Map<String, dynamic> m) => WalletTx(
        id: (m['id'] as num).toInt(),
        amount: (m['amount'] as num).toInt(),
        kind: m['kind'] as String,
        createdAt: DateTime.parse(m['created_at'] as String).toLocal(),
      );
}

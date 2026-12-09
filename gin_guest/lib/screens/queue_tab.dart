import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../util/errors.dart';

/// Черга кімнати в реальному часі. Свої пісні підсвічуються.
class QueueTab extends StatelessWidget {
  const QueueTab({
    super.key,
    required this.repo,
    required this.room,
    required this.tracks,
  });

  final Repo repo;
  final Room room;
  final Future<List<Track>> tracks;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Track>>(
      future: tracks,
      builder: (context, trackSnap) {
        final byId = {for (final t in trackSnap.data ?? <Track>[]) t.id: t};
        return StreamBuilder<List<QueueItem>>(
          stream: repo.queue(room.id),
          builder: (context, snap) {
            if (snap.hasError) {
              return Center(child: Text(friendlyError(snap.error!)));
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final active = snap.data!
                .where((q) => q.status == 'playing' || q.status == 'waiting')
                .toList();
            if (active.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Черга порожня. Замовте пісню в каталозі!',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            final theme = Theme.of(context);
            return ListView.separated(
              itemCount: active.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final item = active[i];
                final track = byId[item.trackId];
                final mine = item.userId == repo.uid;
                final playing = item.status == 'playing';
                return ListTile(
                  tileColor: mine
                      ? theme.colorScheme.primaryContainer.withValues(alpha: 0.25)
                      : null,
                  leading: CircleAvatar(
                    child: playing
                        ? const Icon(Icons.play_arrow)
                        : Text('${i + 1}'),
                  ),
                  title: Text(track?.displayTitle ?? 'Трек'),
                  subtitle: Text([
                    if (track != null) track.artist,
                    if (mine) 'ваша пісня',
                  ].join(' · ')),
                  trailing: playing
                      ? Text('грає',
                          style: TextStyle(color: theme.colorScheme.primary))
                      : null,
                );
              },
            );
          },
        );
      },
    );
  }
}

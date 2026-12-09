import 'dart:async';

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../util/errors.dart';

/// Каталог із вкладками «Музика» та «Караоке», пошуком і замовленням.
class CatalogTab extends StatefulWidget {
  const CatalogTab({
    super.key,
    required this.repo,
    required this.tracks,
    required this.price,
    required this.balance,
  });

  final Repo repo;
  final Future<List<Track>> tracks;
  final Future<int> price;
  final Stream<int> balance;

  @override
  State<CatalogTab> createState() => _CatalogTabState();
}

class _CatalogTabState extends State<CatalogTab> {
  String _type = 'music';
  String _query = '';
  bool _busy = false;
  int _balance = 0;
  StreamSubscription<int>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = widget.balance.listen((b) {
      if (mounted) setState(() => _balance = b);
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _order(Track track, int price) async {
    if (_busy) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(track.displayTitle),
        content: Text(
            '${track.artist}\n\nЗамовити за $price Джинбаксів?\nНа балансі: $_balance'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Скасувати')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Замовити')),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await widget.repo.enqueue(track.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('«${track.displayTitle}» додано в чергу')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(friendlyError(e))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Object>>(
      future: Future.wait<Object>([widget.tracks, widget.price]),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(child: Text(friendlyError(snap.error!)));
        }
        final all = snap.data![0] as List<Track>;
        final price = snap.data![1] as int;
        final q = _query.trim().toLowerCase();
        final items = all
            .where((t) => t.type == _type)
            .where((t) =>
                q.isEmpty ||
                t.title.toLowerCase().contains(q) ||
                t.artist.toLowerCase().contains(q))
            .toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                      value: 'music',
                      icon: Icon(Icons.music_note),
                      label: Text('Музика')),
                  ButtonSegment(
                      value: 'karaoke',
                      icon: Icon(Icons.mic),
                      label: Text('Караоке')),
                ],
                selected: {_type},
                onSelectionChanged: (s) => setState(() => _type = s.first),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Назва або виконавець',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            const SizedBox(height: 4),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          q.isEmpty
                              ? (_type == 'karaoke'
                                  ? 'Караоке-треків поки немає'
                                  : 'Треків поки немає')
                              : 'Нічого не знайдено',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.separated(
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final t = items[i];
                        return ListTile(
                          title: Text(t.displayTitle),
                          subtitle: Text(t.artist),
                          trailing: FilledButton.tonal(
                            onPressed: _busy ? null : () => _order(t, price),
                            child: Text('$price'),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

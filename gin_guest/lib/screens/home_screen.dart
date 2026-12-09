import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../util/errors.dart';
import 'balance_tab.dart';
import 'catalog_tab.dart';
import 'queue_tab.dart';

/// Головний екран гостя: каталог, черга кімнати, баланс.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.repo,
    required this.room,
    required this.profile,
    required this.onLeft,
  });

  final Repo repo;
  final Room room;
  final Profile profile;
  final VoidCallback onLeft;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;
  late final Future<List<Track>> _tracks = widget.repo.tracks();
  late final Future<int> _price = widget.repo.songPrice();
  late final Stream<int> _balance = widget.repo.balance().asBroadcastStream();

  Future<void> _leave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Вийти з кімнати?'),
        content: const Text(
            'Ваші пісні, що вже стоять у черзі, залишаться і зіграють.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Скасувати')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Вийти')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await widget.repo.leaveRoom();
      widget.onLeft();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(friendlyError(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <Widget>[
      CatalogTab(repo: widget.repo, tracks: _tracks, price: _price, balance: _balance),
      QueueTab(repo: widget.repo, room: widget.room, tracks: _tracks),
      BalanceTab(repo: widget.repo, balance: _balance),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.room.barName.isEmpty
                ? widget.room.name
                : widget.room.barName),
            Text(widget.room.name,
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        actions: [
          StreamBuilder<int>(
            stream: _balance,
            builder: (context, snap) => Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Chip(
                avatar: const Icon(Icons.toll, size: 18),
                label: Text('${snap.data ?? 0}'),
              ),
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'leave') _leave();
              if (v == 'signout') widget.repo.signOut();
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'leave', child: Text('Вийти з кімнати')),
              PopupMenuItem(value: 'signout', child: Text('Вийти з акаунта')),
            ],
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.library_music), label: 'Каталог'),
          NavigationDestination(icon: Icon(Icons.queue_music), label: 'Черга'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet), label: 'Баланс'),
        ],
      ),
    );
  }
}

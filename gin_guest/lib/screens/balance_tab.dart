import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../util/errors.dart';

/// Баланс Джинбаксів і історія операцій.
class BalanceTab extends StatefulWidget {
  const BalanceTab({super.key, required this.repo, required this.balance});

  final Repo repo;
  final Stream<int> balance;

  @override
  State<BalanceTab> createState() => _BalanceTabState();
}

class _BalanceTabState extends State<BalanceTab> {
  late Future<List<WalletTx>> _txs = widget.repo.transactions();
  int _lastBalance = -1;

  String _label(String kind) {
    switch (kind) {
      case 'topup':
        return 'Поповнення';
      case 'spend':
        return 'Замовлення пісні';
      case 'refund':
        return 'Повернення';
      default:
        return 'Корекція';
    }
  }

  IconData _icon(String kind) {
    switch (kind) {
      case 'topup':
        return Icons.add_circle_outline;
      case 'spend':
        return Icons.music_note;
      case 'refund':
        return Icons.undo;
      default:
        return Icons.tune;
    }
  }

  String _date(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}.${two(d.month)} ${two(d.hour)}:${two(d.minute)}';
  }

  Future<void> _refresh() async {
    setState(() {
      _txs = widget.repo.transactions();
    });
    await _txs;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text('Ваш баланс', style: theme.textTheme.bodyMedium),
                const SizedBox(height: 4),
                StreamBuilder<int>(
                  stream: widget.balance,
                  builder: (context, snap) {
                    final b = snap.data ?? 0;
                    // коли баланс змінився, оновлюємо історію
                    if (_lastBalance != -1 && b != _lastBalance) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) {
                          setState(() {
                            _txs = widget.repo.transactions();
                          });
                        }
                      });
                    }
                    _lastBalance = b;
                    return Text('$b',
                        style: theme.textTheme.displayMedium
                            ?.copyWith(fontWeight: FontWeight.bold));
                  },
                ),
                const Text('Джинбаксів (1 = 1 грн)'),
                const SizedBox(height: 8),
                Text(
                  'Поповнення поки робить адміністратор.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          FutureBuilder<List<WalletTx>>(
            future: _txs,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snap.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(child: Text(friendlyError(snap.error!))),
                );
              }
              final list = snap.data!;
              if (list.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('Операцій поки немає')),
                );
              }
              return Column(
                children: [
                  for (final t in list)
                    ListTile(
                      leading: Icon(_icon(t.kind)),
                      title: Text(_label(t.kind)),
                      subtitle: Text(_date(t.createdAt)),
                      trailing: Text(
                        t.amount > 0 ? '+${t.amount}' : '${t.amount}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: t.amount > 0
                              ? theme.colorScheme.primary
                              : theme.colorScheme.error,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

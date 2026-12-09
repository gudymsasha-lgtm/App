import 'package:flutter/material.dart';

import '../data/repo.dart';
import '../util/errors.dart';
import 'home_screen.dart';
import 'join_room_screen.dart';

/// Завантажує профіль гостя й вирішує, що показати:
/// екран входу в кімнату чи головний екран.
class SessionGate extends StatefulWidget {
  const SessionGate({super.key});

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  final _repo = Repo();
  late Future<SessionData> _future = _repo.loadSession();

  void _reload() {
    setState(() {
      _future = _repo.loadSession();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<SessionData>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        if (snap.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(friendlyError(snap.error!),
                        textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(
                        onPressed: _reload, child: const Text('Спробувати ще')),
                    TextButton(
                        onPressed: _repo.signOut, child: const Text('Вийти')),
                  ],
                ),
              ),
            ),
          );
        }
        final data = snap.data!;
        if (data.room == null) {
          return JoinRoomScreen(repo: _repo, onJoined: _reload);
        }
        return HomeScreen(
          repo: _repo,
          room: data.room!,
          profile: data.profile,
          onLeft: _reload,
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'routines_space.dart';
import 'workouts_space.dart';
import 'workspace_controller.dart';

/// "Habits" = daily routines. Workouts live in Gym; the old workout journal
/// stays readable here only when it has entries.
class HabitsSpace extends StatelessWidget {
  const HabitsSpace({super.key, required this.store});
  final WorkspaceController store;
  @override
  Widget build(BuildContext context) {
    final old = store.data['workouts']?.length ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RoutinesSpace(store: store),
        if (old > 0) ...[
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('habits_workouts'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: const Text('Old workout journal')),
                    body: ListenableBuilder(
                      listenable: store,
                      builder: (context, _) => SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                        child: WorkoutsSpace(store: store),
                      ),
                    ),
                  ),
                ),
              ),
              icon: const Icon(Icons.history_edu_outlined),
              label: Text('Old workout journal ($old)'),
            ),
          ),
        ],
      ],
    );
  }
}

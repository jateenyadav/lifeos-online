import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import '../widgets/ui.dart';
import 'home_widgets.dart';

/// More → Home-screen widgets: one "Add" per widget.
class HomeWidgetsCard extends StatelessWidget {
  const HomeWidgetsCard({super.key});

  static const _icons = {
    HomeWidgetKind.today: (Icons.wb_sunny_rounded, LifeColors.today),
    HomeWidgetKind.money: (
      Icons.account_balance_wallet_rounded,
      LifeColors.money,
    ),
    HomeWidgetKind.usuals: (Icons.favorite_rounded, LifeColors.routines),
    HomeWidgetKind.gym: (Icons.fitness_center_rounded, LifeColors.gym),
    HomeWidgetKind.quick: (Icons.add_circle_rounded, LifeColors.notes),
  };

  Future<void> _add(BuildContext context, HomeWidgetKind kind) async {
    final asked = await homeWidgetsChannel.pin(kind.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          asked
              ? 'Confirm on the next screen to add "${kind.title}".'
              : 'Touch and hold your home screen, tap Widgets, then find LifeOS.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LCard(
    key: const Key('more_widgets'),
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Column(
      children: [
        for (final kind in HomeWidgetKind.values)
          ListTile(
            key: Key('widget_add_${kind.id}'),
            leading: IconTile(
              _icons[kind]!.$1,
              color: _icons[kind]!.$2,
              size: 36,
            ),
            title: Text(kind.title),
            subtitle: Text(kind.detail),
            trailing: TextButton(
              onPressed: () => _add(context, kind),
              child: const Text('Add'),
            ),
            onTap: () => _add(context, kind),
          ),
      ],
    ),
  );
}

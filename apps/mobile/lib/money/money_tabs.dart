import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/tokens.dart';
import 'money_space.dart';

/// Money's five sections as one row of tabs at the top of the Money space.
///
/// LifeOS's own bottom bar never changes: Money is just one of its spaces,
/// and its sections live here instead of replacing the bottom bar.
class MoneyTabs extends StatelessWidget {
  const MoneyTabs({super.key, required this.nav});
  final MoneyNav nav;

  /// Height of the row with its margins (below the status bar).
  static const height = 56.0;

  @override
  Widget build(BuildContext context) {
    final c = context.lc;
    final reduce = context.reduceMotion;
    return Container(
      key: const Key('money_nav'),
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 2),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.surface2,
        borderRadius: BorderRadius.circular(
          c.classic ? 22 : (c.arcade ? 0 : 6),
        ),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          for (final (i, s) in MoneyNav.sections.indexed)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == nav.index,
                label: s.$3,
                excludeSemantics: true,
                child: GestureDetector(
                  key: Key('money_nav_${s.$3.toLowerCase()}'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    nav.go(i);
                  },
                  child: AnimatedContainer(
                    duration: reduce
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    height: 40,
                    decoration: BoxDecoration(
                      color: i == nav.index ? c.text : Colors.transparent,
                      borderRadius: BorderRadius.circular(
                        c.classic ? 18 : (c.arcade ? 0 : 4),
                      ),
                    ),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        s.$3,
                        maxLines: 1,
                        style: TextStyle(
                          fontFamily: 'Jakarta',
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: i == nav.index ? c.bg : c.muted,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

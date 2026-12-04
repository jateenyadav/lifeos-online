import 'package:flutter/material.dart';
import '../theme/look_shapes.dart';
import '../theme/tokens.dart';
import 'motion.dart';

class NavItem {
  const NavItem(this.icon, this.selectedIcon, this.label, this.color);
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final Color color;
}

/// Floating frosted pill nav. The selected item grows into a neon pill with
/// its label; the others stay icon-only (each still has a label for screen
/// readers and a 48 px tap target).
class GlassNavBar extends StatelessWidget {
  const GlassNavBar({
    super.key,
    required this.items,
    required this.selected,
    required this.onTap,
    this.leading,
    this.keyPrefix = 'nav',
  });
  final List<NavItem> items;
  final int selected;
  final ValueChanged<int>? onTap;

  /// Optional fixed button before the items (e.g. "back to LifeOS").
  final Widget? leading;
  final String keyPrefix;

  static const height = 64.0;

  @override
  Widget build(BuildContext context) {
    final reduce = context.reduceMotion;
    final c = context.lc;
    if (!c.classic) {
      // Beast Mode / Level Up: a flat bar, every item with its label.
      return Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        decoration: BoxDecoration(
          color: c.arcade
              ? (c.dark ? const Color(0xFF000000) : c.surface)
              : (c.dark ? c.bg : c.surface),
          border: c.beast
              ? Border(
                  top: c.dark
                      ? const BorderSide(color: Color(0xFF222222))
                      : const BorderSide(color: Color(0xFF0B0B0B), width: 2),
                )
              : null,
          boxShadow: c.arcade
              ? LifeColors.pixelFrame(
                  3,
                  c.dark ? c.muted : const Color(0xFF000000),
                )
              : null,
        ),
        child: Row(
          children: [
            if (leading != null) SizedBox(width: 52, child: leading),
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: _LookNavButton(
                  key: Key('${keyPrefix}_${items[i].label.toLowerCase()}'),
                  item: items[i],
                  selected: i == selected,
                  onTap: onTap == null ? null : () => onTap!(i),
                ),
              ),
          ],
        ),
      );
    }
    return FrostedPanel(
      radius: 32,
      padding: const EdgeInsets.all(6),
      child: SizedBox(
        height: height - 12,
        child: LayoutBuilder(
          builder: (context, box) {
            final lead = leading == null ? 0.0 : 52.0;
            final w = box.maxWidth - lead - 1;
            final selW = (w * (items.length > 5 ? .36 : .34))
                .clamp(96.0, 150.0)
                .clamp(0.0, w * .45);
            final otherW = (w - selW) / (items.length - 1);
            return Row(
              children: [
                if (leading != null) SizedBox(width: lead, child: leading),
                for (var i = 0; i < items.length; i++)
                  AnimatedContainer(
                    duration: reduce
                        ? Duration.zero
                        : const Duration(milliseconds: 420),
                    curve: Curves.easeOutCubic,
                    width: i == selected ? selW : otherW,
                    child: _NavButton(
                      key: Key('${keyPrefix}_${items[i].label.toLowerCase()}'),
                      item: items[i],
                      selected: i == selected,
                      onTap: onTap == null ? null : () => onTap!(i),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    super.key,
    required this.item,
    required this.selected,
    this.onTap,
  });
  final NavItem item;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.lc;
    final reduce = context.reduceMotion;
    final pill = c.dark
        ? item.color
        : Color.lerp(item.color, Colors.black, .25)!;
    final ink = pill.computeLuminance() > .45
        ? const Color(0xFF0B0D12)
        : Colors.white;
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: Pressable(
        scale: .9,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: reduce
                ? Duration.zero
                : const Duration(milliseconds: 360),
            curve: Curves.easeOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: selected ? pill : Colors.transparent,
              borderRadius: BorderRadius.circular(26),
              boxShadow: selected && c.dark
                  ? [
                      BoxShadow(
                        color: pill.withValues(alpha: .45),
                        blurRadius: 18,
                      ),
                    ]
                  : null,
            ),
            // Scales down instead of overflowing on tiny screens / huge text.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedScale(
                    scale: selected ? 1.12 : 1,
                    duration: reduce
                        ? Duration.zero
                        : const Duration(milliseconds: 500),
                    curve: Curves.elasticOut,
                    child: Icon(
                      selected ? item.selectedIcon : item.icon,
                      size: 24,
                      color: selected ? ink : c.muted,
                    ),
                  ),
                  AnimatedSize(
                    duration: reduce
                        ? Duration.zero
                        : const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    child: selected
                        ? Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.fade,
                              softWrap: false,
                              style: TextStyle(
                                fontFamily: 'Jakarta',
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                                color: ink,
                              ),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LookNavButton extends StatelessWidget {
  const _LookNavButton({
    super.key,
    required this.item,
    required this.selected,
    this.onTap,
  });
  final NavItem item;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.lc;
    final on = c.arcade ? LifeColors.pixelYellow : LifeColors.lime;
    final ink = selected
        ? (c.dark ? on : (c.arcade ? c.text : c.ink(on)))
        : c.muted;
    final reduce = context.reduceMotion;
    Widget icon = Icon(
      selected ? item.selectedIcon : item.icon,
      size: 22,
      color: selected ? const Color(0xFF000000) : c.muted,
    );
    icon = AnimatedContainer(
      duration: reduce || c.arcade
          ? Duration.zero
          : const Duration(milliseconds: 180),
      width: 38,
      height: 28,
      decoration: ShapeDecoration(
        color: selected ? on : Colors.transparent,
        shape: c.beast
            ? SkewBorder(
                degrees: 8,
                side: selected ? c.fillEdge : BorderSide.none,
              )
            : RoundedRectangleBorder(
                // Level Up light: the yellow block gets a black pixel edge.
                side: selected && !c.dark
                    ? const BorderSide(width: 2)
                    : BorderSide.none,
              ),
      ),
      child: Center(child: icon),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: Pressable(
        scale: c.arcade ? 1 : .92,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                icon,
                const SizedBox(height: 4),
                Text(
                  c.arcade ? item.label.toUpperCase() : item.label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontFamily: c.arcade ? 'PressStart2P' : 'Archivo',
                    fontWeight: FontWeight.w700,
                    fontSize: c.arcade ? 9 : 11,
                    color: ink,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

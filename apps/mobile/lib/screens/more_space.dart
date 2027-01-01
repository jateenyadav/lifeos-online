import 'package:flutter/material.dart';
import '../auth/auth_api.dart';
import '../home_widgets/widgets_card.dart';
import '../theme/theme_controller.dart';
import '../theme/tokens.dart';
import '../theme/look_shapes.dart';
import '../widgets/avatar.dart';
import '../widgets/ui.dart';

/// More: profile, LifeOS AI (when set up), tracking, appearance, account.
class MoreSpace extends StatelessWidget {
  const MoreSpace({
    super.key,
    required this.account,
    required this.theme,
    required this.aiAvailable,
    required this.onOpenAi,
    required this.onOpenMoney,
    required this.onSignOut,
    required this.onDeleteAccount,
    this.busy = false,
    this.moneySync,
  });
  final Account account;
  final ThemeController theme;
  final bool aiAvailable;
  final VoidCallback onOpenAi;

  /// Opens a Money (SpendSense) screen, e.g. '/settings/drive'.
  final ValueChanged<String> onOpenMoney;
  final VoidCallback onSignOut;
  final VoidCallback onDeleteAccount;
  final bool busy;

  /// The Money sync card (null when sync is not available).
  final Widget? moneySync;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.lc;
    return AnimatedBuilder(
      animation: theme,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const LargeTitle('More'),
          LCard(
            hero: true,
            child: Row(
              children: [
                GeneratedAvatar(
                  name: account.name,
                  pair: theme.avatarPair,
                  size: 56,
                  statusDot: true,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(account.name, style: t.titleMedium),
                      Text(
                        account.email,
                        style: t.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          LCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                if (aiAvailable)
                  ListTile(
                    key: const Key('more_ai'),
                    leading: IconTile(
                      Icons.auto_awesome,
                      color: LifeColors.ai,
                      size: 36,
                    ),
                    title: const Text('LifeOS AI'),
                    subtitle: const Text('Free answers about your saved data'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: onOpenAi,
                  ),
                ListTile(
                  key: const Key('more_capture'),
                  leading: IconTile(
                    Icons.sms_outlined,
                    color: LifeColors.money,
                    size: 36,
                  ),
                  title: const Text('Automatic tracking'),
                  subtitle: const Text('Bank SMS, payment alerts, screenshots'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => onOpenMoney('/settings/permissions'),
                ),
                ListTile(
                  key: const Key('more_drive'),
                  leading: IconTile(
                    Icons.cloud_sync_outlined,
                    color: LifeColors.notes,
                    size: 36,
                  ),
                  title: const Text('Google Drive backup & sync'),
                  subtitle: const Text(
                    'Same backup as SpendSense · change Google account',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => onOpenMoney('/settings/drive'),
                ),
              ],
            ),
          ),
          if (moneySync != null) ...[
            const SectionHeader('Money sync'),
            moneySync!,
          ],
          const SectionHeader('Home-screen widgets'),
          const HomeWidgetsCard(),
          const SectionHeader('Appearance'),
          LCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(c.caps('Theme'), style: t.titleSmall),
                const SizedBox(height: 8),
                // Rebuilt fresh on a look change: the looks' button fonts
                // do not blend.
                KeyedSubtree(
                  key: ValueKey(theme.look),
                  child: SegmentedButton<ThemeMode>(
                    key: const Key('theme_toggle'),
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(Icons.brightness_auto_outlined),
                        label: Text('System'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_outlined),
                        label: Text('Light'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_outlined),
                        label: Text('Dark'),
                      ),
                    ],
                    selected: {theme.mode},
                    onSelectionChanged: (value) => theme.setMode(value.first),
                  ),
                ),
                const SizedBox(height: 16),
                // Below the light/dark choice, so Classic keeps its layout.
                Text(c.caps('Look'), style: t.titleSmall),
                const SizedBox(height: 8),
                LookPicker(selected: theme.look, onSelected: theme.setLook),
                const SizedBox(height: 12),
                SwitchListTile(
                  key: const Key('lumi_toggle'),
                  contentPadding: EdgeInsets.zero,
                  value: theme.lumiEnabled,
                  onChanged: theme.setLumi,
                  title: const Text('Show Lumi on Today'),
                  subtitle: const Text(
                    'The little mint helper with a daily tip',
                  ),
                ),
                const SizedBox(height: 4),
                Text('Avatar colours', style: t.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (var i = 0; i < avatarPairs.length; i++)
                      Semantics(
                        selected:
                            (theme.avatarPair ?? avatarPairFor(account.name)) ==
                            i,
                        button: true,
                        label: 'Colour pair ${i + 1}',
                        child: InkWell(
                          key: Key('avatar_pair_$i'),
                          borderRadius: BorderRadius.circular(
                            c.classic ? 16 : c.smallRadius,
                          ),
                          onTap: () => theme.setAvatarPair(i),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(
                                c.classic ? 16 : c.smallRadius,
                              ),
                              border: Border.all(
                                color:
                                    (theme.avatarPair ??
                                            avatarPairFor(account.name)) ==
                                        i
                                    ? c.ink(c.primary)
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: GeneratedAvatar(
                              name: account.name,
                              pair: i,
                              size: 40,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SectionHeader('Account'),
          LCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                ListTile(
                  key: const Key('more_sign_out'),
                  leading: const Icon(Icons.logout),
                  title: Text(busy ? 'Please wait…' : 'Sign out'),
                  onTap: busy ? null : onSignOut,
                ),
                ListTile(
                  key: const Key('more_delete'),
                  leading: Icon(Icons.delete_forever_outlined, color: c.danger),
                  title: Text(
                    'Delete account',
                    style: TextStyle(color: c.danger),
                  ),
                  onTap: busy ? null : onDeleteAccount,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'LifeOS 0.6.1 · Money by SpendSense 1.11.0 · Plus Jakarta Sans, Manrope, Anton, Archivo, Press Start 2P and VT323 fonts (SIL Open Font License)',
            textAlign: TextAlign.center,
            style: t.bodySmall,
          ),
        ],
      ),
    );
  }
}

/// Three look cards, each with a small preview of that look.
class LookPicker extends StatelessWidget {
  const LookPicker({
    super.key,
    required this.selected,
    required this.onSelected,
  });
  final Look selected;
  final ValueChanged<Look> onSelected;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scale = MediaQuery.textScalerOf(context).scale(1);
      final columns = box.maxWidth / 3 < 92 * scale ? 1 : 3;
      final width = (box.maxWidth - (columns - 1) * 10) / columns;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final look in Look.values)
            SizedBox(
              width: width,
              child: _LookCard(
                look: look,
                selected: look == selected,
                onTap: () => onSelected(look),
              ),
            ),
        ],
      );
    },
  );
}

class _LookCard extends StatelessWidget {
  const _LookCard({
    required this.look,
    required this.selected,
    required this.onTap,
  });
  final Look look;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.lc;
    final t = Theme.of(context).textTheme;
    final ring = c.dark
        ? (c.arcade ? LifeColors.pixelYellow : c.primary)
        : (c.arcade ? LifeColors.pixelPink : c.ink(c.primary));
    final radius = BorderRadius.circular(c.classic ? 16 : c.smallRadius);
    return Semantics(
      button: true,
      selected: selected,
      label: '${look.label} look',
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('look_${look.id}'),
          borderRadius: radius,
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              borderRadius: radius,
              color: c.surface2,
              border: Border.all(
                color: selected ? ring : c.border,
                width: selected ? 3 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _LookPreview(look),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(look.label, style: t.titleSmall, maxLines: 2),
                    ),
                    if (selected)
                      Icon(Icons.check_rounded, size: 18, color: ring),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A tiny drawing of each look in the current light/dark mode (fixed
/// fonts, never scaled).
class _LookPreview extends StatelessWidget {
  const _LookPreview(this.look);
  final Look look;
  @override
  Widget build(BuildContext context) {
    const none = TextScaler.noScaling;
    final dark = Theme.of(context).brightness == Brightness.dark;
    switch (look) {
      case Look.beast:
        return Container(
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF0B0B0B) : const Color(0xFFF2F2EC),
            borderRadius: BorderRadius.circular(4),
          ),
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'DAY 12',
                textScaler: none,
                style: TextStyle(
                  fontFamily: 'Anton',
                  fontSize: 16,
                  height: 1,
                  color: dark ? LifeColors.lime : LifeColors.olive,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                height: 16,
                decoration: ShapeDecoration(
                  color: LifeColors.lime,
                  shape: SkewBorder(
                    side: dark
                        ? BorderSide.none
                        : const BorderSide(color: Color(0xFF0B0B0B), width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                height: 4,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  gradient: const LinearGradient(
                    colors: [LifeColors.lime, LifeColors.hotOrange],
                  ),
                ),
              ),
            ],
          ),
        );
      case Look.arcade:
        return Container(
          color: dark ? const Color(0xFF140C2B) : const Color(0xFFF1ECFF),
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'LVL 3',
                textScaler: none,
                style: TextStyle(
                  fontFamily: 'PressStart2P',
                  fontSize: 9,
                  color: dark
                      ? LifeColors.pixelYellow
                      : const Color(0xFF1A1040),
                  shadows: dark
                      ? null
                      : const [
                          Shadow(
                            color: LifeColors.pixelPink,
                            offset: Offset(2, 2),
                          ),
                        ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                height: 14,
                decoration: BoxDecoration(
                  color: LifeColors.pixelPink,
                  boxShadow: LifeColors.pixelFrame(2),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  for (var i = 0; i < 6; i++) ...[
                    Expanded(
                      child: Container(
                        height: 5,
                        color: i < 4
                            ? LifeColors.pixelGreen
                            : const Color(0xFF000000),
                      ),
                    ),
                    if (i < 5) const SizedBox(width: 2),
                  ],
                ],
              ),
            ],
          ),
        );
      case Look.classic:
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: dark
                  ? const [
                      Color(0xFF1C2410),
                      Color(0xFF07080D),
                      Color(0xFF2A0F1A),
                    ]
                  : const [
                      Color(0xFFE6F5C4),
                      Color(0xFFF4F5EE),
                      Color(0xFFFBE0EA),
                    ],
            ),
          ),
          padding: const EdgeInsets.all(8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hello',
                textScaler: none,
                style: TextStyle(
                  fontFamily: 'Jakarta',
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: dark
                      ? const Color(0xFFC6F135)
                      : const Color(0xFF4D7C0F),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                height: 16,
                decoration: BoxDecoration(
                  color: dark
                      ? const Color(0x33FFFFFF)
                      : const Color(0xCCFFFFFF),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: dark
                        ? const Color(0x33FFFFFF)
                        : const Color(0xFFE2E5D8),
                  ),
                ),
              ),
            ],
          ),
        );
    }
  }
}

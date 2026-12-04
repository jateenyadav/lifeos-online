import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../theme/tokens.dart';
import '../../widgets/look_fx.dart';
import '../../widgets/ui.dart';
import '../data/models.dart';
import '../food/off_client.dart';
import '../gym_controller.dart';
import '../logic.dart';
import 'widgets.dart';

/// Food: what was eaten on one day, per slot, against the target (§6:
/// eating enough and protein; never red, never "over budget").
class GymFoodTab extends StatefulWidget {
  const GymFoodTab({super.key, required this.gym});
  final GymController gym;
  @override
  State<GymFoodTab> createState() => _GymFoodTabState();
}

class _GymFoodTabState extends State<GymFoodTab> {
  String? _date;
  GymController get gym => widget.gym;
  String get date => _date ?? gym.today;

  void _shift(int days) {
    final d = parseDate(date);
    final next = dateKey(DateTime(d.year, d.month, d.day + days));
    if (next.compareTo(gym.today) > 0) return;
    setState(() => _date = next == gym.today ? null : next);
  }

  String get _yesterday {
    final d = parseDate(date);
    return dateKey(DateTime(d.year, d.month, d.day - 1));
  }

  Future<void> _copyYesterday() async {
    final n = await gym.copyDay(_yesterday, date);
    if (!mounted) return;
    snack(
      context,
      n == 0
          ? 'Nothing was logged the day before.'
          : 'Copied $n item${n == 1 ? '' : 's'} from the day before.',
    );
  }

  Future<void> _add(String slot) async {
    final food = await showGymSheet<Food>(
      context,
      (_) => _FoodPicker(gym: gym),
      full: true,
    );
    if (food == null || !mounted) return;
    await _logWithQty(food, slot);
  }

  Future<void> _logWithQty(Food food, String slot) async {
    final qty = await _askQty(context, food);
    if (qty == null) return;
    await gym.logFood(food, date: date, slot: slot, qty: qty);
    if (mounted) snack(context, 'Added ${food.name}.');
  }

  Future<void> _scan() async {
    final code = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute(builder: (_) => const _ScanScreen()));
    if (code == null || !mounted) return;
    final repos = gym.repos;
    Food? food;
    for (final f in repos.foods.all()) {
      if (f.value.barcode == code) food = f.value;
    }
    if (food == null) {
      OffProduct? p;
      String? error;
      try {
        p = await gym.foodFacts.lookup(code);
      } on OffException catch (e) {
        error = e.message;
      }
      if (!mounted) return;
      if (error != null) snack(context, error);
      if (p == null && error == null) {
        snack(
          context,
          'This barcode is not in Open Food Facts. Add it by hand.',
        );
      }
      final draft = Food(
        id: '',
        name: p?.name ?? '',
        serving: p?.serving ?? '1 serving',
        grams: p?.grams,
        kcal: p?.kcal ?? 0,
        proteinG: p?.proteinG ?? 0,
        carbsG: p?.carbsG ?? 0,
        fatG: p?.fatG ?? 0,
        barcode: code,
      );
      final saved = await _editFood(
        context,
        draft,
        title: p == null ? 'Add scanned food' : 'Check the label',
        note: p == null
            ? null
            : 'From Open Food Facts. Values are what the label says; fix anything that looks off.',
      );
      if (saved == null || !mounted) return;
      final id = await repos.foods.save(saved);
      food = Food.fromJson(id, saved.toJson());
    }
    if (!mounted) return;
    await _logWithQty(food, slotFor(gym.clock()));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.lc;
    final repos = gym.repos;
    final today = gym.today;
    final meals = repos.mealsOn(date);
    final eaten = totalsOf(meals.map((m) => m.value));
    final targets = gym.targets;
    final low = lowIntakeNote(
      date: date,
      now: gym.clock(),
      eaten: eaten,
      bmr: targets.bmr,
    );
    final over = overTargetNote(eaten: eaten, target: targets.kcal);
    final dayTick = repos.day(date).food;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            IconButton(
              key: const Key('food_prev_day'),
              tooltip: 'Day before',
              onPressed: () => _shift(-1),
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: Text(
                niceDate(date, today: today),
                textAlign: TextAlign.center,
                style: t.titleMedium,
              ),
            ),
            IconButton(
              key: const Key('food_next_day'),
              tooltip: 'Next day',
              onPressed: date == today ? null : () => _shift(1),
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        if (date != today)
          Center(
            child: TextButton(
              onPressed: () => setState(() => _date = null),
              child: const Text('Back to today'),
            ),
          ),
        const SizedBox(height: 8),
        LCard(
          hero: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CardTitle(
                c.arcade ? 'Fuel' : 'Eaten',
                icon: Icons.restaurant_rounded,
              ),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  CountUp(
                    eaten.kcal.round(),
                    format: fmtInt,
                    textKey: const Key('food_total_kcal'),
                    style: t.headlineLarge?.copyWith(fontFeatures: tabular),
                  ),
                  const SizedBox(width: 6),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      targets.kcal == null
                          ? 'kcal'
                          : 'of ${fmtInt(targets.kcal!)} kcal',
                      style: t.bodyMedium?.copyWith(color: c.muted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (targets.kcal != null)
                GymBar(
                  value: eaten.kcal / targets.kcal!,
                  // Above target stays a calm, neutral colour (§6).
                  color: over == null ? gymColor : c.muted,
                )
              else
                Text(
                  'Add your details in Gym settings for a daily target.',
                  key: const Key('food_no_target'),
                  style: t.bodySmall,
                ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 12,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Padding(
                    padding: EdgeInsets.zero,
                    child: Text(
                      targets.proteinG == null
                          ? 'Protein ${fmtInt(eaten.proteinG)} g'
                          : 'Protein ${fmtInt(eaten.proteinG)} of ${fmtInt(targets.proteinG!)} g',
                      key: const Key('food_protein'),
                      style: t.titleSmall,
                    ),
                  ),
                  Text(
                    'Carbs ${fmtInt(eaten.carbsG)} g · Fat ${fmtInt(eaten.fatG)} g',
                    style: t.bodySmall,
                  ),
                ],
              ),
              if (targets.proteinG != null) ...[
                const SizedBox(height: 6),
                GymBar(
                  value: eaten.proteinG / targets.proteinG!,
                  color: c.info,
                ),
              ],
              if (over != null) ...[
                const SizedBox(height: 12),
                Text(
                  over,
                  key: const Key('food_over_note'),
                  style: t.bodyMedium,
                ),
              ],
              if (low != null) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.restaurant_menu_rounded,
                      size: 18,
                      color: c.info,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        low,
                        key: const Key('food_low_note'),
                        style: t.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        LCard(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Builder(
            builder: (context) => SwitchListTile(
              key: const Key('food_day_tick'),
              value: dayTick,
              onChanged: (v) {
                if (v) {
                  celebrate(context, context.lc.arcade ? '+30 XP' : 'BEAST.');
                }
                gym.setFoodTick(date, v);
              },
              title: const Text('I ate properly today'),
              subtitle: const Text('A hand tick, no counting needed.'),
            ),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              key: const Key('food_copy_yesterday'),
              onPressed: _copyYesterday,
              icon: const Icon(Icons.copy_all_rounded, size: 18),
              label: const Text('Copy day before'),
            ),
            OutlinedButton.icon(
              key: const Key('food_scan'),
              onPressed: _scan,
              icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
              label: const Text('Scan barcode'),
            ),
            OutlinedButton.icon(
              key: const Key('food_my_foods'),
              onPressed: () => showGymSheet<void>(
                context,
                (_) => _MyFoods(gym: gym),
                full: true,
              ),
              icon: const Icon(Icons.bookmark_border_rounded, size: 18),
              label: const Text('My foods'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (final slot in mealSlots) _slot(slot),
        const SizedBox(height: 8),
        Text(
          'Built-in foods are approximate. Home recipes vary.',
          textAlign: TextAlign.center,
          style: t.bodySmall,
        ),
      ],
    );
  }

  Widget _slot(String slot) {
    final t = Theme.of(context).textTheme;
    final c = context.lc;
    final meals = gym.repos
        .mealsOn(date)
        .where((m) => m.value.slot == slot)
        .toList();
    final sub = totalsOf(meals.map((m) => m.value));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 8),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    c.caps(mealSlotLabels[slot]!),
                    style: t.titleLarge,
                  ),
                ),
              ),
              if (meals.isNotEmpty)
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Text(
                      '${fmtInt(sub.kcal)} kcal · ${fmtInt(sub.proteinG)} g protein',
                      textAlign: TextAlign.end,
                      style: t.bodySmall,
                    ),
                  ),
                ),
              IconButton.filledTonal(
                key: Key('food_add_$slot'),
                tooltip: 'Add to ${mealSlotLabels[slot]}',
                onPressed: () => _add(slot),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
        ),
        if (meals.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 4, left: 2),
            child: Text('Nothing yet.', style: t.bodySmall),
          ),
        for (final m in meals)
          LCard(
            key: Key('meal_${m.id}'),
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.value.name,
                        style: t.titleSmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${fmtInt(m.value.kcal)} kcal · ${fmt1(m.value.proteinG)} g protein · ${m.value.time}',
                        style: t.bodySmall,
                      ),
                    ],
                  ),
                ),
                _QtyStepper(
                  keyPrefix: 'meal_qty_${m.id}',
                  value: m.value.qty,
                  onChanged: (q) =>
                      gym.repos.meals.save(m.value.withQty(q), id: m.id),
                ),
                IconButton(
                  key: Key('meal_delete_${m.id}'),
                  tooltip: 'Remove ${m.value.name}',
                  onPressed: () async {
                    final keep = m.value;
                    await gym.repos.meals.delete(m.id);
                    if (!mounted) return;
                    ScaffoldMessenger.maybeOf(context)
                      ?..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text('Removed ${keep.name}.'),
                          action: SnackBarAction(
                            label: 'Undo',
                            onPressed: () =>
                                gym.repos.meals.save(keep, id: m.id),
                          ),
                        ),
                      );
                  },
                  icon: Icon(Icons.close_rounded, color: c.muted),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

String _qtyText(double q) {
  final s = q.toStringAsFixed(2);
  return s.replaceAll(RegExp(r'0+$'), '').replaceAll(RegExp(r'\.$'), '');
}

/// Servings stepper in quarter steps (0.25 to 20).
class _QtyStepper extends StatelessWidget {
  const _QtyStepper({
    required this.value,
    required this.onChanged,
    required this.keyPrefix,
  });
  final double value;
  final ValueChanged<double> onChanged;
  final String keyPrefix;

  void _set(double v) {
    HapticFeedback.selectionClick();
    onChanged(v.clamp(0.25, 20).toDouble());
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Semantics(
      label: '${_qtyText(value)} servings',
      child: Container(
        decoration: BoxDecoration(
          color: context.lc.surface2,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              key: Key('${keyPrefix}_minus'),
              tooltip: 'Less',
              visualDensity: VisualDensity.compact,
              onPressed: value <= .25 ? null : () => _set(value - .25),
              icon: const Icon(Icons.remove_rounded, size: 18),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 34),
              child: Text(
                '×${_qtyText(value)}',
                key: Key('${keyPrefix}_value'),
                textAlign: TextAlign.center,
                style: t.titleSmall?.copyWith(fontFeatures: tabular),
              ),
            ),
            IconButton(
              key: Key('${keyPrefix}_plus'),
              tooltip: 'More',
              visualDensity: VisualDensity.compact,
              onPressed: value >= 20 ? null : () => _set(value + .25),
              icon: const Icon(Icons.add_rounded, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}

/// How many servings? Returns null when cancelled.
Future<double?> _askQty(BuildContext context, Food food) =>
    showGymSheet<double>(context, (_) => _QtySheet(food: food));

class _QtySheet extends StatefulWidget {
  const _QtySheet({required this.food});
  final Food food;
  @override
  State<_QtySheet> createState() => _QtySheetState();
}

class _QtySheetState extends State<_QtySheet> {
  double _qty = 1;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final f = widget.food;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(f.name, style: t.titleLarge),
          const SizedBox(height: 4),
          Text(
            '${f.serving}${f.grams == null ? '' : ' (${fmtInt(f.grams!)} g)'}${f.custom ? '' : ' · approx'}',
            style: t.bodySmall,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${fmtInt(f.kcal * _qty)} kcal · ${fmt1(f.proteinG * _qty)} g protein',
                  key: const Key('qty_preview'),
                  style: t.titleMedium,
                ),
              ),
              _QtyStepper(
                keyPrefix: 'qty_sheet',
                value: _qty,
                onChanged: (q) => setState(() => _qty = q),
              ),
            ],
          ),
          const SizedBox(height: 18),
          FilledButton(
            key: const Key('qty_add'),
            onPressed: () => Navigator.pop(context, _qty),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

/// Search built-in and the user's own foods.
class _FoodPicker extends StatefulWidget {
  const _FoodPicker({required this.gym});
  final GymController gym;
  @override
  State<_FoodPicker> createState() => _FoodPickerState();
}

class _FoodPickerState extends State<_FoodPicker> {
  String _q = '';
  String? _group;

  @override
  Widget build(BuildContext context) {
    final gym = widget.gym;
    final cat = gym.catalog;
    final t = Theme.of(context).textTheme;
    if (cat == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final all = cat.allFoods(gym.repos);
    final groups = {for (final f in cat.foods) ?f.group}.toList();
    final q = _q.trim().toLowerCase();
    final list = all.where((f) {
      if (_group == 'mine' && !f.custom) return false;
      if (_group != null && _group != 'mine' && f.group != _group) return false;
      return q.isEmpty || f.name.toLowerCase().contains(q);
    }).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: TextField(
            key: const Key('food_search'),
            autofocus: false,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search_rounded),
              hintText: 'Search foods (roti, dal, paneer…)',
            ),
            onChanged: (v) => setState(() => _q = v),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final g in <String?>[null, 'mine', ...groups])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(
                      g == null
                          ? 'All'
                          : g == 'mine'
                          ? 'My foods'
                          : g,
                    ),
                    selected: _group == g,
                    onSelected: (_) => setState(() => _group = g),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 24),
            children: [
              ListTile(
                key: const Key('food_new'),
                leading: IconTile(Icons.add_rounded, color: gymColor, size: 36),
                title: Text(q.isEmpty ? 'New food' : 'New food "${_q.trim()}"'),
                subtitle: const Text('Saved to My foods'),
                onTap: () async {
                  final f = await _editFood(
                    context,
                    Food(
                      id: '',
                      name: _q.trim(),
                      serving: '1 serving',
                      kcal: 0,
                    ),
                    title: 'New food',
                  );
                  if (f == null || !context.mounted) return;
                  final id = await gym.repos.foods.save(f);
                  if (context.mounted) {
                    Navigator.pop(context, Food.fromJson(id, f.toJson()));
                  }
                },
              ),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'No food matches. Add it as a new food.',
                    textAlign: TextAlign.center,
                    style: t.bodySmall,
                  ),
                ),
              for (final f in list.take(200))
                ListTile(
                  key: Key('food_pick_${f.id}'),
                  title: Text(f.name),
                  subtitle: Text(
                    '${f.serving} · ${fmtInt(f.kcal)} kcal · ${fmt1(f.proteinG)} g protein${f.custom ? '' : ' · approx'}',
                  ),
                  trailing: f.custom
                      ? GymPill('Mine', color: gymColor)
                      : (f.barcode != null
                            ? const Icon(Icons.qr_code_rounded)
                            : null),
                  onTap: () => Navigator.pop(context, f),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The user's own foods: add, edit, delete.
class _MyFoods extends StatelessWidget {
  const _MyFoods({required this.gym});
  final GymController gym;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: gym,
    builder: (context, _) {
      final t = Theme.of(context).textTheme;
      final foods = gym.repos.foods.all()
        ..sort(
          (a, b) =>
              a.value.name.toLowerCase().compareTo(b.value.name.toLowerCase()),
        );
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text('My foods', style: t.headlineSmall),
          const SizedBox(height: 4),
          Text(
            'Foods you made or scanned. Changing one does not change what you already logged.',
            style: t.bodySmall,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('my_foods_new'),
            onPressed: () async {
              final f = await _editFood(
                context,
                const Food(id: '', name: '', serving: '1 serving', kcal: 0),
                title: 'New food',
              );
              if (f != null) await gym.repos.foods.save(f);
            },
            icon: const Icon(Icons.add_rounded),
            label: const Text('New food'),
          ),
          const SizedBox(height: 12),
          if (foods.isEmpty)
            const EmptyState(
              title: 'No foods of your own yet.',
              detail: 'Add a home recipe or scan a packet.',
              icon: Icons.bookmark_border_rounded,
            ),
          for (final e in foods)
            LCard(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.value.name, style: t.titleSmall),
                        Text(
                          '${e.value.serving} · ${fmtInt(e.value.kcal)} kcal · ${fmt1(e.value.proteinG)} g protein',
                          style: t.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit ${e.value.name}',
                    onPressed: () async {
                      final f = await _editFood(
                        context,
                        e.value,
                        title: 'Edit food',
                      );
                      if (f != null) await gym.repos.foods.save(f, id: e.id);
                    },
                    icon: const Icon(Icons.edit_outlined),
                  ),
                  IconButton(
                    tooltip: 'Delete ${e.value.name}',
                    onPressed: () async {
                      final ok = await confirm(
                        context,
                        title: 'Delete ${e.value.name}?',
                        body: 'Meals you already logged keep their numbers.',
                      );
                      if (ok) await gym.repos.foods.delete(e.id);
                    },
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}

/// Edit form for a custom food. Returns the edited food (id unchanged).
Future<Food?> _editFood(
  BuildContext context,
  Food food, {
  required String title,
  String? note,
}) => showGymSheet<Food>(
  context,
  (_) => _FoodForm(food: food, title: title, note: note),
);

class _FoodForm extends StatefulWidget {
  const _FoodForm({required this.food, required this.title, this.note});
  final Food food;
  final String title;
  final String? note;
  @override
  State<_FoodForm> createState() => _FoodFormState();
}

class _FoodFormState extends State<_FoodForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.food.name);
  late final _serving = TextEditingController(text: widget.food.serving);
  late final _grams = TextEditingController(
    text: widget.food.grams == null ? '' : fmt1(widget.food.grams!),
  );
  late final _kcal = TextEditingController(text: _n(widget.food.kcal));
  late final _protein = TextEditingController(text: _n(widget.food.proteinG));
  late final _carbs = TextEditingController(text: _n(widget.food.carbsG));
  late final _fat = TextEditingController(text: _n(widget.food.fatG));

  static String _n(double v) => v == 0 ? '' : fmt1(v);

  @override
  void dispose() {
    for (final c in [_name, _serving, _grams, _kcal, _protein, _carbs, _fat]) {
      c.dispose();
    }
    super.dispose();
  }

  double _v(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.')) ?? 0;

  Widget _num(
    TextEditingController c,
    String label,
    double max, {
    Key? key,
    String? suffix,
  }) => TextFormField(
    key: key,
    controller: c,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(labelText: label, suffixText: suffix),
    validator: (s) {
      if (s == null || s.trim().isEmpty) return null;
      final v = double.tryParse(s.trim().replaceAll(',', '.'));
      if (v == null || v < 0 || v > max) return '0 to ${max.round()}';
      return null;
    },
  );

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.title, style: t.headlineSmall),
            if (widget.note != null) ...[
              const SizedBox(height: 6),
              Text(widget.note!, style: t.bodySmall),
            ],
            if (widget.food.barcode != null) ...[
              const SizedBox(height: 6),
              GymPill(
                'Barcode ${widget.food.barcode}',
                icon: Icons.qr_code_rounded,
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('food_form_name'),
              controller: _name,
              maxLength: 80,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (s) =>
                  (s == null || s.trim().isEmpty) ? 'Enter a name' : null,
            ),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: _serving,
                    maxLength: 40,
                    decoration: const InputDecoration(labelText: 'One serving'),
                    validator: (s) => (s == null || s.trim().isEmpty)
                        ? 'For example 1 bowl'
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: _num(_grams, 'Grams', 10000, suffix: 'g'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text('Per serving', style: t.labelMedium),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: _num(
                    _kcal,
                    'Calories',
                    5000,
                    key: const Key('food_form_kcal'),
                    suffix: 'kcal',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _num(
                    _protein,
                    'Protein',
                    500,
                    key: const Key('food_form_protein'),
                    suffix: 'g',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: _num(_carbs, 'Carbs', 500, suffix: 'g')),
                const SizedBox(width: 10),
                Expanded(child: _num(_fat, 'Fat', 500, suffix: 'g')),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('food_form_save'),
              onPressed: () {
                if (!(_form.currentState?.validate() ?? false)) return;
                final g = _grams.text.trim().isEmpty ? null : _v(_grams);
                Navigator.pop(
                  context,
                  Food(
                    id: widget.food.id,
                    name: _name.text.trim(),
                    serving: _serving.text.trim(),
                    grams: g,
                    kcal: _v(_kcal),
                    proteinG: _v(_protein),
                    carbsG: _v(_carbs),
                    fatG: _v(_fat),
                    barcode: widget.food.barcode,
                    custom: true,
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Camera barcode scan with a typed fallback. Returns the barcode.
class _ScanScreen extends StatefulWidget {
  const _ScanScreen();
  @override
  State<_ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<_ScanScreen> {
  final _controller = MobileScannerController(
    formats: const [
      BarcodeFormat.ean13,
      BarcodeFormat.ean8,
      BarcodeFormat.upcA,
      BarcodeFormat.upcE,
    ],
  );
  final _typed = TextEditingController();
  bool _done = false;

  @override
  void dispose() {
    _controller.dispose();
    _typed.dispose();
    super.dispose();
  }

  void _finish(String code) {
    if (_done) return;
    final c = code.trim();
    if (!OpenFoodFactsClient.validBarcode(c)) {
      snack(context, 'That is not a food barcode.');
      return;
    }
    _done = true;
    HapticFeedback.mediumImpact();
    Navigator.pop(context, c);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Scan a barcode')),
      body: Column(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MobileScanner(
                      controller: _controller,
                      onDetect: (capture) {
                        for (final b in capture.barcodes) {
                          final v = b.rawValue;
                          if (v != null &&
                              OpenFoodFactsClient.validBarcode(v)) {
                            _finish(v);
                            return;
                          }
                        }
                      },
                      errorBuilder: (context, error) => Container(
                        color: context.lc.surface2,
                        padding: const EdgeInsets.all(24),
                        alignment: Alignment.center,
                        child: Text(
                          error.errorCode ==
                                  MobileScannerErrorCode.permissionDenied
                              ? 'LifeOS needs the camera to scan. Allow it in Android settings, or type the number below.'
                              : 'The camera is not available. Type the number below.',
                          textAlign: TextAlign.center,
                          style: t.bodyMedium,
                        ),
                      ),
                    ),
                    IgnorePointer(
                      child: Center(
                        child: Container(
                          width: 260,
                          height: 140,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: gymAccent(context),
                              width: 3,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              'Only the barcode number is sent to Open Food Facts.',
              style: t.bodySmall,
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('scan_manual'),
                      controller: _typed,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Or type the barcode number',
                      ),
                      onSubmitted: _finish,
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: () => _finish(_typed.text),
                    child: const Text('Look up'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repos/merchants_repo.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../../widgets/pickers.dart';

class MerchantsScreen extends ConsumerStatefulWidget {
  const MerchantsScreen({super.key});
  @override
  ConsumerState<MerchantsScreen> createState() => _MerchantsScreenState();
}

class _MerchantsScreenState extends ConsumerState<MerchantsScreen> {
  String _q = '';
  @override
  Widget build(BuildContext context) {
    final merchants = ref.watch(merchantsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Merchants')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              decoration: const InputDecoration(hintText: 'Search merchants', prefixIcon: Icon(Icons.search)),
              onChanged: (v) => setState(() => _q = v.toLowerCase()),
            ),
          ),
          Expanded(
            child: AsyncBody(
              value: merchants,
              builder: (list) {
                final f = list.where((m) => m.merchant.displayName.toLowerCase().contains(_q)).toList();
                if (f.isEmpty) {
                  return const EmptyState(
                    icon: Icons.storefront,
                    title: 'No merchants yet',
                    message: 'Merchants are learned automatically from your transactions.',
                  );
                }
                return ListView(
                  children: [
                    for (final m in f)
                      ListTile(
                        title: Text(m.merchant.displayName),
                        subtitle: Text(
                          [
                            m.category?.name ?? 'No category remembered',
                            '${m.merchant.txnCount} txns',
                            if (m.aliases.isNotEmpty) '${m.aliases.length} alias${m.aliases.length == 1 ? '' : 'es'}',
                          ].join(' · '),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _sheet(context, m, list),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sheet(BuildContext context, MerchantWithStats m, List<MerchantWithStats> all) async {
    final repo = ref.read(merchantsRepoProvider);
    await showModalBottomSheet(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(m.merchant.displayName, style: Theme.of(ctx).textTheme.titleMedium),
              subtitle: Text('Key: ${m.merchant.normalizedKey}'),
            ),
            ListTile(
              leading: const Icon(Icons.category_outlined),
              title: Text(m.category?.name ?? 'Set category'),
              subtitle: const Text('Applied automatically to future payments'),
              onTap: () async {
                final c = await pickCategory(ctx);
                if (c != null) await repo.learnCategory(m.merchant.id, c.id);
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_note),
              title: const Text('Rename / notes'),
              subtitle: Text(m.merchant.notes ?? 'No notes'),
              onTap: () async {
                final name = TextEditingController(text: m.merchant.displayName);
                final notes = TextEditingController(text: m.merchant.notes);
                final ok = await showDialog<bool>(
                  context: ctx,
                  builder: (d) => AlertDialog(
                    title: const Text('Merchant details'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(
                          controller: name,
                          decoration: const InputDecoration(labelText: 'Display name'),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: notes,
                          maxLines: 3,
                          decoration: const InputDecoration(labelText: 'Notes'),
                        ),
                      ],
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
                      FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('Save')),
                    ],
                  ),
                );
                if (ok == true) {
                  await repo.updateDetails(
                    m.merchant.id,
                    displayName: name.text.trim(),
                    notes: notes.text.trim().isEmpty ? null : notes.text.trim(),
                  );
                }
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.alternate_email),
              title: const Text('Add alias'),
              subtitle: Text(
                m.aliases.isEmpty ? 'e.g. how it appears in SMS' : m.aliases.map((a) => a.alias).join(', '),
              ),
              onTap: () async {
                final c = TextEditingController();
                final v = await showDialog<String>(
                  context: ctx,
                  builder: (d) => AlertDialog(
                    title: const Text('Alias'),
                    content: TextField(
                      controller: c,
                      autofocus: true,
                      decoration: const InputDecoration(hintText: 'SHARMA GEN STORE'),
                    ),
                    actions: [FilledButton(onPressed: () => Navigator.pop(d, c.text), child: const Text('Add'))],
                  ),
                );
                if (v != null && v.trim().isNotEmpty) await repo.addUserAlias(m.merchant.id, v);
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.merge_type),
              title: const Text('Merge into another merchant'),
              subtitle: const Text('Only if they are the same shop'),
              onTap: () async {
                final target = await showModalBottomSheet<int>(
                  context: ctx,
                  showDragHandle: true,
                  builder: (s) => ListView(
                    children: [
                      for (final o in all.where((o) => o.merchant.id != m.merchant.id))
                        ListTile(title: Text(o.merchant.displayName), onTap: () => Navigator.pop(s, o.merchant.id)),
                    ],
                  ),
                );
                if (target != null) await repo.merge(fromId: m.merchant.id, intoId: target);
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }
}

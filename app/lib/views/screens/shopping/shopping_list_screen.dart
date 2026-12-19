import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants.dart';
import '../../../data/models/shopping_item.dart';
import '../../../viewmodels/pantry_view_model.dart';
import '../../../viewmodels/shopping_view_model.dart';
import '../../../viewmodels/sync_view_model.dart';
import '../../widgets/common.dart';
import '../../widgets/form_fields.dart';

class ShoppingListScreen extends StatefulWidget {
  const ShoppingListScreen({super.key});

  @override
  State<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends State<ShoppingListScreen> {
  final _quick = TextEditingController();

  @override
  void dispose() {
    _quick.dispose();
    super.dispose();
  }

  Future<void> _quickAdd() async {
    final name = _quick.text.trim();
    if (name.isEmpty) {
      showSnack(context, 'Type an item name first');
      return;
    }
    if (name.length > 80) {
      showSnack(context, 'Item name is too long');
      return;
    }
    await context.read<ShoppingViewModel>().add(name: name);
    _quick.clear();
  }

  Future<void> _moveToPantry() async {
    final n = await context.read<ShoppingViewModel>().moveBoughtToPantry(context.read<PantryViewModel>());
    if (mounted) showSnack(context, 'Moved $n item(s) to your pantry. Check their expiry dates!');
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ShoppingViewModel>();
    final t = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shopping list'),
        actions: [
          if (vm.bought.isNotEmpty)
            IconButton(
              tooltip: 'Clear bought items',
              icon: const Icon(Icons.cleaning_services_outlined),
              onPressed: () async {
                final ok = await confirmDialog(
                  context,
                  title: 'Clear bought items?',
                  message: 'Remove ${vm.bought.length} ticked item(s) from the list?',
                  confirm: 'Clear',
                );
                if (ok) await vm.clearBought();
              },
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('shopping_quick_add'),
                    controller: _quick,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _quickAdd(),
                    decoration: const InputDecoration(hintText: 'Add an item…', prefixIcon: Icon(Icons.add_shopping_cart)),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(tooltip: 'Add', onPressed: _quickAdd, icon: const Icon(Icons.add)),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => context.read<SyncViewModel>().syncNow(),
              child: vm.items.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 60),
                        EmptyState(
                          icon: Icons.shopping_basket_outlined,
                          title: 'Your list is empty',
                          message: 'Add items here, or send missing recipe ingredients straight to this list.',
                        ),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                      children: [
                        SectionHeader('To buy (${vm.toBuy.length})'),
                        if (vm.toBuy.isEmpty)
                          const Card(
                            child: ListTile(leading: Icon(Icons.celebration_outlined), title: Text('All done!')),
                          ),
                        ...vm.toBuy.map((i) => _ShoppingTile(item: i)),
                        if (vm.bought.isNotEmpty) ...[
                          SectionHeader('In the basket (${vm.bought.length})'),
                          ...vm.bought.map((i) => _ShoppingTile(item: i)),
                          const SizedBox(height: 12),
                          FilledButton.tonalIcon(
                            onPressed: _moveToPantry,
                            icon: const Icon(Icons.kitchen),
                            label: const Text('Put bought items in pantry'),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Text(
                              'Bought items are added to your pantry with a 7-day expiry you can adjust.',
                              textAlign: TextAlign.center,
                              style: t.textTheme.bodySmall,
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShoppingTile extends StatelessWidget {
  const _ShoppingTile({required this.item});
  final ShoppingItem item;

  @override
  Widget build(BuildContext context) {
    final vm = context.read<ShoppingViewModel>();
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Dismissible(
        key: ValueKey(item.id),
        direction: DismissDirection.endToStart,
        background: Container(
          decoration: BoxDecoration(color: t.colorScheme.error, borderRadius: BorderRadius.circular(18)),
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          child: Icon(Icons.delete_outline, color: t.colorScheme.onError),
        ),
        onDismissed: (_) => vm.delete(item.id),
        child: Card(
          child: ListTile(
            leading: Checkbox(value: item.checked, onChanged: (_) => vm.toggle(item)),
            title: Text(
              item.name,
              style: TextStyle(
                decoration: item.checked ? TextDecoration.lineThrough : null,
                color: item.checked ? t.colorScheme.onSurfaceVariant : null,
              ),
            ),
            subtitle: Text('${item.quantityLabel} · ${item.category}'),
            trailing: IconButton(tooltip: 'Edit', icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(context)),
            onTap: () => vm.toggle(item),
          ),
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context) async {
    final vm = context.read<ShoppingViewModel>();
    final form = GlobalKey<FormState>();
    final name = TextEditingController(text: item.name);
    var qty = item.quantity;
    var unit = item.unit;
    var category = item.category;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: StatefulBuilder(
          builder: (ctx, setSt) => Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Edit item', style: Theme.of(ctx).textTheme.titleLarge),
                const SizedBox(height: 16),
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Name'),
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Name is required' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: QuantityStepperField(label: 'Quantity', initialValue: qty, onChanged: (v) => qty = v),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: AppConstants.units.contains(unit) ? unit : 'pcs',
                        decoration: const InputDecoration(labelText: 'Unit'),
                        items: AppConstants.units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                        onChanged: (v) => unit = v ?? unit,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: AppConstants.pantryCategories.contains(category) ? category : 'Other',
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: AppConstants.pantryCategories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) => category = v ?? category,
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () {
                    if (form.currentState!.validate()) Navigator.pop(ctx, true);
                  },
                  child: const Text('Save'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (saved == true) {
      await vm.save(item.copyWith(name: name.text.trim(), quantity: qty, unit: unit, category: category));
    }
    name.dispose();
  }
}

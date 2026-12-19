import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants.dart';
import '../../../core/theme.dart';
import '../../../data/models/pantry_item.dart';
import '../../../viewmodels/pantry_view_model.dart';
import '../../../viewmodels/sync_view_model.dart';
import '../../widgets/common.dart';
import '../../widgets/pantry_tile.dart';
import 'pantry_form_screen.dart';

/// READ + DELETE: searchable, filterable pantry list.
/// Swipe right = use one, swipe left = delete (with undo).
class PantryListScreen extends StatelessWidget {
  const PantryListScreen({super.key});

  Future<void> _delete(BuildContext context, PantryItem item) async {
    final vm = context.read<PantryViewModel>();
    await vm.delete(item.id);
    if (!context.mounted) return;
    showSnack(
      context,
      '${item.name} removed',
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () => vm.create(item.copyWith(updatedAt: DateTime.now().millisecondsSinceEpoch)),
      ),
    );
  }

  Future<void> _useOne(BuildContext context, PantryItem item) async {
    final finished = await context.read<PantryViewModel>().consume(item, 1);
    if (context.mounted) showSnack(context, finished ? '${item.name} finished and removed' : 'Used 1 ${item.unit} of ${item.name}');
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PantryViewModel>();
    final items = vm.filtered;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pantry'),
        actions: [
          PopupMenuButton<String?>(
            tooltip: 'Filter by category',
            icon: Badge(isLabelVisible: vm.category != null, child: const Icon(Icons.filter_list)),
            initialValue: vm.category,
            onSelected: vm.setCategory,
            itemBuilder: (_) => [
              const PopupMenuItem(value: null, child: Text('All categories')),
              ...AppConstants.pantryCategories.map(
                (c) => PopupMenuItem(
                  value: c,
                  child: Row(children: [Icon(AppConstants.categoryIcons[c], size: 18), const SizedBox(width: 10), Text(c)]),
                ),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'pantry_fab',
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PantryFormScreen())),
        icon: const Icon(Icons.add),
        label: const Text('Add item'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: SearchField(hint: 'Search pantry…', initial: vm.query, onChanged: vm.setQuery),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _LocationChip(label: 'All (${vm.items.length})', selected: vm.location == null, onTap: () => vm.setLocation(null)),
                for (final l in AppConstants.pantryLocations)
                  _LocationChip(
                    label: '$l (${vm.countAt(l)})',
                    icon: AppConstants.locationIcons[l],
                    selected: vm.location == l,
                    onTap: () => vm.setLocation(l),
                  ),
              ],
            ),
          ),
          if (vm.category != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: InputChip(label: Text(vm.category!), onDeleted: () => vm.setCategory(null)),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => context.read<SyncViewModel>().syncNow(),
              child: items.isEmpty
                  ? ListView(
                      children: [
                        const SizedBox(height: 60),
                        EmptyState(
                          icon: Icons.kitchen_outlined,
                          title: vm.items.isEmpty ? 'Your pantry is empty' : 'No matching items',
                          message: vm.items.isEmpty
                              ? 'Add the food you have at home to start tracking expiry dates.'
                              : 'Try a different search or filter.',
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final item = items[i];
                        return Dismissible(
                          key: ValueKey(item.id),
                          background: const _SwipeBg(color: AppTheme.fresh, icon: Icons.remove_circle_outline, text: 'Use 1', left: true),
                          secondaryBackground: const _SwipeBg(
                            color: AppTheme.danger,
                            icon: Icons.delete_outline,
                            text: 'Delete',
                            left: false,
                          ),
                          confirmDismiss: (dir) async {
                            if (dir == DismissDirection.startToEnd) {
                              await _useOne(context, item);
                              return false; // keep tile; the list refreshes itself
                            }
                            return true;
                          },
                          onDismissed: (_) => _delete(context, item),
                          child: PantryTile(
                            item: item,
                            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PantryFormScreen(item: item))),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LocationChip extends StatelessWidget {
  const _LocationChip({required this.label, required this.selected, required this.onTap, this.icon});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: FilterChip(
      label: Text(label),
      avatar: icon == null ? null : Icon(icon, size: 18),
      selected: selected,
      showCheckmark: false,
      onSelected: (_) => onTap(),
    ),
  );
}

class _SwipeBg extends StatelessWidget {
  const _SwipeBg({required this.color, required this.icon, required this.text, required this.left});
  final Color color;
  final IconData icon;
  final String text;
  final bool left;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
    padding: const EdgeInsets.symmetric(horizontal: 20),
    alignment: left ? Alignment.centerLeft : Alignment.centerRight,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: Colors.white),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
}

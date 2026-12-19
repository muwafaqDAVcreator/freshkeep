import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants.dart';
import '../../../core/date_helpers.dart';
import '../../../viewmodels/meal_plan_view_model.dart';
import '../../../viewmodels/pantry_view_model.dart';
import '../../../viewmodels/recipe_view_model.dart';
import '../../../viewmodels/shopping_view_model.dart';
import '../../widgets/common.dart';
import '../../widgets/week_strip.dart';
import '../recipes/recipe_detail_screen.dart';
import 'meal_form_screen.dart';

class MealPlannerScreen extends StatelessWidget {
  const MealPlannerScreen({super.key});

  /// Adds every missing ingredient of this week's planned recipes to the shopping list.
  Future<void> _shopForWeek(BuildContext context) async {
    final meals = context.read<MealPlanViewModel>();
    final recipes = context.read<RecipeViewModel>();
    final pantry = context.read<PantryViewModel>().items;
    final missing = <String>{};
    for (final m in meals.weekMeals) {
      final r = m.recipeId == null ? null : recipes.byId(m.recipeId!);
      if (r != null) missing.addAll(recipes.missingIngredients(r, pantry));
    }
    if (missing.isEmpty) {
      showSnack(context, 'You already have everything for this week’s recipes');
      return;
    }
    final n = await context.read<ShoppingViewModel>().addIngredients(missing);
    if (context.mounted) showSnack(context, n == 0 ? 'Everything is already on your list' : 'Added $n item(s) to shopping list');
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MealPlanViewModel>();
    final recipes = context.watch<RecipeViewModel>();
    final day = vm.selectedDay;
    final meals = vm.selectedMeals;
    final t = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Meal planner'),
        actions: [
          IconButton(tooltip: 'Go to today', onPressed: () => vm.selectDay(DateHelpers.today()), icon: const Icon(Icons.today)),
          IconButton(tooltip: 'Shop for this week', onPressed: () => _shopForWeek(context), icon: const Icon(Icons.add_shopping_cart)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'meal_fab',
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MealFormScreen(initialDate: day))),
        icon: const Icon(Icons.add),
        label: const Text('Add meal'),
      ),
      body: Column(
        children: [
          WeekStrip(
            days: vm.weekDays,
            selected: day,
            onSelect: vm.selectDay,
            countFor: vm.countOn,
            onPrevWeek: () => vm.shiftWeek(-1),
            onNextWeek: () => vm.shiftWeek(1),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Row(
              children: [
                Text(DateHelpers.pretty(day), style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                const Spacer(),
                Text('${vm.weekMeals.length} meals this week', style: t.textTheme.bodySmall),
              ],
            ),
          ),
          Expanded(
            child: meals.isEmpty
                ? const EmptyState(
                    icon: Icons.restaurant_outlined,
                    title: 'Nothing planned',
                    message: 'Plan meals around what needs using up first.',
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                    children: [
                      for (final type in AppConstants.mealTypes)
                        for (final m in meals.where((m) => m.mealType == type))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Dismissible(
                              key: ValueKey(m.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                decoration: BoxDecoration(color: t.colorScheme.error, borderRadius: BorderRadius.circular(18)),
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                child: Icon(Icons.delete_outline, color: t.colorScheme.onError),
                              ),
                              onDismissed: (_) {
                                vm.delete(m.id);
                                showSnack(
                                  context,
                                  '${m.title} removed',
                                  action: SnackBarAction(
                                    label: 'Undo',
                                    onPressed: () => vm.create(m.copyWith(updatedAt: DateTime.now().millisecondsSinceEpoch)),
                                  ),
                                );
                              },
                              child: Card(
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                  leading: CircleAvatar(child: Icon(AppConstants.mealIcons[m.mealType])),
                                  title: Text(m.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                                  subtitle: Text([m.mealType, if (m.notes.isNotEmpty) m.notes].join(' · ')),
                                  trailing: m.recipeId != null && recipes.byId(m.recipeId!) != null
                                      ? IconButton(
                                          tooltip: 'Open recipe',
                                          icon: const Icon(Icons.menu_book_outlined),
                                          onPressed: () => Navigator.push(
                                            context,
                                            MaterialPageRoute(builder: (_) => RecipeDetailScreen(recipeId: m.recipeId!)),
                                          ),
                                        )
                                      : null,
                                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MealFormScreen(meal: m))),
                                ),
                              ),
                            ),
                          ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

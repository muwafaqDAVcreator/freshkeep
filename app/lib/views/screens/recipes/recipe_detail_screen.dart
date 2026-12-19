import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme.dart';
import '../../../viewmodels/pantry_view_model.dart';
import '../../../viewmodels/recipe_view_model.dart';
import '../../../viewmodels/shopping_view_model.dart';
import '../../widgets/common.dart';
import '../planner/meal_form_screen.dart';
import 'recipe_form_screen.dart';

/// Recipe details with live "have / missing" ingredient check against the pantry.
class RecipeDetailScreen extends StatelessWidget {
  const RecipeDetailScreen({super.key, required this.recipeId});
  final String recipeId;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RecipeViewModel>();
    final pantry = context.watch<PantryViewModel>().items;
    final recipe = vm.byId(recipeId);
    final t = Theme.of(context);

    if (recipe == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
          icon: Icons.no_food_outlined,
          title: 'Recipe not found',
          message: 'It may have been deleted on another device.',
        ),
      );
    }

    final status = vm.ingredientStatus(recipe, pantry);
    final missing = status.entries.where((e) => e.value == null).map((e) => e.key).toList();

    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: 'Favourite',
            onPressed: () => vm.toggleFavourite(recipe),
            icon: Icon(recipe.favourite ? Icons.favorite : Icons.favorite_border, color: recipe.favourite ? Colors.redAccent : null),
          ),
          IconButton(
            tooltip: 'Edit',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecipeFormScreen(recipe: recipe))),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final ok = await confirmDialog(
                context,
                title: 'Delete recipe?',
                message: '"${recipe.title}" will be removed from all your devices.',
              );
              if (!ok || !context.mounted) return;
              Navigator.pop(context);
              await vm.delete(recipe.id);
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'plan_recipe_fab',
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MealFormScreen(preselectedRecipe: recipe))),
        icon: const Icon(Icons.calendar_month),
        label: const Text('Plan this meal'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
        children: [
          Text(recipe.title, style: t.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
          if (recipe.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(recipe.description, style: t.textTheme.bodyLarge?.copyWith(color: t.colorScheme.onSurfaceVariant)),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(avatar: const Icon(Icons.schedule, size: 18), label: Text('${recipe.prepMinutes} min')),
              Chip(avatar: const Icon(Icons.people_outline, size: 18), label: Text('${recipe.servings} servings')),
              ...recipe.tags.map((tag) => Chip(label: Text(tag))),
            ],
          ),
          SectionHeader('Ingredients (${recipe.ingredients.length - missing.length}/${recipe.ingredients.length} at home)'),
          Card(
            child: Column(
              children: status.entries.map((e) {
                final p = e.value;
                return ListTile(
                  dense: true,
                  leading: Icon(
                    p != null ? Icons.check_circle : Icons.radio_button_unchecked,
                    color: p != null ? AppTheme.fresh : t.colorScheme.outline,
                  ),
                  title: Text(e.key),
                  subtitle: p == null ? null : Text('${p.name} · ${p.location}${p.isExpiringSoon ? ' · use soon!' : ''}'),
                  trailing: p != null && p.isExpiringSoon ? const Icon(Icons.timer_outlined, color: AppTheme.warning) : null,
                );
              }).toList(),
            ),
          ),
          if (missing.isNotEmpty) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final n = await context.read<ShoppingViewModel>().addIngredients(missing);
                if (context.mounted) showSnack(context, n == 0 ? 'Already on your shopping list' : 'Added $n item(s) to shopping list');
              },
              icon: const Icon(Icons.add_shopping_cart),
              label: Text('Add ${missing.length} missing to shopping list'),
            ),
          ],
          const SectionHeader('Method'),
          ...recipe.steps.asMap().entries.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(radius: 14, child: Text('${e.key + 1}', style: const TextStyle(fontSize: 13))),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(e.value, style: t.textTheme.bodyLarge),
                    ),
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

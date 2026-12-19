import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/models/recipe.dart';
import '../../../viewmodels/pantry_view_model.dart';
import '../../../viewmodels/recipe_view_model.dart';
import '../../../viewmodels/sync_view_model.dart';
import '../../widgets/common.dart';
import '../../widgets/freshness_ring.dart';
import 'recipe_detail_screen.dart';
import 'recipe_form_screen.dart';

class RecipeListScreen extends StatelessWidget {
  const RecipeListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<RecipeViewModel>();
    final pantry = context.watch<PantryViewModel>().items;
    final list = vm.filtered;

    return Scaffold(
      appBar: AppBar(title: const Text('Recipes')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'recipe_fab',
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RecipeFormScreen())),
        icon: const Icon(Icons.add),
        label: const Text('New recipe'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: SearchField(hint: 'Search title, tag or ingredient…', initial: vm.query, onChanged: vm.setQuery),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: vm.favouritesOnly ? 'Show all' : 'Favourites only',
                  isSelected: vm.favouritesOnly,
                  onPressed: vm.toggleFavouritesOnly,
                  icon: const Icon(Icons.favorite_border),
                  selectedIcon: const Icon(Icons.favorite),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => context.read<SyncViewModel>().syncNow(),
              child: list.isEmpty
                  ? ListView(
                      children: [
                        const SizedBox(height: 60),
                        EmptyState(
                          icon: Icons.menu_book_outlined,
                          title: vm.items.isEmpty ? 'No recipes yet' : 'No matching recipes',
                          message: vm.items.isEmpty
                              ? 'Save your go-to meals and FreshKeep will tell you which ones use food that is about to expire.'
                              : null,
                        ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final r = list[i];
                        final missing = vm.missingIngredients(r, pantry).length;
                        final have = r.ingredients.length - missing;
                        return _RecipeCard(
                          recipe: r,
                          have: have,
                          onFavourite: () => vm.toggleFavourite(r),
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecipeDetailScreen(recipeId: r.id))),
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

class _RecipeCard extends StatelessWidget {
  const _RecipeCard({required this.recipe, required this.have, required this.onTap, required this.onFavourite});
  final Recipe recipe;
  final int have;
  final VoidCallback onTap;
  final VoidCallback onFavourite;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final total = recipe.ingredients.length;
    final ratio = total == 0 ? 0.0 : have / total;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Row(
            children: [
              FreshnessRing(
                value: ratio,
                size: 52,
                semanticsLabel: 'You have $have of $total ingredients',
                center: Text('$have/$total', style: t.textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(recipe.title, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.schedule, size: 14, color: t.colorScheme.onSurfaceVariant),
                        Text(' ${recipe.prepMinutes} min   ', style: t.textTheme.bodySmall),
                        Icon(Icons.people_outline, size: 14, color: t.colorScheme.onSurfaceVariant),
                        Text(' ${recipe.servings}', style: t.textTheme.bodySmall),
                      ],
                    ),
                    if (recipe.tags.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: recipe.tags
                            .take(3)
                            .map(
                              (tag) => Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(color: t.colorScheme.secondaryContainer, borderRadius: BorderRadius.circular(10)),
                                child: Text(tag, style: t.textTheme.labelSmall),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: recipe.favourite ? 'Remove from favourites' : 'Add to favourites',
                onPressed: onFavourite,
                icon: Icon(recipe.favourite ? Icons.favorite : Icons.favorite_border, color: recipe.favourite ? Colors.redAccent : null),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

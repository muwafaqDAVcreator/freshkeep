import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants.dart';
import '../../../core/date_helpers.dart';
import '../../../core/theme.dart';
import '../../../viewmodels/auth_view_model.dart';
import '../../../viewmodels/meal_plan_view_model.dart';
import '../../../viewmodels/pantry_view_model.dart';
import '../../../viewmodels/recipe_view_model.dart';
import '../../../viewmodels/shopping_view_model.dart';
import '../../../viewmodels/sync_view_model.dart';
import '../../widgets/common.dart';
import '../../widgets/freshness_ring.dart';
import '../../widgets/pantry_tile.dart';
import '../pantry/pantry_form_screen.dart';
import '../recipes/recipe_detail_screen.dart';
import '../settings/settings_screen.dart';

/// Summary screen combining data from several view models.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onNavigate});

  /// Switches the bottom-navigation tab (1 = pantry, 2 = recipes, 3 = planner, 4 = shopping).
  final ValueChanged<int> onNavigate;

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthViewModel>().user;
    final pantry = context.watch<PantryViewModel>();
    final recipes = context.watch<RecipeViewModel>();
    final shopping = context.watch<ShoppingViewModel>();
    final meals = context.watch<MealPlanViewModel>();
    final t = Theme.of(context);

    final urgent = [...pantry.expired, ...pantry.expiringSoon];
    final suggestions = recipes.suggestions(pantry.items).take(3).toList();
    final todayMeals = meals.mealsOn(DateHelpers.today());

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_greeting(), style: t.textTheme.bodyMedium?.copyWith(color: t.colorScheme.onSurfaceVariant)),
            Text(user?.name.split(' ').first ?? 'there', style: t.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
              child: Tooltip(
                message: 'Profile & settings',
                child: CircleAvatar(child: Text(user?.initials ?? '?')),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          final msg = await context.read<SyncViewModel>().syncNow();
          if (context.mounted) showSnack(context, msg);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            _HealthCard(pantry: pantry, onTap: () => onNavigate(1)),
            const SizedBox(height: 12),
            GridView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                mainAxisExtent: 108,
              ),
              children: [
                StatCard(
                  icon: Icons.timer_outlined,
                  value: '${pantry.expiringSoon.length}',
                  label: 'Use soon',
                  color: AppTheme.warning,
                  onTap: () => onNavigate(1),
                ),
                StatCard(
                  icon: Icons.delete_outline,
                  value: '${pantry.expired.length}',
                  label: 'Expired',
                  color: AppTheme.danger,
                  onTap: () => onNavigate(1),
                ),
                StatCard(
                  icon: Icons.shopping_cart_outlined,
                  value: '${shopping.toBuy.length}',
                  label: 'To buy',
                  onTap: () => onNavigate(4),
                ),
                StatCard(icon: Icons.restaurant, value: '${todayMeals.length}', label: 'Meals today', onTap: () => onNavigate(3)),
              ],
            ),
            SectionHeader(
              'Use it up',
              trailing: TextButton(onPressed: () => onNavigate(1), child: const Text('Pantry')),
            ),
            if (urgent.isEmpty)
              const _InfoCard(icon: Icons.check_circle_outline, text: 'Nothing is about to expire. Nice work!')
            else
              ...urgent
                  .take(4)
                  .map(
                    (i) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: PantryTile(
                        item: i,
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PantryFormScreen(item: i))),
                      ),
                    ),
                  ),
            SectionHeader(
              'Cook with what you have',
              trailing: TextButton(onPressed: () => onNavigate(2), child: const Text('Recipes')),
            ),
            if (suggestions.isEmpty)
              const _InfoCard(icon: Icons.menu_book_outlined, text: 'Add recipes and pantry items to get suggestions.')
            else
              ...suggestions.map(
                (s) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: FreshnessRing(
                        value: s.matchRatio,
                        size: 42,
                        center: Text('${(s.matchRatio * 100).round()}%', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                      ),
                      title: Text(s.recipe.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        s.usesExpiring.isEmpty
                            ? '${s.recipe.prepMinutes} min · you have ${(s.matchRatio * s.recipe.ingredients.length).round()}/${s.recipe.ingredients.length} ingredients'
                            : 'Uses ${s.usesExpiring.map((p) => p.name).join(', ')}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RecipeDetailScreen(recipeId: s.recipe.id))),
                    ),
                  ),
                ),
              ),
            SectionHeader(
              "Today's meals",
              trailing: TextButton(onPressed: () => onNavigate(3), child: const Text('Planner')),
            ),
            if (todayMeals.isEmpty)
              const _InfoCard(icon: Icons.calendar_today_outlined, text: 'No meals planned for today.')
            else
              Card(
                child: Column(
                  children: todayMeals
                      .map(
                        (m) =>
                            ListTile(leading: Icon(AppConstants.mealIcons[m.mealType]), title: Text(m.title), subtitle: Text(m.mealType)),
                      )
                      .toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HealthCard extends StatelessWidget {
  const _HealthCard({required this.pantry, required this.onTap});
  final PantryViewModel pantry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final score = pantry.healthScore;
    return Card(
      color: t.colorScheme.primaryContainer,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              FreshnessRing(
                value: score,
                size: 96,
                strokeWidth: 10,
                semanticsLabel: 'Pantry health ${(score * 100).round()} percent',
                center: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${(score * 100).round()}%', style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    Text('fresh', style: t.textTheme.labelSmall),
                  ],
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pantry health',
                      style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: t.colorScheme.onPrimaryContainer),
                    ),
                    const SizedBox(height: 6),
                    Text('${pantry.items.length} items tracked', style: TextStyle(color: t.colorScheme.onPrimaryContainer)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: AppConstants.pantryLocations
                          .map(
                            (l) => Chip(
                              visualDensity: VisualDensity.compact,
                              avatar: Icon(AppConstants.locationIcons[l], size: 16),
                              label: Text('${pantry.countAt(l)}'),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: Text(text),
    ),
  );
}

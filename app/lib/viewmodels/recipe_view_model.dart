import '../data/models/pantry_item.dart';
import '../data/models/recipe.dart';
import 'resource_view_model.dart';

/// A recipe ranked against what is currently in the pantry.
class RecipeSuggestion {
  RecipeSuggestion(this.recipe, this.matchRatio, this.usesExpiring);
  final Recipe recipe;

  /// Share of ingredients already at home (0..1).
  final double matchRatio;

  /// Pantry items that expire soon and that this recipe would use up.
  final List<PantryItem> usesExpiring;
}

class RecipeViewModel extends ResourceViewModel<Recipe> {
  RecipeViewModel(super.repo, super.changedResources);

  String _query = '';
  bool _favouritesOnly = false;

  String get query => _query;
  bool get favouritesOnly => _favouritesOnly;

  @override
  int compare(Recipe a, Recipe b) => a.title.toLowerCase().compareTo(b.title.toLowerCase());

  List<Recipe> get filtered => items.where((r) {
    if (_favouritesOnly && !r.favourite) return false;
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return r.title.toLowerCase().contains(q) ||
        r.tags.any((t) => t.toLowerCase().contains(q)) ||
        r.ingredients.any((i) => i.toLowerCase().contains(q));
  }).toList();

  void setQuery(String q) {
    _query = q.trim();
    notifyListeners();
  }

  void toggleFavouritesOnly() {
    _favouritesOnly = !_favouritesOnly;
    notifyListeners();
  }

  Future<Recipe> add({
    required String title,
    String description = '',
    required List<String> ingredients,
    required List<String> steps,
    required int prepMinutes,
    required int servings,
    List<String> tags = const [],
  }) async {
    final r = Recipe(
      id: uuid.v4(),
      title: title.trim(),
      description: description.trim(),
      ingredients: ingredients,
      steps: steps,
      prepMinutes: prepMinutes,
      servings: servings,
      tags: tags,
      updatedAt: nowMs(),
    );
    await create(r);
    return r;
  }

  Future<void> save(Recipe r) => update(r.copyWith(updatedAt: nowMs()));

  Future<void> toggleFavourite(Recipe r) => save(r.copyWith(favourite: !r.favourite));

  // ---------- Pantry matching (the "zero-waste" feature) ----------

  static String _norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[^a-z ]'), ' ').trim();

  /// True if [ingredient] (e.g. "2 large eggs") is covered by a pantry item (e.g. "Eggs").
  static bool matches(String ingredient, PantryItem p) {
    final ing = _norm(ingredient);
    final name = _norm(p.name);
    if (name.isEmpty) return false;
    if (ing.contains(name)) return true;
    // singular/plural tolerance: "tomato" vs "tomatoes"
    final stem = name.endsWith('es')
        ? name.substring(0, name.length - 2)
        : name.endsWith('s')
        ? name.substring(0, name.length - 1)
        : name;
    return stem.length >= 3 && ing.contains(stem);
  }

  /// For each ingredient, the pantry item that covers it (or null if missing).
  Map<String, PantryItem?> ingredientStatus(Recipe r, List<PantryItem> pantry) => {
    for (final ing in r.ingredients) ing: pantry.where((p) => !p.isExpired && matches(ing, p)).firstOrNull,
  };

  List<String> missingIngredients(Recipe r, List<PantryItem> pantry) =>
      ingredientStatus(r, pantry).entries.where((e) => e.value == null).map((e) => e.key).toList();

  /// Recipes ranked by how many soon-to-expire items they use, then by how
  /// many ingredients are already at home.
  List<RecipeSuggestion> suggestions(List<PantryItem> pantry) {
    final soon = pantry.where((p) => p.isExpiringSoon).toList();
    final list = items
        .map((r) {
          final status = ingredientStatus(r, pantry);
          final have = status.values.where((v) => v != null).length;
          final ratio = r.ingredients.isEmpty ? 0.0 : have / r.ingredients.length;
          final usesSoon = soon.where((p) => r.ingredients.any((i) => matches(i, p))).toList();
          return RecipeSuggestion(r, ratio, usesSoon);
        })
        .where((s) => s.matchRatio > 0)
        .toList();
    list.sort((a, b) {
      final c = b.usesExpiring.length.compareTo(a.usesExpiring.length);
      return c != 0 ? c : b.matchRatio.compareTo(a.matchRatio);
    });
    return list;
  }
}

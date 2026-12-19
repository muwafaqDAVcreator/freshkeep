import '../core/date_helpers.dart';
import '../data/models/shopping_item.dart';
import 'pantry_view_model.dart';
import 'resource_view_model.dart';

class ShoppingViewModel extends ResourceViewModel<ShoppingItem> {
  ShoppingViewModel(super.repo, super.changedResources);

  /// Unchecked items first, then alphabetical.
  @override
  int compare(ShoppingItem a, ShoppingItem b) {
    if (a.checked != b.checked) return a.checked ? 1 : -1;
    return a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }

  List<ShoppingItem> get toBuy => items.where((i) => !i.checked).toList();
  List<ShoppingItem> get bought => items.where((i) => i.checked).toList();

  Future<void> add({required String name, double quantity = 1, String unit = 'pcs', String category = 'Other'}) =>
      create(ShoppingItem(id: uuid.v4(), name: name.trim(), quantity: quantity, unit: unit, category: category, updatedAt: nowMs()));

  Future<void> save(ShoppingItem i) => update(i.copyWith(updatedAt: nowMs()));

  Future<void> toggle(ShoppingItem i) => save(i.copyWith(checked: !i.checked));

  Future<void> clearBought() async {
    for (final i in bought) {
      await repo.delete(i.id);
    }
    load();
  }

  /// Adds ingredients to the list, skipping ones already on it. Returns how many were added.
  Future<int> addIngredients(Iterable<String> ingredients) async {
    final existing = items.where((i) => !i.checked).map((i) => i.name.toLowerCase()).toSet();
    var added = 0;
    for (final ing in ingredients) {
      final name = ing.trim();
      if (name.isEmpty || existing.contains(name.toLowerCase())) continue;
      await repo.create(ShoppingItem(id: uuid.v4(), name: name, quantity: 1, unit: 'pcs', updatedAt: nowMs()));
      existing.add(name.toLowerCase());
      added++;
    }
    load();
    return added;
  }

  /// "Put away shopping": moves every bought item into the pantry with a default
  /// expiry date the user can adjust later. Returns how many items were moved.
  Future<int> moveBoughtToPantry(PantryViewModel pantry, {int defaultShelfLifeDays = 7}) async {
    final list = bought;
    for (final i in list) {
      await pantry.add(
        name: i.name,
        category: i.category,
        location: 'Pantry',
        quantity: i.quantity,
        unit: i.unit,
        expiryDate: DateHelpers.today().add(Duration(days: defaultShelfLifeDays)),
      );
      await repo.delete(i.id);
    }
    load();
    return list.length;
  }
}

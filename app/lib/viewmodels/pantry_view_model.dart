import '../core/constants.dart';
import '../data/models/pantry_item.dart';
import 'resource_view_model.dart';

class PantryViewModel extends ResourceViewModel<PantryItem> {
  PantryViewModel(super.repo, super.changedResources);

  String _query = '';
  String? _location; // null = all
  String? _category; // null = all

  String get query => _query;
  String? get location => _location;
  String? get category => _category;

  /// Soonest expiry first, so the most urgent food is always on top.
  @override
  int compare(PantryItem a, PantryItem b) => a.expiryDate.compareTo(b.expiryDate);

  List<PantryItem> get filtered => items.where((i) {
    if (_location != null && i.location != _location) return false;
    if (_category != null && i.category != _category) return false;
    if (_query.isNotEmpty) {
      final q = _query.toLowerCase();
      return i.name.toLowerCase().contains(q) || i.notes.toLowerCase().contains(q) || i.category.toLowerCase().contains(q);
    }
    return true;
  }).toList();

  List<PantryItem> get expired => items.where((i) => i.isExpired).toList();
  List<PantryItem> get expiringSoon => items.where((i) => i.isExpiringSoon).toList();
  List<PantryItem> get fresh => items.where((i) => i.daysLeft > AppConstants.expiringSoonDays).toList();

  int countAt(String location) => items.where((i) => i.location == location).length;

  /// Share of items that are not expired, 0..1. Shown on the dashboard ring.
  double get healthScore => items.isEmpty ? 1 : (items.length - expired.length) / items.length;

  void setQuery(String q) {
    _query = q.trim();
    notifyListeners();
  }

  void setLocation(String? l) {
    _location = l;
    notifyListeners();
  }

  void setCategory(String? c) {
    _category = c;
    notifyListeners();
  }

  Future<PantryItem> add({
    required String name,
    required String category,
    required String location,
    required double quantity,
    required String unit,
    required DateTime expiryDate,
    String notes = '',
  }) async {
    final item = PantryItem(
      id: uuid.v4(),
      name: name.trim(),
      category: category,
      location: location,
      quantity: quantity,
      unit: unit,
      expiryDate: expiryDate,
      notes: notes.trim(),
      updatedAt: nowMs(),
    );
    await create(item);
    return item;
  }

  Future<void> save(PantryItem item) => update(item.copyWith(updatedAt: nowMs()));

  /// Uses part of an item. Returns true if the item is finished (and removed).
  Future<bool> consume(PantryItem item, double amount) async {
    final left = item.quantity - amount;
    if (left <= 0.0001) {
      await delete(item.id);
      return true;
    }
    await save(item.copyWith(quantity: double.parse(left.toStringAsFixed(2))));
    return false;
  }
}

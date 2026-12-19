import '../../core/date_helpers.dart';
import 'entity.dart';

/// A food item stored at home, with an expiry date.
class PantryItem implements Entity {
  PantryItem({
    required this.id,
    required this.name,
    required this.category,
    required this.location,
    required this.quantity,
    required this.unit,
    required this.expiryDate,
    this.notes = '',
    required this.updatedAt,
  });

  @override
  final String id;
  final String name;
  final String category;
  final String location;
  final double quantity;
  final String unit;
  final DateTime expiryDate;
  final String notes;
  @override
  final int updatedAt;

  int get daysLeft => DateHelpers.daysUntil(expiryDate);
  bool get isExpired => daysLeft < 0;
  bool get isExpiringSoon => daysLeft >= 0 && daysLeft <= 3;

  /// 1.0 = plenty of time left (7+ days), 0.0 = expired. Drives the FreshnessRing.
  double get freshness => (daysLeft / 7).clamp(0.0, 1.0);

  String get quantityLabel {
    final q = quantity == quantity.roundToDouble() ? quantity.toInt().toString() : quantity.toStringAsFixed(1);
    return '$q $unit';
  }

  PantryItem copyWith({
    String? name,
    String? category,
    String? location,
    double? quantity,
    String? unit,
    DateTime? expiryDate,
    String? notes,
    int? updatedAt,
  }) => PantryItem(
    id: id,
    name: name ?? this.name,
    category: category ?? this.category,
    location: location ?? this.location,
    quantity: quantity ?? this.quantity,
    unit: unit ?? this.unit,
    expiryDate: expiryDate ?? this.expiryDate,
    notes: notes ?? this.notes,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  factory PantryItem.fromJson(Map<String, dynamic> j) => PantryItem(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    category: j['category'] as String? ?? 'Other',
    location: j['location'] as String? ?? 'Pantry',
    quantity: toDouble(j['quantity'], 1),
    unit: j['unit'] as String? ?? 'pcs',
    expiryDate: DateHelpers.parse(j['expiryDate'] as String),
    notes: j['notes'] as String? ?? '',
    updatedAt: toInt(j['updatedAt']),
  );

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'location': location,
    'quantity': quantity,
    'unit': unit,
    'expiryDate': DateHelpers.toIso(expiryDate),
    'notes': notes,
    'updatedAt': updatedAt,
  };
}

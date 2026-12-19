import 'entity.dart';

class ShoppingItem implements Entity {
  ShoppingItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unit,
    this.category = 'Other',
    this.checked = false,
    required this.updatedAt,
  });

  @override
  final String id;
  final String name;
  final double quantity;
  final String unit;
  final String category;
  final bool checked;
  @override
  final int updatedAt;

  String get quantityLabel {
    final q = quantity == quantity.roundToDouble() ? quantity.toInt().toString() : quantity.toStringAsFixed(1);
    return '$q $unit';
  }

  ShoppingItem copyWith({String? name, double? quantity, String? unit, String? category, bool? checked, int? updatedAt}) => ShoppingItem(
    id: id,
    name: name ?? this.name,
    quantity: quantity ?? this.quantity,
    unit: unit ?? this.unit,
    category: category ?? this.category,
    checked: checked ?? this.checked,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  factory ShoppingItem.fromJson(Map<String, dynamic> j) => ShoppingItem(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    quantity: toDouble(j['quantity'], 1),
    unit: j['unit'] as String? ?? 'pcs',
    category: j['category'] as String? ?? 'Other',
    checked: j['checked'] == true,
    updatedAt: toInt(j['updatedAt']),
  );

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'quantity': quantity,
    'unit': unit,
    'category': category,
    'checked': checked,
    'updatedAt': updatedAt,
  };
}

import '../../core/date_helpers.dart';
import 'entity.dart';

/// One planned meal on a given day, optionally linked to a saved recipe.
class MealPlan implements Entity {
  MealPlan({
    required this.id,
    required this.date,
    required this.mealType,
    required this.title,
    this.recipeId,
    this.notes = '',
    required this.updatedAt,
  });

  @override
  final String id;
  final DateTime date;
  final String mealType;
  final String title;
  final String? recipeId;
  final String notes;
  @override
  final int updatedAt;

  MealPlan copyWith({
    DateTime? date,
    String? mealType,
    String? title,
    String? recipeId,
    bool clearRecipe = false,
    String? notes,
    int? updatedAt,
  }) => MealPlan(
    id: id,
    date: date ?? this.date,
    mealType: mealType ?? this.mealType,
    title: title ?? this.title,
    recipeId: clearRecipe ? null : (recipeId ?? this.recipeId),
    notes: notes ?? this.notes,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  factory MealPlan.fromJson(Map<String, dynamic> j) => MealPlan(
    id: j['id'] as String,
    date: DateHelpers.parse(j['date'] as String),
    mealType: j['mealType'] as String? ?? 'Dinner',
    title: j['title'] as String? ?? '',
    recipeId: j['recipeId'] as String?,
    notes: j['notes'] as String? ?? '',
    updatedAt: toInt(j['updatedAt']),
  );

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'date': DateHelpers.toIso(date),
    'mealType': mealType,
    'title': title,
    'recipeId': recipeId,
    'notes': notes,
    'updatedAt': updatedAt,
  };
}

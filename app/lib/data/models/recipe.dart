import 'entity.dart';

class Recipe implements Entity {
  Recipe({
    required this.id,
    required this.title,
    this.description = '',
    required this.ingredients,
    required this.steps,
    required this.prepMinutes,
    required this.servings,
    this.tags = const [],
    this.favourite = false,
    required this.updatedAt,
  });

  @override
  final String id;
  final String title;
  final String description;
  final List<String> ingredients;
  final List<String> steps;
  final int prepMinutes;
  final int servings;
  final List<String> tags;
  final bool favourite;
  @override
  final int updatedAt;

  Recipe copyWith({
    String? title,
    String? description,
    List<String>? ingredients,
    List<String>? steps,
    int? prepMinutes,
    int? servings,
    List<String>? tags,
    bool? favourite,
    int? updatedAt,
  }) => Recipe(
    id: id,
    title: title ?? this.title,
    description: description ?? this.description,
    ingredients: ingredients ?? this.ingredients,
    steps: steps ?? this.steps,
    prepMinutes: prepMinutes ?? this.prepMinutes,
    servings: servings ?? this.servings,
    tags: tags ?? this.tags,
    favourite: favourite ?? this.favourite,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  factory Recipe.fromJson(Map<String, dynamic> j) => Recipe(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    description: j['description'] as String? ?? '',
    ingredients: toStringList(j['ingredients']),
    steps: toStringList(j['steps']),
    prepMinutes: toInt(j['prepMinutes'], 10),
    servings: toInt(j['servings'], 1),
    tags: toStringList(j['tags']),
    favourite: j['favourite'] == true,
    updatedAt: toInt(j['updatedAt']),
  );

  @override
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'ingredients': ingredients,
    'steps': steps,
    'prepMinutes': prepMinutes,
    'servings': servings,
    'tags': tags,
    'favourite': favourite,
    'updatedAt': updatedAt,
  };
}

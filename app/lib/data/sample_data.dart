import '../core/date_helpers.dart';
import '../viewmodels/meal_plan_view_model.dart';
import '../viewmodels/pantry_view_model.dart';
import '../viewmodels/recipe_view_model.dart';
import '../viewmodels/shopping_view_model.dart';

/// Demo content so a fresh account has something to show (Settings > Load sample data).
/// Goes through the normal view models, so it is saved offline and synced like user data.
Future<void> loadSampleData({
  required PantryViewModel pantry,
  required RecipeViewModel recipes,
  required ShoppingViewModel shopping,
  required MealPlanViewModel meals,
}) async {
  final today = DateHelpers.today();
  DateTime inDays(int d) => today.add(Duration(days: d));

  final p = [
    ('Milk', 'Dairy', 'Fridge', 1.0, 'L', 2),
    ('Eggs', 'Dairy', 'Fridge', 6.0, 'pcs', 5),
    ('Spinach', 'Fruit & Veg', 'Fridge', 200.0, 'g', 1),
    ('Tomatoes', 'Fruit & Veg', 'Fridge', 4.0, 'pcs', 3),
    ('Chicken breast', 'Meat & Fish', 'Fridge', 500.0, 'g', 0),
    ('Bread', 'Bakery', 'Pantry', 1.0, 'pack', -1),
    ('Rice', 'Grains', 'Pantry', 2.0, 'kg', 240),
    ('Cheddar cheese', 'Dairy', 'Fridge', 250.0, 'g', 12),
    ('Frozen peas', 'Fruit & Veg', 'Freezer', 1.0, 'pack', 90),
    ('Bananas', 'Fruit & Veg', 'Pantry', 5.0, 'pcs', 2),
  ];
  for (final (name, cat, loc, qty, unit, days) in p) {
    await pantry.add(name: name, category: cat, location: loc, quantity: qty, unit: unit, expiryDate: inDays(days));
  }

  final omelette = await recipes.add(
    title: 'Spinach & Cheese Omelette',
    description: 'A 10-minute breakfast that rescues wilting spinach.',
    ingredients: ['3 eggs', 'Handful of spinach', '30 g cheddar cheese', 'Splash of milk', 'Salt and pepper'],
    steps: ['Whisk eggs with milk, salt and pepper.', 'Wilt spinach in a hot pan.', 'Pour in eggs, add cheese, fold and serve.'],
    prepMinutes: 10,
    servings: 1,
    tags: ['breakfast', 'vegetarian', 'quick'],
  );
  final friedRice = await recipes.add(
    title: 'Chicken Fried Rice',
    description: 'Great for leftover rice and the last of the vegetables.',
    ingredients: ['250 g chicken breast', '2 cups cooked rice', '1 cup frozen peas', '2 eggs', 'Soy sauce'],
    steps: ['Dice and fry the chicken.', 'Add peas and rice, stir fry 5 minutes.', 'Push aside, scramble eggs, mix in soy sauce.'],
    prepMinutes: 25,
    servings: 3,
    tags: ['dinner', 'leftovers'],
  );
  await recipes.add(
    title: 'Banana Bread French Toast',
    description: 'Turns stale bread and spotty bananas into dessert.',
    ingredients: ['4 slices bread', '2 bananas', '2 eggs', '100 ml milk', 'Cinnamon'],
    steps: ['Mash one banana with eggs, milk and cinnamon.', 'Soak bread and fry until golden.', 'Top with sliced banana.'],
    prepMinutes: 15,
    servings: 2,
    tags: ['breakfast', 'sweet', 'zero-waste'],
  );
  await recipes.add(
    title: 'Tomato Basil Soup',
    ingredients: ['6 tomatoes', '1 onion', '2 garlic cloves', '500 ml stock', 'Fresh basil'],
    steps: ['Soften onion and garlic.', 'Add chopped tomatoes and stock, simmer 20 min.', 'Blend with basil.'],
    prepMinutes: 35,
    servings: 4,
    tags: ['lunch', 'vegan'],
  );

  await meals.add(date: today, mealType: 'Breakfast', title: omelette.title, recipeId: omelette.id);
  await meals.add(date: today, mealType: 'Dinner', title: friedRice.title, recipeId: friedRice.id);
  await meals.add(date: inDays(1), mealType: 'Lunch', title: 'Leftover fried rice');

  for (final n in ['Onion', 'Garlic', 'Soy sauce', 'Fresh basil']) {
    await shopping.add(name: n, category: n == 'Soy sauce' ? 'Spices' : 'Fruit & Veg');
  }
}

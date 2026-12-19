import 'package:flutter_test/flutter_test.dart';
import 'package:freshkeep/core/date_helpers.dart';
import 'package:freshkeep/core/validators.dart';
import 'package:freshkeep/data/models/pantry_item.dart';
import 'package:freshkeep/data/models/recipe.dart';
import 'package:freshkeep/viewmodels/recipe_view_model.dart';

PantryItem item(String name, int daysLeft) => PantryItem(
  id: name,
  name: name,
  category: 'Other',
  location: 'Fridge',
  quantity: 1,
  unit: 'pcs',
  expiryDate: DateHelpers.today().add(Duration(days: daysLeft)),
  updatedAt: 1,
);

void main() {
  group('Validators', () {
    test('TC-VAL-01 email', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('abc'), isNotNull);
      expect(Validators.email('a@b.co'), isNull);
    });
    test('TC-VAL-02 password and confirmation', () {
      expect(Validators.password('123'), isNotNull);
      expect(Validators.password('123456'), isNull);
      expect(Validators.confirmPassword(() => 'abcdef')('abcdeg'), 'Passwords do not match');
    });
    test('TC-VAL-03 numbers and URL', () {
      expect(Validators.positiveNumber('-1'), isNotNull);
      expect(Validators.positiveNumber('x'), isNotNull);
      expect(Validators.intInRange('0', 1, 10), isNotNull);
      expect(Validators.url('ftp://x'), isNotNull);
      expect(Validators.url('http://10.0.2.2:3000'), isNull);
    });
  });

  group('Pantry expiry', () {
    test('TC-EXP-01 freshness and status', () {
      expect(item('a', -1).isExpired, isTrue);
      expect(item('b', 2).isExpiringSoon, isTrue);
      expect(item('c', 10).freshness, 1.0);
      expect(item('d', -3).freshness, 0.0);
      expect(DateHelpers.expiryLabel(0), 'Expires today');
    });
  });

  group('Recipe matching', () {
    final recipe = Recipe(
      id: 'r',
      title: 'Omelette',
      ingredients: ['3 eggs', '1 tomato', '50 g cheese'],
      steps: ['cook'],
      prepMinutes: 5,
      servings: 1,
      updatedAt: 1,
    );

    test('TC-MATCH-01 plural/singular ingredient matching', () {
      expect(RecipeViewModel.matches('3 eggs', item('Eggs', 5)), isTrue);
      expect(RecipeViewModel.matches('1 tomato', item('Tomatoes', 5)), isTrue);
      expect(RecipeViewModel.matches('50 g cheese', item('Milk', 5)), isFalse);
    });

    test('TC-MATCH-02 missing ingredients ignore expired food', () {
      final pantry = [item('Eggs', 5), item('Cheese', -2)];
      final status = {
        for (final ing in recipe.ingredients) ing: pantry.where((p) => !p.isExpired && RecipeViewModel.matches(ing, p)).isNotEmpty,
      };
      expect(status, {'3 eggs': true, '1 tomato': false, '50 g cheese': false});
    });
  });
}

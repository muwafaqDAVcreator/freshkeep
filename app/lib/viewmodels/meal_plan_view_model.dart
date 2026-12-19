import '../core/constants.dart';
import '../core/date_helpers.dart';
import '../data/models/meal_plan.dart';
import 'resource_view_model.dart';

class MealPlanViewModel extends ResourceViewModel<MealPlan> {
  MealPlanViewModel(super.repo, super.changedResources);

  DateTime _selectedDay = DateHelpers.today();
  DateTime get selectedDay => _selectedDay;
  DateTime get weekStart => DateHelpers.startOfWeek(_selectedDay);
  List<DateTime> get weekDays => List.generate(7, (i) => weekStart.add(Duration(days: i)));

  @override
  int compare(MealPlan a, MealPlan b) {
    final d = a.date.compareTo(b.date);
    if (d != 0) return d;
    return AppConstants.mealTypes.indexOf(a.mealType).compareTo(AppConstants.mealTypes.indexOf(b.mealType));
  }

  List<MealPlan> mealsOn(DateTime day) => items.where((m) => DateHelpers.sameDay(m.date, day)).toList();
  List<MealPlan> get selectedMeals => mealsOn(_selectedDay);
  List<MealPlan> get weekMeals {
    final end = weekStart.add(const Duration(days: 7));
    return items.where((m) => !m.date.isBefore(weekStart) && m.date.isBefore(end)).toList();
  }

  int countOn(DateTime day) => mealsOn(day).length;

  void selectDay(DateTime d) {
    _selectedDay = DateHelpers.dateOnly(d);
    notifyListeners();
  }

  void shiftWeek(int weeks) => selectDay(_selectedDay.add(Duration(days: 7 * weeks)));

  Future<void> add({required DateTime date, required String mealType, required String title, String? recipeId, String notes = ''}) =>
      create(
        MealPlan(
          id: uuid.v4(),
          date: DateHelpers.dateOnly(date),
          mealType: mealType,
          title: title.trim(),
          recipeId: recipeId,
          notes: notes.trim(),
          updatedAt: nowMs(),
        ),
      );

  Future<void> save(MealPlan m) => update(m.copyWith(updatedAt: nowMs()));
}

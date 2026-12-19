import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants.dart';
import '../../../core/date_helpers.dart';
import '../../../core/validators.dart';
import '../../../data/models/meal_plan.dart';
import '../../../data/models/recipe.dart';
import '../../../viewmodels/meal_plan_view_model.dart';
import '../../../viewmodels/recipe_view_model.dart';
import '../../widgets/common.dart';
import '../../widgets/form_fields.dart';

class MealFormScreen extends StatefulWidget {
  const MealFormScreen({super.key, this.meal, this.initialDate, this.preselectedRecipe});
  final MealPlan? meal;
  final DateTime? initialDate;
  final Recipe? preselectedRecipe;

  @override
  State<MealFormScreen> createState() => _MealFormScreenState();
}

class _MealFormScreenState extends State<MealFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.meal?.title ?? widget.preselectedRecipe?.title);
  late final _notes = TextEditingController(text: widget.meal?.notes);
  late DateTime _date = widget.meal?.date ?? widget.initialDate ?? DateHelpers.today();
  late String _type = widget.meal?.mealType ?? 'Dinner';
  late String? _recipeId = widget.meal?.recipeId ?? widget.preselectedRecipe?.id;
  bool _saving = false;

  bool get _editing => widget.meal != null;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final vm = context.read<MealPlanViewModel>();
    if (_editing) {
      await vm.save(
        widget.meal!.copyWith(
          date: _date,
          mealType: _type,
          title: _title.text.trim(),
          recipeId: _recipeId,
          clearRecipe: _recipeId == null,
          notes: _notes.text.trim(),
        ),
      );
    } else {
      await vm.add(date: _date, mealType: _type, title: _title.text, recipeId: _recipeId, notes: _notes.text);
      vm.selectDay(_date);
    }
    if (!mounted) return;
    showSnack(context, _editing ? 'Meal updated' : 'Meal planned for ${DateHelpers.pretty(_date)}');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final recipes = context.watch<RecipeViewModel>().items;
    final validRecipe = recipes.any((r) => r.id == _recipeId) ? _recipeId : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Edit meal' : 'Plan a meal'),
        actions: [
          if (_editing)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final ok = await confirmDialog(context, title: 'Remove meal?', message: 'Remove "${widget.meal!.title}" from your plan?');
                if (!ok || !context.mounted) return;
                await context.read<MealPlanViewModel>().delete(widget.meal!.id);
                if (context.mounted) Navigator.pop(context);
              },
            ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            DatePickerField(
              label: 'Date',
              initialValue: _date,
              firstDate: DateTime.now().subtract(const Duration(days: 365)),
              lastDate: DateTime.now().add(const Duration(days: 365)),
              onChanged: (d) => _date = d,
            ),
            const SizedBox(height: 20),
            ChoiceChipsField<String>(
              label: 'Meal',
              options: AppConstants.mealTypes,
              selected: _type,
              iconOf: (m) => AppConstants.mealIcons[m],
              onSelected: (v) => setState(() => _type = v ?? _type),
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<String?>(
              initialValue: validRecipe,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Linked recipe (optional)', prefixIcon: Icon(Icons.menu_book_outlined)),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('No recipe')),
                ...recipes.map(
                  (r) => DropdownMenuItem<String?>(
                    value: r.id,
                    child: Text(r.title, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              onChanged: (id) => setState(() {
                _recipeId = id;
                if (id != null) _title.text = recipes.firstWhere((r) => r.id == id).title;
              }),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'What are you eating?', prefixIcon: Icon(Icons.restaurant)),
              validator: (v) => Validators.required(v, field: 'Title'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notes,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Notes (optional)', hintText: 'e.g. double portion for lunch tomorrow'),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(_editing ? 'Save changes' : 'Add to plan'),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/validators.dart';
import '../../../data/models/recipe.dart';
import '../../../viewmodels/recipe_view_model.dart';
import '../../widgets/common.dart';
import '../../widgets/form_fields.dart';

class RecipeFormScreen extends StatefulWidget {
  const RecipeFormScreen({super.key, this.recipe});
  final Recipe? recipe;

  @override
  State<RecipeFormScreen> createState() => _RecipeFormScreenState();
}

class _RecipeFormScreenState extends State<RecipeFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.recipe?.title);
  late final _desc = TextEditingController(text: widget.recipe?.description);
  late final _minutes = TextEditingController(text: '${widget.recipe?.prepMinutes ?? 20}');
  late final _servings = TextEditingController(text: '${widget.recipe?.servings ?? 2}');
  late final _tags = TextEditingController(text: widget.recipe?.tags.join(', '));
  late List<String> _ingredients = List.of(widget.recipe?.ingredients ?? const []);
  late List<String> _steps = List.of(widget.recipe?.steps ?? const []);
  bool _saving = false;

  bool get _editing => widget.recipe != null;

  @override
  void dispose() {
    for (final c in [_title, _desc, _minutes, _servings, _tags]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> _parseTags() => _tags.text.split(',').map((s) => s.trim().toLowerCase()).where((s) => s.isNotEmpty).toSet().toList();

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final vm = context.read<RecipeViewModel>();
    final minutes = int.parse(_minutes.text.trim());
    final servings = int.parse(_servings.text.trim());
    if (_editing) {
      await vm.save(
        widget.recipe!.copyWith(
          title: _title.text.trim(),
          description: _desc.text.trim(),
          ingredients: _ingredients,
          steps: _steps,
          prepMinutes: minutes,
          servings: servings,
          tags: _parseTags(),
        ),
      );
    } else {
      await vm.add(
        title: _title.text,
        description: _desc.text,
        ingredients: _ingredients,
        steps: _steps,
        prepMinutes: minutes,
        servings: servings,
        tags: _parseTags(),
      );
    }
    if (!mounted) return;
    showSnack(context, _editing ? 'Recipe updated' : 'Recipe saved');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_editing ? 'Edit recipe' : 'New recipe')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Recipe title', prefixIcon: Icon(Icons.restaurant_menu)),
              validator: (v) => (v == null || v.trim().length < 2)
                  ? 'Title must be at least 2 characters'
                  : (v.trim().length > 100 ? 'Title is too long' : null),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _desc,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Short description (optional)'),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _minutes,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Prep time', suffixText: 'min', prefixIcon: Icon(Icons.schedule)),
                    validator: (v) => Validators.intInRange(v, 1, 1440, field: 'Prep time'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _servings,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Servings', prefixIcon: Icon(Icons.people_outline)),
                    validator: (v) => Validators.intInRange(v, 1, 100, field: 'Servings'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _tags,
              decoration: const InputDecoration(
                labelText: 'Tags',
                hintText: 'breakfast, vegan, quick',
                prefixIcon: Icon(Icons.sell_outlined),
              ),
            ),
            const SizedBox(height: 20),
            DynamicListField(label: 'Ingredients', itemHint: 'ingredient', initialValue: _ingredients, onChanged: (v) => _ingredients = v),
            const SizedBox(height: 12),
            DynamicListField(label: 'Steps', itemHint: 'step', numbered: true, initialValue: _steps, onChanged: (v) => _steps = v),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(_editing ? 'Save changes' : 'Save recipe'),
            ),
          ],
        ),
      ),
    );
  }
}

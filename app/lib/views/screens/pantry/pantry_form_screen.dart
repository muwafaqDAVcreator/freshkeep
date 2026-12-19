import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants.dart';
import '../../../core/date_helpers.dart';
import '../../../core/validators.dart';
import '../../../data/models/pantry_item.dart';
import '../../../viewmodels/pantry_view_model.dart';
import '../../../viewmodels/shopping_view_model.dart';
import '../../widgets/common.dart';
import '../../widgets/form_fields.dart';

/// CREATE + UPDATE (+ DELETE when editing) for a pantry item, with validation.
class PantryFormScreen extends StatefulWidget {
  const PantryFormScreen({super.key, this.item});
  final PantryItem? item;

  @override
  State<PantryFormScreen> createState() => _PantryFormScreenState();
}

class _PantryFormScreenState extends State<PantryFormScreen> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.item?.name);
  late final _notes = TextEditingController(text: widget.item?.notes);
  late String _category = widget.item?.category ?? 'Other';
  late String _location = widget.item?.location ?? 'Fridge';
  late double _quantity = widget.item?.quantity ?? 1;
  late String _unit = widget.item?.unit ?? 'pcs';
  late DateTime _expiry = widget.item?.expiryDate ?? DateHelpers.today().add(const Duration(days: 7));
  int _dateFieldKey = 0;
  bool _saving = false;

  bool get _editing => widget.item != null;

  @override
  void dispose() {
    _name.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final vm = context.read<PantryViewModel>();
    if (_editing) {
      await vm.save(
        widget.item!.copyWith(
          name: _name.text.trim(),
          category: _category,
          location: _location,
          quantity: _quantity,
          unit: _unit,
          expiryDate: _expiry,
          notes: _notes.text.trim(),
        ),
      );
    } else {
      await vm.add(
        name: _name.text,
        category: _category,
        location: _location,
        quantity: _quantity,
        unit: _unit,
        expiryDate: _expiry,
        notes: _notes.text,
      );
    }
    if (!mounted) return;
    showSnack(context, _editing ? 'Item updated' : '${_name.text.trim()} added to pantry');
    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final ok = await confirmDialog(context, title: 'Delete item?', message: 'Remove "${widget.item!.name}" from your pantry?');
    if (!ok || !mounted) return;
    await context.read<PantryViewModel>().delete(widget.item!.id);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _addToShopping() async {
    final added = await context.read<ShoppingViewModel>().addIngredients([widget.item!.name]);
    if (mounted) showSnack(context, added > 0 ? 'Added to shopping list' : 'Already on your shopping list');
  }

  void _quickExpiry(int days) => setState(() {
    _expiry = DateHelpers.today().add(Duration(days: days));
    _dateFieldKey++; // rebuild the date field with the new initial value
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Edit item' : 'Add to pantry'),
        actions: [
          if (_editing) ...[
            IconButton(tooltip: 'Add to shopping list', onPressed: _addToShopping, icon: const Icon(Icons.add_shopping_cart)),
            IconButton(tooltip: 'Delete', onPressed: _delete, icon: const Icon(Icons.delete_outline)),
          ],
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            TextFormField(
              key: const Key('pantry_name'),
              controller: _name,
              autofocus: !_editing,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Item name',
                hintText: 'e.g. Greek yoghurt',
                prefixIcon: Icon(Icons.edit_outlined),
              ),
              validator: (v) => Validators.required(v, field: 'Name') ?? (v!.trim().length > 80 ? 'Keep it under 80 characters' : null),
            ),
            const SizedBox(height: 20),
            ChoiceChipsField<String>(
              label: 'Stored in',
              options: AppConstants.pantryLocations,
              selected: _location,
              iconOf: (l) => AppConstants.locationIcons[l],
              onSelected: (v) => setState(() => _location = v ?? _location),
            ),
            const SizedBox(height: 20),
            ChoiceChipsField<String>(
              label: 'Category',
              options: AppConstants.pantryCategories,
              selected: _category,
              iconOf: (c) => AppConstants.categoryIcons[c],
              onSelected: (v) => setState(() => _category = v ?? _category),
            ),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: QuantityStepperField(
                    label: 'Quantity',
                    initialValue: _quantity,
                    step: _unit == 'g' || _unit == 'ml' ? 50 : 1,
                    onChanged: (v) => _quantity = v,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: AppConstants.units.contains(_unit) ? _unit : 'pcs',
                    decoration: const InputDecoration(labelText: 'Unit'),
                    items: AppConstants.units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                    onChanged: (v) => setState(() => _unit = v ?? _unit),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            DatePickerField(
              key: ValueKey('expiry_$_dateFieldKey'),
              label: 'Expiry date',
              initialValue: _expiry,
              onChanged: (d) => _expiry = d,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final (label, days) in [('3 days', 3), ('1 week', 7), ('2 weeks', 14), ('1 month', 30), ('6 months', 180)])
                  ActionChip(label: Text(label), onPressed: () => _quickExpiry(days)),
              ],
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _notes,
              maxLines: 3,
              maxLength: 200,
              decoration: const InputDecoration(labelText: 'Notes (optional)', alignLabelWithHint: true),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('pantry_save'),
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.check),
              label: Text(_editing ? 'Save changes' : 'Add item'),
            ),
          ],
        ),
      ),
    );
  }
}

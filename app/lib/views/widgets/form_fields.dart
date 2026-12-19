import 'package:flutter/material.dart';

import '../../core/date_helpers.dart';

/// CUSTOM COMPONENT: a quantity input with -/+ buttons that plugs into a
/// [Form] (it is a real [FormField], so it validates and saves like a TextFormField).
class QuantityStepperField extends FormField<double> {
  QuantityStepperField({
    super.key,
    required double initialValue,
    required ValueChanged<double> onChanged,
    double step = 1,
    double min = 0,
    double max = 9999,
    String? label,
  }) : super(
         initialValue: initialValue,
         validator: (v) => (v == null || v <= min) ? 'Quantity must be greater than ${_fmt(min)}' : (v > max ? 'Too large' : null),
         builder: (state) {
           final t = Theme.of(state.context);
           void set(double v) {
             final clamped = double.parse(v.clamp(min, max).toStringAsFixed(2));
             state.didChange(clamped);
             onChanged(clamped);
           }

           final v = state.value ?? initialValue;
           return InputDecorator(
             decoration: InputDecoration(
               labelText: label,
               errorText: state.errorText,
               contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
             ),
             child: Row(
               children: [
                 IconButton.filledTonal(
                   tooltip: 'Decrease',
                   onPressed: v - step < min ? null : () => set(v - step),
                   icon: const Icon(Icons.remove),
                 ),
                 Expanded(
                   child: Text(
                     _fmt(v),
                     textAlign: TextAlign.center,
                     style: t.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                   ),
                 ),
                 IconButton.filledTonal(
                   tooltip: 'Increase',
                   onPressed: v + step > max ? null : () => set(v + step),
                   icon: const Icon(Icons.add),
                 ),
               ],
             ),
           );
         },
       );

  static String _fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}

/// CUSTOM COMPONENT: generic single-choice chip selector, optionally with icons.
class ChoiceChipsField<T> extends StatelessWidget {
  const ChoiceChipsField({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
    this.labelOf,
    this.iconOf,
    this.label,
    this.allowNone = false,
    this.noneLabel = 'All',
  });

  final List<T> options;
  final T? selected;
  final ValueChanged<T?> onSelected;
  final String Function(T)? labelOf;
  final IconData? Function(T)? iconOf;
  final String? label;
  final bool allowNone;
  final String noneLabel;

  @override
  Widget build(BuildContext context) {
    Widget chip(T? value, String text, IconData? icon) => ChoiceChip(
      label: Text(text),
      avatar: icon == null ? null : Icon(icon, size: 18),
      selected: selected == value,
      showCheckmark: false,
      onSelected: (_) => onSelected(value),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6, left: 4),
            child: Text(label!, style: Theme.of(context).textTheme.labelLarge),
          ),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            if (allowNone) chip(null, noneLabel, null),
            for (final o in options) chip(o, labelOf?.call(o) ?? '$o', iconOf?.call(o)),
          ],
        ),
      ],
    );
  }
}

/// CUSTOM COMPONENT: date picker field that works inside a [Form].
class DatePickerField extends FormField<DateTime> {
  DatePickerField({
    super.key,
    required DateTime initialValue,
    required ValueChanged<DateTime> onChanged,
    required String label,
    DateTime? firstDate,
    DateTime? lastDate,
    super.validator,
  }) : super(
         initialValue: initialValue,
         builder: (state) {
           final v = state.value ?? initialValue;
           final days = DateHelpers.daysUntil(v);
           return InkWell(
             borderRadius: BorderRadius.circular(14),
             onTap: () async {
               final picked = await showDatePicker(
                 context: state.context,
                 initialDate: v,
                 firstDate: firstDate ?? DateTime(2000),
                 lastDate: lastDate ?? DateTime(2100),
               );
               if (picked != null) {
                 state.didChange(picked);
                 onChanged(picked);
               }
             },
             child: InputDecorator(
               decoration: InputDecoration(
                 labelText: label,
                 errorText: state.errorText,
                 prefixIcon: const Icon(Icons.event_outlined),
                 suffixText: days == 0 ? 'today' : (days > 0 ? 'in $days d' : '${-days} d ago'),
               ),
               child: Text(DateHelpers.pretty(v)),
             ),
           );
         },
       );
}

/// CUSTOM COMPONENT: editable list of text lines (recipe ingredients / steps)
/// with add, remove and validation (at least one non-empty line).
class DynamicListField extends FormField<List<String>> {
  DynamicListField({
    super.key,
    required List<String> initialValue,
    required ValueChanged<List<String>> onChanged,
    required String label,
    required String itemHint,
    bool numbered = false,
  }) : super(
         initialValue: initialValue.isEmpty ? [''] : initialValue,
         validator: (v) => (v == null || v.every((s) => s.trim().isEmpty)) ? 'Add at least one $itemHint' : null,
         builder: (state) => _DynamicListBody(state: state, label: label, itemHint: itemHint, numbered: numbered, onChanged: onChanged),
       );
}

class _DynamicListBody extends StatefulWidget {
  const _DynamicListBody({
    required this.state,
    required this.label,
    required this.itemHint,
    required this.numbered,
    required this.onChanged,
  });

  final FormFieldState<List<String>> state;
  final String label;
  final String itemHint;
  final bool numbered;
  final ValueChanged<List<String>> onChanged;

  @override
  State<_DynamicListBody> createState() => _DynamicListBodyState();
}

class _DynamicListBodyState extends State<_DynamicListBody> {
  late final List<TextEditingController> _controllers = widget.state.value!.map((s) => TextEditingController(text: s)).toList();

  void _emit() {
    final values = _controllers.map((c) => c.text).toList();
    widget.state.didChange(values);
    widget.onChanged(values.map((s) => s.trim()).where((s) => s.isNotEmpty).toList());
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(widget.label, style: t.textTheme.labelLarge),
        ),
        for (var i = 0; i < _controllers.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: widget.numbered
                      ? Text('${i + 1}.', style: t.textTheme.titleSmall)
                      : Icon(Icons.circle, size: 8, color: t.colorScheme.primary),
                ),
                Expanded(
                  child: TextField(
                    controller: _controllers[i],
                    onChanged: (_) => _emit(),
                    maxLines: widget.numbered ? null : 1,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: '${widget.itemHint[0].toUpperCase()}${widget.itemHint.substring(1)} ${i + 1}',
                      isDense: true,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Remove',
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: _controllers.length == 1
                      ? null
                      : () {
                          setState(() => _controllers.removeAt(i).dispose());
                          _emit();
                        },
                ),
              ],
            ),
          ),
        if (widget.state.hasError)
          Padding(
            padding: const EdgeInsets.only(left: 12, bottom: 4),
            child: Text(widget.state.errorText!, style: TextStyle(color: t.colorScheme.error, fontSize: 12)),
          ),
        TextButton.icon(
          onPressed: () {
            setState(() => _controllers.add(TextEditingController()));
            _emit();
          },
          icon: const Icon(Icons.add),
          label: Text('Add ${widget.itemHint}'),
        ),
      ],
    );
  }
}

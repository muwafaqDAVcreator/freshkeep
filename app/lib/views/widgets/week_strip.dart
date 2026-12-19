import 'package:flutter/material.dart';

import '../../core/date_helpers.dart';

/// CUSTOM COMPONENT: horizontal 7-day selector for the meal planner.
/// Shows the day name, date and a dot per planned meal.
class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.days,
    required this.selected,
    required this.onSelect,
    required this.countFor,
    this.onPrevWeek,
    this.onNextWeek,
  });

  final List<DateTime> days;
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;
  final int Function(DateTime) countFor;
  final VoidCallback? onPrevWeek;
  final VoidCallback? onNextWeek;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final today = DateHelpers.today();
    return Row(
      children: [
        IconButton(tooltip: 'Previous week', onPressed: onPrevWeek, icon: const Icon(Icons.chevron_left)),
        for (final d in days)
          Expanded(
            child: Builder(
              builder: (context) {
                final isSel = DateHelpers.sameDay(d, selected);
                final isToday = DateHelpers.sameDay(d, today);
                final count = countFor(d);
                final fg = isSel ? t.colorScheme.onPrimary : t.colorScheme.onSurface;
                return Semantics(
                  button: true,
                  selected: isSel,
                  label: '${DateHelpers.pretty(d)}, $count meals',
                  child: GestureDetector(
                    onTap: () => onSelect(d),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: isSel ? t.colorScheme.primary : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        border: isToday && !isSel ? Border.all(color: t.colorScheme.primary, width: 1.5) : null,
                      ),
                      child: Column(
                        children: [
                          Text(DateHelpers.dayName(d), style: t.textTheme.labelSmall?.copyWith(color: fg)),
                          const SizedBox(height: 2),
                          Text(
                            '${d.day}',
                            style: t.textTheme.titleMedium?.copyWith(color: fg, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              count.clamp(0, 3),
                              (_) => Container(
                                width: 5,
                                height: 5,
                                margin: const EdgeInsets.symmetric(horizontal: 1),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSel ? t.colorScheme.onPrimary : t.colorScheme.primary,
                                ),
                              ),
                            ),
                          ),
                          if (count == 0) const SizedBox(height: 5),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        IconButton(tooltip: 'Next week', onPressed: onNextWeek, icon: const Icon(Icons.chevron_right)),
      ],
    );
  }
}

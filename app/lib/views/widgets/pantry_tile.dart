import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../data/models/pantry_item.dart';
import 'common.dart';
import 'freshness_ring.dart';

/// List tile for a pantry item: freshness ring + name + quantity + expiry badge.
class PantryTile extends StatelessWidget {
  const PantryTile({super.key, required this.item, this.onTap, this.trailing});

  final PantryItem item;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              FreshnessRing(
                value: item.freshness,
                size: 46,
                center: Icon(AppConstants.categoryIcons[item.category] ?? Icons.category_outlined, size: 20),
                semanticsLabel: '${item.name}, ${item.daysLeft} days left',
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(AppConstants.locationIcons[item.location], size: 14, color: t.colorScheme.onSurfaceVariant),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            '${item.location} · ${item.quantityLabel}',
                            style: t.textTheme.bodySmall?.copyWith(color: t.colorScheme.onSurfaceVariant),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              trailing ?? ExpiryBadge(daysLeft: item.daysLeft),
            ],
          ),
        ),
      ),
    );
  }
}

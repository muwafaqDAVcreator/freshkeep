import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/sync_view_model.dart';

/// CUSTOM COMPONENT: animated banner shown under the app bar when the app is
/// offline or has changes waiting to be uploaded. Tapping it retries sync.
class SyncStatusBanner extends StatelessWidget {
  const SyncStatusBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final sync = context.watch<SyncViewModel>();
    final scheme = Theme.of(context).colorScheme;

    String? text;
    IconData icon = Icons.cloud_off;
    Color bg = scheme.errorContainer;
    Color fg = scheme.onErrorContainer;

    if (!sync.hasNetwork) {
      text = sync.pending > 0 ? 'Offline · ${sync.pending} change(s) saved on device' : 'Offline · showing saved data';
    } else if (!sync.isOnline) {
      text = 'Server unreachable · ${sync.pending} change(s) waiting. Tap to retry';
      icon = Icons.cloud_sync_outlined;
    } else if (sync.isSyncing) {
      text = 'Syncing…';
      icon = Icons.sync;
      bg = scheme.secondaryContainer;
      fg = scheme.onSecondaryContainer;
    } else if (sync.pending > 0) {
      text = '${sync.pending} change(s) waiting to sync';
      icon = Icons.cloud_upload_outlined;
      bg = scheme.tertiaryContainer;
      fg = scheme.onTertiaryContainer;
    }

    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      child: text == null
          ? const SizedBox(width: double.infinity)
          : Material(
              color: bg,
              child: InkWell(
                onTap: sync.isSyncing ? null : () => sync.syncNow(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      Icon(icon, size: 18, color: fg),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          text,
                          style: TextStyle(color: fg, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

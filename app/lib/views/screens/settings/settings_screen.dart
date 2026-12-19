import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/date_helpers.dart';
import '../../../core/theme.dart';
import '../../../data/sample_data.dart';
import '../../../viewmodels/auth_view_model.dart';
import '../../../viewmodels/meal_plan_view_model.dart';
import '../../../viewmodels/pantry_view_model.dart';
import '../../../viewmodels/recipe_view_model.dart';
import '../../../viewmodels/settings_view_model.dart';
import '../../../viewmodels/shopping_view_model.dart';
import '../../../viewmodels/sync_view_model.dart';
import '../../widgets/common.dart';
import '../../widgets/server_url_dialog.dart';

/// Profile, sync status (online/offline details), server address, theme and logout.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final sync = context.read<SyncViewModel>();
    final pending = sync.pending;
    final ok = await confirmDialog(
      context,
      title: 'Sign out?',
      message: pending > 0
          ? 'You have $pending change(s) that have not reached the server yet. Signing out now will lose them. Connect to the internet and sync first if you want to keep them.'
          : 'Your data stays safe on the server and will download again when you sign back in.',
      confirm: 'Sign out',
    );
    if (!ok || !context.mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
    await context.read<AuthViewModel>().logout();
  }

  Future<void> _loadSample(BuildContext context) async {
    await loadSampleData(
      pantry: context.read<PantryViewModel>(),
      recipes: context.read<RecipeViewModel>(),
      shopping: context.read<ShoppingViewModel>(),
      meals: context.read<MealPlanViewModel>(),
    );
    if (context.mounted) showSnack(context, 'Sample pantry, recipes, meals and shopping list added');
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthViewModel>().user;
    final sync = context.watch<SyncViewModel>();
    final settings = context.watch<SettingsViewModel>();
    final t = Theme.of(context);

    final statusColor = !sync.hasNetwork ? AppTheme.danger : (sync.isOnline ? AppTheme.fresh : AppTheme.warning);
    final statusText = !sync.hasNetwork ? 'Offline' : (sync.isOnline ? 'Online' : 'Server unreachable');

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(14),
              leading: CircleAvatar(radius: 26, child: Text(user?.initials ?? '?', style: const TextStyle(fontSize: 18))),
              title: Text(user?.name ?? '', style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              subtitle: Text(user?.email ?? ''),
            ),
          ),
          const SectionHeader('Sync'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.circle, color: statusColor, size: 14),
                  title: Text(statusText),
                  subtitle: Text(sync.isSyncing ? 'Syncing now…' : 'Last synced ${DateHelpers.timeAgo(sync.lastSyncedAt)}'),
                ),
                ListTile(
                  leading: const Icon(Icons.cloud_upload_outlined),
                  title: const Text('Changes waiting to upload'),
                  trailing: Text('${sync.pending}', style: t.textTheme.titleMedium),
                ),
                ListTile(
                  leading: const Icon(Icons.merge_type),
                  title: const Text('Conflicts resolved this session'),
                  subtitle: const Text('Newest change wins when two devices edit the same item'),
                  trailing: Text('${sync.conflictsResolved}', style: t.textTheme.titleMedium),
                ),
                if (sync.lastError != null)
                  ListTile(
                    leading: Icon(Icons.warning_amber, color: t.colorScheme.error),
                    title: const Text('Last problem'),
                    subtitle: Text(sync.lastError!),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: sync.isSyncing
                          ? null
                          : () async {
                              final msg = await sync.syncNow();
                              if (context.mounted) showSnack(context, msg);
                            },
                      icon: const Icon(Icons.sync),
                      label: const Text('Sync now'),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SectionHeader('App'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.dns_outlined),
                  title: const Text('Server address'),
                  subtitle: Text(settings.apiUrl),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showServerUrlDialog(context),
                ),
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_outlined),
                  title: const Text('Dark mode'),
                  value: settings.darkMode,
                  onChanged: settings.setDarkMode,
                ),
                ListTile(
                  leading: const Icon(Icons.auto_awesome_outlined),
                  title: const Text('Load sample data'),
                  subtitle: const Text('Adds demo pantry items, recipes and meals'),
                  onTap: () => _loadSample(context),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: t.colorScheme.error, minimumSize: const Size.fromHeight(50)),
            onPressed: () => _logout(context),
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
          ),
          const SizedBox(height: 16),
          Center(child: Text('FreshKeep v1.0.0', style: t.textTheme.bodySmall)),
        ],
      ),
    );
  }
}

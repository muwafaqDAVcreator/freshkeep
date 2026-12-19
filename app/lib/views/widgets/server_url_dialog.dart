import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/exceptions.dart';
import '../../core/validators.dart';
import '../../data/remote/api_client.dart';
import '../../viewmodels/settings_view_model.dart';

/// Lets the user point the app at their backend (e.g. http://192.168.1.20:3000
/// on a real phone) and test the connection before saving.
Future<void> showServerUrlDialog(BuildContext context) => showDialog(context: context, builder: (_) => const _ServerUrlDialog());

class _ServerUrlDialog extends StatefulWidget {
  const _ServerUrlDialog();

  @override
  State<_ServerUrlDialog> createState() => _ServerUrlDialogState();
}

class _ServerUrlDialogState extends State<_ServerUrlDialog> {
  final _form = GlobalKey<FormState>();
  late final _c = TextEditingController(text: context.read<SettingsViewModel>().apiUrl);
  String? _status;
  bool _testing = false;
  bool _ok = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _test() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _testing = true;
      _status = null;
    });
    final url = _c.text.trim();
    final api = ApiClient(baseUrl: () => url, token: () => null);
    try {
      await api.get('/health');
      _ok = true;
      _status = 'Connected successfully';
    } catch (e) {
      _ok = false;
      _status = friendlyError(e);
    }
    if (mounted) setState(() => _testing = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return AlertDialog(
      title: const Text('Server address'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _c,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(labelText: 'API base URL', hintText: 'http://10.0.2.2:3000'),
              validator: Validators.url,
            ),
            const SizedBox(height: 8),
            Text('Emulator: http://10.0.2.2:3000 · Phone on Wi-Fi: http://<your PC IP>:3000', style: Theme.of(context).textTheme.bodySmall),
            if (_status != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  children: [
                    Icon(_ok ? Icons.check_circle : Icons.error_outline, color: _ok ? Colors.green : s.error, size: 18),
                    const SizedBox(width: 6),
                    Expanded(child: Text(_status!)),
                  ],
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: _testing ? null : _test, child: Text(_testing ? 'Testing…' : 'Test')),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: () async {
            if (!_form.currentState!.validate()) return;
            await context.read<SettingsViewModel>().setApiUrl(_c.text);
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

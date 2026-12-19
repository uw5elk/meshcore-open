import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../connector/meshcore_connector.dart';
import '../l10n/l10n.dart';
import '../models/contact.dart';
import '../storage/contact_alias_store.dart';

/// Opens the dialog that sets a contact's local custom name. Saving an empty
/// field brings back the advertised name.
Future<void> showContactRenameDialog(BuildContext context, Contact contact) {
  return showDialog<void>(
    context: context,
    builder: (_) => _ContactRenameDialog(contact: contact),
  );
}

class _ContactRenameDialog extends StatefulWidget {
  final Contact contact;

  const _ContactRenameDialog({required this.contact});

  @override
  State<_ContactRenameDialog> createState() => _ContactRenameDialogState();
}

class _ContactRenameDialogState extends State<_ContactRenameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.contact.customName ?? '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final connector = context.read<MeshCoreConnector>();
    final navigator = Navigator.of(context);
    await connector.setContactAlias(
      widget.contact.publicKeyHex,
      _controller.text,
    );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final originalName = widget.contact.name;
    return AlertDialog(
      title: Text(l10n.contacts_renameTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.contacts_originalName,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 2),
            SelectableText(
              originalName.isEmpty ? '—' : originalName,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: _controller,
              builder: (context, value, _) => TextField(
                controller: _controller,
                autofocus: true,
                maxLength: ContactAliasStore.maxLength,
                textInputAction: TextInputAction.done,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (_) => _save(),
                decoration: InputDecoration(
                  labelText: l10n.contacts_customName,
                  hintText: originalName,
                  helperText: l10n.contacts_customNameHint,
                  helperMaxLines: 3,
                  suffixIcon: value.text.isEmpty
                      ? null
                      : IconButton(
                          icon: const Icon(Icons.close),
                          tooltip: MaterialLocalizations.of(
                            context,
                          ).deleteButtonTooltip,
                          onPressed: _controller.clear,
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.common_cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.common_save)),
      ],
    );
  }
}

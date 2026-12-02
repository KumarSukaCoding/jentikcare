import 'package:material_ui/material_ui.dart';

class DialogField {
  final String key;
  final String label;
  final bool required;
  final int maxLines;
  const DialogField(this.key, this.label,
      {this.required = false, this.maxLines = 1});
}

/// Dialog form sederhana untuk tambah/edit data master (wilayah, RT).
Future<Map<String, String>?> showFieldsDialog(
  BuildContext context, {
  required String title,
  required List<DialogField> fields,
  Map<String, String> initial = const {},
}) {
  return showDialog<Map<String, String>>(
    context: context,
    builder: (_) =>
        _FieldsDialog(title: title, fields: fields, initial: initial),
  );
}

class _FieldsDialog extends StatefulWidget {
  final String title;
  final List<DialogField> fields;
  final Map<String, String> initial;
  const _FieldsDialog(
      {required this.title, required this.fields, required this.initial});

  @override
  State<_FieldsDialog> createState() => _FieldsDialogState();
}

class _FieldsDialogState extends State<_FieldsDialog> {
  final formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> ctrls = {
    for (final f in widget.fields)
      f.key: TextEditingController(text: widget.initial[f.key] ?? ''),
  };

  @override
  void dispose() {
    for (final c in ctrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  void submit() {
    if (!formKey.currentState!.validate()) return;
    Navigator.pop(context, {
      for (final e in ctrls.entries) e.key: e.value.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final f in widget.fields)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: TextFormField(
                    controller: ctrls[f.key],
                    maxLines: f.maxLines,
                    decoration: InputDecoration(labelText: f.label),
                    validator: f.required
                        ? (v) => (v == null || v.trim().isEmpty)
                            ? 'Bagian ini wajib diisi'
                            : null
                        : null,
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal')),
        FilledButton(onPressed: submit, child: const Text('Simpan')),
      ],
    );
  }
}

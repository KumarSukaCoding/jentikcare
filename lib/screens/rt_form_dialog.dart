import 'package:material_ui/material_ui.dart';

import '../models/kelompok_rt.dart';
import '../models/wilayah.dart';
import '../widgets/photo_picker.dart';

Future<KelompokRt?> showRtFormDialog(
  BuildContext context, {
  required Wilayah wilayah,
  KelompokRt? rt,
}) =>
    showDialog<KelompokRt>(
      context: context,
      builder: (_) => _RtFormDialog(wilayah: wilayah, rt: rt),
    );

class _RtFormDialog extends StatefulWidget {
  final Wilayah wilayah;
  final KelompokRt? rt;

  const _RtFormDialog({required this.wilayah, this.rt});

  @override
  State<_RtFormDialog> createState() => _RtFormDialogState();
}

class _RtFormDialogState extends State<_RtFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nama;
  late final TextEditingController _rw;
  late final TextEditingController _keterangan;
  String? _foto;

  @override
  void initState() {
    super.initState();
    _nama = TextEditingController(text: widget.rt?.nama ?? '');
    _rw = TextEditingController(text: widget.rt?.rw ?? '');
    _keterangan = TextEditingController(text: widget.rt?.keterangan ?? '');
    _foto = widget.rt?.foto;
  }

  @override
  void dispose() {
    _nama.dispose();
    _rw.dispose();
    _keterangan.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      KelompokRt(
        id: widget.rt?.id,
        wilayahId: widget.wilayah.id!,
        nama: _nama.text.trim(),
        rw: _rw.text.trim(),
        keterangan: _keterangan.text.trim(),
        foto: _foto ?? '',
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.rt == null ? 'Tambah Kelompok RT' : 'Edit Kelompok RT'),
        content: SizedBox(
          width: 440,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _nama,
                    decoration: const InputDecoration(
                      labelText: 'Nama Kelompok RT (mis. RT 01)',
                    ),
                    validator: (value) =>
                        value == null || value.trim().isEmpty
                            ? 'Bagian ini wajib diisi'
                            : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _rw,
                    decoration: const InputDecoration(labelText: 'RW (opsional)'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _keterangan,
                    maxLines: 2,
                    decoration:
                        const InputDecoration(labelText: 'Keterangan (opsional)'),
                  ),
                  const SizedBox(height: 18),
                  PhotoPicker(
                    photoData: _foto,
                    label: 'Foto lingkungan RT',
                    onChanged: (value) => setState(() => _foto = value),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(onPressed: _submit, child: const Text('Simpan')),
        ],
      );
}

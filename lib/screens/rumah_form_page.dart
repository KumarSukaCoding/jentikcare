import 'package:material_ui/material_ui.dart';
import '../models/kelompok_rt.dart';
import '../models/rumah.dart';
import '../services/database_service.dart';
import '../widgets/photo_picker.dart';

/// Form tambah/edit rumah warga. Menyimpan sendiri lalu pop(true).
class RumahFormPage extends StatefulWidget {
  final Rumah? rumah;
  final KelompokRt? rt;
  const RumahFormPage({super.key, this.rumah, this.rt});

  @override
  State<RumahFormPage> createState() => _RumahFormPageState();
}

class _RumahFormPageState extends State<RumahFormPage> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController pemilik;
  late final TextEditingController alamat;
  late final TextEditingController catatan;
  String foto = '';

  List<KelompokRt> rtList = [];
  KelompokRt? selected;
  bool loading = true;
  bool rtError = false;

  bool get isEdit => widget.rumah != null;

  @override
  void initState() {
    super.initState();
    final r = widget.rumah;
    pemilik = TextEditingController(text: r?.pemilik ?? '');
    alamat = TextEditingController(text: r?.alamat ?? '');
    catatan = TextEditingController(text: r?.catatan ?? '');
    foto = r?.foto ?? '';
    loadRt();
  }

  Future<void> loadRt() async {
    final list = await DatabaseService.getRt();
    final wantedId = widget.rumah?.rtId ?? widget.rt?.id;
    KelompokRt? sel;
    for (final k in list) {
      if (k.id == wantedId) sel = k;
    }
    if (!mounted) return;
    setState(() {
      rtList = list;
      selected = sel;
      loading = false;
    });
  }

  @override
  void dispose() {
    pemilik.dispose();
    alamat.dispose();
    catatan.dispose();
    super.dispose();
  }

  Future<void> pickRt() async {
    final k = await showModalBottomSheet<KelompokRt>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        children: [
          for (final k in rtList)
            ListTile(
              leading: const Icon(Icons.groups),
              title: Text(k.label),
              subtitle: Text(k.wilayahNama),
              selected: k.id == selected?.id,
              onTap: () => Navigator.pop(ctx, k),
            ),
        ],
      ),
    );
    if (k != null) {
      setState(() {
        selected = k;
        rtError = false;
      });
    }
  }

  Future<void> submit() async {
    final valid = formKey.currentState!.validate();
    if (selected == null) setState(() => rtError = true);
    if (!valid || selected == null) return;
    final data = Rumah(
      id: widget.rumah?.id,
      rtId: selected!.id!,
      pemilik: pemilik.text.trim(),
      alamat: alamat.text.trim(),
      catatan: catatan.text.trim(),
      foto: foto,
    );
    try {
      if (isEdit) {
        await DatabaseService.updateRumah(data);
      } else {
        await DatabaseService.insertRumah(data);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    }
  }

  String? requiredText(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Bagian ini wajib diisi' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Rumah' : 'Tambah Rumah')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : rtList.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: Text(
                      'Belum ada kelompok RT.\nBuat wilayah dan RT terlebih '
                      'dahulu di tab Wilayah.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: Form(
                      key: formKey,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: InkWell(
                              onTap: pickRt,
                              child: InputDecorator(
                                decoration: InputDecoration(
                                  labelText: 'Kelompok RT',
                                  suffixIcon:
                                      const Icon(Icons.arrow_drop_down),
                                  errorText:
                                      rtError ? 'Pilih kelompok RT' : null,
                                ),
                                child: Text(selected == null
                                    ? 'Pilih RT...'
                                    : '${selected!.label} • ${selected!.wilayahNama}'),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: TextFormField(
                              controller: pemilik,
                              validator: requiredText,
                              decoration: const InputDecoration(
                                  labelText: 'Nama Pemilik Rumah'),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: TextFormField(
                              controller: alamat,
                              validator: requiredText,
                              decoration: const InputDecoration(
                                  labelText: 'Alamat Rumah'),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: PhotoPicker(
                              photoData: foto,
                              label: 'Foto rumah',
                              onChanged: (value) =>
                                  setState(() => foto = value ?? ''),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: TextFormField(
                              controller: catatan,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                  labelText: 'Catatan (opsional)'),
                            ),
                          ),
                          FilledButton.icon(
                            onPressed: submit,
                            icon: const Icon(Icons.save),
                            label: Text(
                                isEdit ? 'Simpan Perubahan' : 'Simpan Rumah'),
                            style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(50)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
    );
  }
}

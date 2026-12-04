import 'package:material_ui/material_ui.dart';

import '../models/pemeriksaan.dart';
import '../models/rumah.dart';
import '../services/database_service.dart';
import '../services/storage_service.dart';
import '../utils/format.dart';
import '../widgets/counter_wadah.dart';

const _jenisPenampunganOptions = [
  'Bak mandi',
  'Ember',
  'Drum',
  'Toren air',
  'Tempayan',
  'Vas bunga',
  'Tempat minum hewan',
  'Lainnya',
];

/// Form tambah/edit pemeriksaan untuk satu rumah.
/// Pemeriksaan baru selalu menambah riwayat (tidak menimpa yang lama).
/// Menyimpan sendiri lalu pop(true).
class PemeriksaanFormPage extends StatefulWidget {
  final Rumah rumah;
  final Pemeriksaan? pemeriksaan;
  final int? initialWadah;

  const PemeriksaanFormPage({
    super.key,
    required this.rumah,
    this.pemeriksaan,
    this.initialWadah,
  });

  @override
  State<PemeriksaanFormPage> createState() => _PemeriksaanFormPageState();
}

class _PemeriksaanFormPageState extends State<PemeriksaanFormPage> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController wadah;
  late final TextEditingController positif;
  late final TextEditingController kader;
  late final TextEditingController catatan;
  late final TextEditingController tindakan;
  late final Set<String> jenisPenampungan;
  late DateTime tanggal;
  String? jenisPenampunganError;

  bool get isEdit => widget.pemeriksaan != null;

  @override
  void initState() {
    super.initState();
    final p = widget.pemeriksaan;
    wadah = TextEditingController(
      text: '${p?.jumlahWadah ?? widget.initialWadah ?? 0}',
    );
    positif = TextEditingController(text: '${p?.jumlahPositif ?? 0}');
    kader = TextEditingController(text: p?.namaKader ?? '');
    catatan = TextEditingController(text: p?.catatan ?? '');
    tindakan = TextEditingController(text: p?.tindakan ?? '');
    jenisPenampungan = {...?p?.jenisPenampungan};
    final now = DateTime.now();
    tanggal = p?.tanggal ?? DateTime(now.year, now.month, now.day);
    if (!isEdit) loadKader();
  }

  Future<void> loadKader() async {
    final name = await StorageService.getName();
    if (mounted && kader.text.isEmpty) kader.text = name;
  }

  @override
  void dispose() {
    wadah.dispose();
    positif.dispose();
    kader.dispose();
    catatan.dispose();
    tindakan.dispose();
    super.dispose();
  }

  String? requiredText(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Bagian ini wajib diisi' : null;

  String? validateNumber(String? v) {
    if (v == null || v.isEmpty) return 'Masukkan angka';
    final n = int.tryParse(v);
    if (n == null || n < 0) return 'Masukkan angka valid dan tidak negatif';
    return null;
  }

  Future<void> pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: tanggal,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (d != null) setState(() => tanggal = DateTime(d.year, d.month, d.day));
  }

  Future<void> openCounter(TextEditingController target) async {
    final value = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: CounterWadah(
          initial: int.tryParse(target.text) ?? 0,
          onUse: (v) => Navigator.pop(ctx, v),
          useLabel: 'Masukkan ke formulir',
        ),
      ),
    );
    if (value != null) setState(() => target.text = '$value');
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    final totalWadah = int.parse(wadah.text);
    final totalPositif = int.parse(positif.text);
    if (totalPositif > totalWadah) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jumlah positif tidak boleh melebihi jumlah wadah.'),
        ),
      );
      return;
    }
    if (totalPositif > 0 && jenisPenampungan.isEmpty) {
      setState(() {
        jenisPenampunganError =
            'Pilih minimal satu jenis penampungan yang positif.';
      });
      return;
    }
    final data = Pemeriksaan(
      id: widget.pemeriksaan?.id,
      rumahId: widget.rumah.id!,
      tanggal: tanggal,
      jumlahWadah: totalWadah,
      jumlahPositif: totalPositif,
      jenisPenampungan: totalPositif == 0 ? const [] : jenisPenampungan.toList()
        ..sort(),
      tindakan: tindakan.text.trim(),
      namaKader: kader.text.trim(),
      catatan: catatan.text.trim(),
    );
    try {
      await DatabaseService.savePemeriksaan(data);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
    }
  }

  Widget field(
    String label,
    TextEditingController c, {
    bool numeric = false,
    bool counter = false,
    bool optional = false,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: c,
        maxLines: maxLines,
        keyboardType: numeric ? TextInputType.number : TextInputType.text,
        validator: optional ? null : (numeric ? validateNumber : requiredText),
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: counter
              ? IconButton(
                  tooltip: 'Hitung dengan Counter Wadah',
                  icon: const Icon(Icons.calculate),
                  onPressed: () => openCounter(c),
                )
              : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.rumah;
    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Pemeriksaan' : 'Pemeriksaan Baru'),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Form(
            key: formKey,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.home),
                    title: Text(
                      r.pemilik,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${r.alamat}\n${r.rtLabel} • ${r.wilayahNama}',
                    ),
                    isThreeLine: true,
                  ),
                ),
                const SizedBox(height: 14),
                field(
                  'Jumlah Tempat Penampungan Air',
                  wadah,
                  numeric: true,
                  counter: true,
                ),
                field(
                  'Jumlah Penampungan Positif',
                  positif,
                  numeric: true,
                  counter: true,
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Jenis Penampungan Positif',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          for (final jenis in _jenisPenampunganOptions)
                            FilterChip(
                              label: Text(jenis),
                              selected: jenisPenampungan.contains(jenis),
                              onSelected: (selected) {
                                setState(() {
                                  if (selected) {
                                    jenisPenampungan.add(jenis);
                                  } else {
                                    jenisPenampungan.remove(jenis);
                                  }
                                  if (jenisPenampungan.isNotEmpty) {
                                    jenisPenampunganError = null;
                                  }
                                });
                              },
                            ),
                        ],
                      ),
                      if (jenisPenampunganError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6, left: 12),
                          child: Text(
                            jenisPenampunganError!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                field('Tindakan yang Dilakukan', tindakan, maxLines: 2),
                field('Nama Kader Pemeriksa', kader),
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: InkWell(
                    onTap: pickDate,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Tanggal Pemeriksaan',
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                      child: Text(formatTanggal(tanggal)),
                    ),
                  ),
                ),
                field('Catatan Tambahan', catatan, optional: true, maxLines: 3),
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: submit,
                  icon: const Icon(Icons.save),
                  label: Text(
                    isEdit ? 'Simpan Perubahan' : 'Simpan Pemeriksaan',
                  ),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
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

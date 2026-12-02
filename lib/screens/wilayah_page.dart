import 'package:material_ui/material_ui.dart';
import '../models/wilayah.dart';
import '../services/database_service.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/content_width.dart';
import '../widgets/empty_state.dart';
import '../widgets/fields_dialog.dart';
import 'rt_list_page.dart';

class WilayahPage extends StatefulWidget {
  const WilayahPage({super.key});

  @override
  State<WilayahPage> createState() => _WilayahPageState();
}

class _WilayahPageState extends State<WilayahPage> {
  List<Wilayah> items = [];
  bool loading = true;

  static const fields = [
    DialogField('nama', 'Nama Wilayah', required: true),
    DialogField('keterangan', 'Keterangan (opsional)', maxLines: 2),
  ];

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final data = await DatabaseService.getWilayah();
      if (!mounted) return;
      setState(() {
        items = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat wilayah: $e')),
      );
    }
  }

  Future<void> add() async {
    final r = await showFieldsDialog(context,
        title: 'Tambah Wilayah', fields: fields);
    if (r == null) return;
    await DatabaseService.insertWilayah(
        Wilayah(nama: r['nama']!, keterangan: r['keterangan']!));
    await load();
  }

  Future<void> edit(Wilayah w) async {
    final r = await showFieldsDialog(context,
        title: 'Edit Wilayah',
        fields: fields,
        initial: {'nama': w.nama, 'keterangan': w.keterangan});
    if (r == null) return;
    await DatabaseService.updateWilayah(Wilayah(
        id: w.id, nama: r['nama']!, keterangan: r['keterangan']!));
    await load();
  }

  Future<void> remove(Wilayah w) async {
    final ok = await confirmDelete(
      context,
      title: 'Hapus wilayah?',
      message: 'Wilayah "${w.nama}" beserta ${w.jumlahRt} RT dan '
          '${w.jumlahRumah} rumah (termasuk seluruh riwayat pemeriksaan) '
          'akan dihapus permanen.',
    );
    if (!ok) return;
    await DatabaseService.deleteWilayah(w.id!);
    await load();
  }

  Future<void> open(Wilayah w) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RtListPage(wilayah: w)),
    );
    await load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Wilayah')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: add,
        icon: const Icon(Icons.add_location_alt),
        label: const Text('Wilayah'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ContentWidth(
              child: RefreshIndicator(
                onRefresh: load,
                child: items.isEmpty
                    ? ListView(children: const [
                        EmptyState(
                          icon: Icons.map_outlined,
                          message:
                              'Belum ada wilayah.\nTekan tombol Wilayah untuk menambahkan.',
                        ),
                      ])
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                        itemCount: items.length,
                        itemBuilder: (_, i) {
                          final w = items[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              onTap: () => open(w),
                              leading: const CircleAvatar(
                                  child: Icon(Icons.location_city)),
                              title: Text(w.nama,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              subtitle: Text(
                                '${w.jumlahRt} RT • ${w.jumlahRumah} rumah'
                                '${w.keterangan.isEmpty ? '' : '\n${w.keterangan}'}',
                              ),
                              isThreeLine: w.keterangan.isNotEmpty,
                              trailing: PopupMenuButton<String>(
                                onSelected: (v) =>
                                    v == 'edit' ? edit(w) : remove(w),
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                      value: 'edit', child: Text('Edit')),
                                  PopupMenuItem(
                                      value: 'hapus', child: Text('Hapus')),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ),
    );
  }
}

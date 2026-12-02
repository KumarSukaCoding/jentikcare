import 'package:material_ui/material_ui.dart';
import '../models/kelompok_rt.dart';
import '../models/wilayah.dart';
import '../services/database_service.dart';
import 'rt_form_dialog.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/content_width.dart';
import '../widgets/empty_state.dart';
import '../widgets/photo_picker.dart';
import 'rumah_list_page.dart';

class RtListPage extends StatefulWidget {
  final Wilayah wilayah;
  const RtListPage({super.key, required this.wilayah});

  @override
  State<RtListPage> createState() => _RtListPageState();
}

class _RtListPageState extends State<RtListPage> {
  List<KelompokRt> items = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final data = await DatabaseService.getRt(wilayahId: widget.wilayah.id);
      if (!mounted) return;
      setState(() {
        items = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat RT: $e')),
      );
    }
  }

  Future<void> add() async {
    final rt = await showRtFormDialog(context, wilayah: widget.wilayah);
    if (rt == null) return;
    await DatabaseService.insertRt(rt);
    await load();
  }

  Future<void> edit(KelompokRt k) async {
    final rt =
        await showRtFormDialog(context, wilayah: widget.wilayah, rt: k);
    if (rt == null) return;
    await DatabaseService.updateRt(rt);
    await load();
  }

  Future<void> remove(KelompokRt k) async {
    final ok = await confirmDelete(
      context,
      title: 'Hapus kelompok RT?',
      message: '${k.label} beserta ${k.jumlahRumah} rumah dan seluruh '
          'riwayat pemeriksaannya akan dihapus permanen.',
    );
    if (!ok) return;
    await DatabaseService.deleteRt(k.id!);
    await load();
  }

  Future<void> open(KelompokRt k) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RumahListPage(rt: k)),
    );
    await load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('RT di ${widget.wilayah.nama}')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: add,
        icon: const Icon(Icons.add),
        label: const Text('Kelompok RT'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ContentWidth(
              child: RefreshIndicator(
                onRefresh: load,
                child: items.isEmpty
                    ? ListView(children: const [
                        EmptyState(
                          icon: Icons.groups_outlined,
                          message: 'Belum ada kelompok RT di wilayah ini.',
                        ),
                      ])
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                        itemCount: items.length,
                        itemBuilder: (_, i) {
                          final k = items[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(20),
                              onTap: () => open(k),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(14),
                                      child: PhotoImage(
                                        data: k.foto,
                                        width: 86,
                                        height: 86,
                                        placeholderIcon: Icons.groups_outlined,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            k.label,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            '${k.jumlahRumah} rumah'
                                            '${k.keterangan.isEmpty ? '' : ' • ${k.keterangan}'}',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                    PopupMenuButton<String>(
                                      onSelected: (value) => value == 'edit'
                                          ? edit(k)
                                          : remove(k),
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(
                                          value: 'edit',
                                          child: Text('Edit'),
                                        ),
                                        PopupMenuItem(
                                          value: 'hapus',
                                          child: Text('Hapus'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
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

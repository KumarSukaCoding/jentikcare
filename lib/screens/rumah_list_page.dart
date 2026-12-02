import 'package:material_ui/material_ui.dart';

import '../models/kelompok_rt.dart';
import '../models/rumah.dart';
import '../services/database_service.dart';
import '../utils/format.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/content_width.dart';
import '../widgets/empty_state.dart';
import '../widgets/photo_picker.dart';
import '../widgets/status_chip.dart';
import 'pemeriksaan_form_page.dart';
import 'rumah_detail_page.dart';
import 'rumah_form_page.dart';

/// Daftar rumah warga. Bila [rt] diisi, hanya rumah di RT tersebut.
/// Bila [pickMode], tap pada rumah mengembalikan rumah ke pemanggil.
class RumahListPage extends StatefulWidget {
  final KelompokRt? rt;
  final bool pickMode;
  const RumahListPage({super.key, this.rt, this.pickMode = false});

  @override
  State<RumahListPage> createState() => _RumahListPageState();
}

class _RumahListPageState extends State<RumahListPage> {
  static const filters = ['Semua', 'Belum Diperiksa', 'Aman', 'Positif'];

  List<Rumah> items = [];
  bool loading = true;
  String search = '';
  String filter = 'Semua';

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final data = await DatabaseService.getRumah(rtId: widget.rt?.id);
      if (!mounted) return;
      setState(() {
        items = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memuat rumah: $e')));
    }
  }

  List<Rumah> get filtered {
    final q = search.toLowerCase();
    return items.where((r) {
      final matchSearch =
          r.pemilik.toLowerCase().contains(q) ||
          r.alamat.toLowerCase().contains(q);
      final matchFilter = filter == 'Semua' || r.status.label == filter;
      return matchSearch && matchFilter;
    }).toList();
  }

  Future<void> add() async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => RumahFormPage(rt: widget.rt)),
    );
    if (ok == true) await load();
  }

  Future<void> edit(Rumah r) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => RumahFormPage(rumah: r)),
    );
    if (ok == true) await load();
  }

  Future<void> periksa(Rumah r) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PemeriksaanFormPage(rumah: r)),
    );
    if (ok == true) await load();
  }

  Future<void> remove(Rumah r) async {
    final ok = await confirmDelete(
      context,
      title: 'Hapus rumah?',
      message:
          'Rumah ${r.pemilik} beserta ${r.jumlahPeriksa} riwayat '
          'pemeriksaan akan dihapus permanen.',
    );
    if (!ok) return;
    await DatabaseService.deleteRumah(r.id!);
    await load();
  }

  Future<void> onTapRumah(Rumah r) async {
    if (widget.pickMode) {
      Navigator.pop(context, r);
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RumahDetailPage(rumahId: r.id!)),
    );
    await load();
  }

  Widget rtHeader(KelompokRt rt) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: PhotoImage(
                data: rt.foto,
                width: 112,
                height: 112,
                placeholderIcon: Icons.groups_outlined,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'KELOMPOK RT',
                    style: TextStyle(
                      color: scheme.primary,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    rt.label,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${rt.wilayahNama} • ${rt.jumlahRumah} rumah',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  if (rt.keterangan.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      rt.keterangan,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = filtered;
    final title = widget.pickMode
        ? 'Pilih Rumah'
        : (widget.rt?.label ?? 'Rumah Warga');
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      floatingActionButton: widget.pickMode
          ? null
          : FloatingActionButton.extended(
              onPressed: add,
              icon: const Icon(Icons.add_home),
              label: const Text('Rumah'),
            ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ContentWidth(
              child: Column(
                children: [
                  if (widget.rt != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: rtHeader(widget.rt!),
                    ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      widget.rt == null ? 12 : 16,
                      16,
                      0,
                    ),
                    child: TextField(
                      decoration: const InputDecoration(
                        hintText: 'Cari nama pemilik atau alamat...',
                        prefixIcon: Icon(Icons.search),
                      ),
                      onChanged: (v) => setState(() => search = v),
                    ),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        for (final f in filters)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(f),
                              selected: filter == f,
                              onSelected: (_) => setState(() => filter = f),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: load,
                      child: list.isEmpty
                          ? ListView(
                              children: [
                                EmptyState(
                                  icon: Icons.home_work_outlined,
                                  message: items.isEmpty
                                      ? 'Belum ada rumah warga.\nTambahkan rumah dengan tombol Rumah.'
                                      : 'Tidak ada rumah yang cocok.',
                                ),
                              ],
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                              itemCount: list.length,
                              itemBuilder: (_, i) => rumahCard(list[i]),
                            ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget rumahCard(Rumah r) {
    final color = statusColor(r.status);
    final lokasi = widget.rt == null ? '${r.rtLabel} • ${r.wilayahNama}\n' : '';
    final terakhir = r.lastTanggal == null
        ? 'Belum ada pemeriksaan'
        : 'Terakhir: ${formatTanggal(r.lastTanggal!)} • '
              '${r.lastPositif}/${r.lastWadah} wadah positif';
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: () => onTapRumah(r),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: r.foto.isNotEmpty
              ? PhotoImage(data: r.foto, width: 62, height: 62)
              : Container(
                  width: 62,
                  height: 62,
                  color: color.withAlpha(40),
                  child: Icon(statusIcon(r.status), color: color),
                ),
        ),
        title: Text(
          r.pemilik,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${r.alamat}\n$lokasi$terakhir'),
              const SizedBox(height: 6),
              StatusChip(status: r.status),
            ],
          ),
        ),
        isThreeLine: true,
        trailing: widget.pickMode
            ? null
            : PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'periksa') periksa(r);
                  if (v == 'edit') edit(r);
                  if (v == 'hapus') remove(r);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'periksa', child: Text('Periksa')),
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'hapus', child: Text('Hapus')),
                ],
              ),
      ),
    );
  }
}

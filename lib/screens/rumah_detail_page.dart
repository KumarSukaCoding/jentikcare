import 'package:material_ui/material_ui.dart';

import '../models/pemeriksaan.dart';
import '../models/rumah.dart';
import '../services/database_service.dart';
import '../utils/format.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/content_width.dart';
import '../widgets/empty_state.dart';
import '../widgets/photo_picker.dart';
import '../widgets/status_chip.dart';
import 'pemeriksaan_form_page.dart';
import 'rumah_form_page.dart';

/// Detail rumah beserta riwayat pemeriksaan.
class RumahDetailPage extends StatefulWidget {
  final int rumahId;
  const RumahDetailPage({super.key, required this.rumahId});

  @override
  State<RumahDetailPage> createState() => _RumahDetailPageState();
}

class _RumahDetailPageState extends State<RumahDetailPage> {
  Rumah? rumah;
  List<Pemeriksaan> riwayat = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final r = await DatabaseService.getRumahById(widget.rumahId);
      final h = await DatabaseService.getPemeriksaan(widget.rumahId);
      if (!mounted) return;
      if (r == null) {
        Navigator.pop(context);
        return;
      }
      setState(() {
        rumah = r;
        riwayat = h;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memuat detail rumah: $e')));
    }
  }

  Future<void> editRumah() async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => RumahFormPage(rumah: rumah)),
    );
    if (ok == true) await load();
  }

  Future<void> deleteRumah() async {
    final r = rumah!;
    final ok = await confirmDelete(
      context,
      title: 'Hapus rumah?',
      message:
          'Rumah ${r.pemilik} beserta ${riwayat.length} riwayat '
          'pemeriksaan akan dihapus permanen.',
    );
    if (!ok) return;
    await DatabaseService.deleteRumah(r.id!);
    if (mounted) Navigator.pop(context);
  }

  Future<void> periksa([Pemeriksaan? p]) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PemeriksaanFormPage(rumah: rumah!, pemeriksaan: p),
      ),
    );
    if (ok == true) await load();
  }

  Future<void> deletePemeriksaan(Pemeriksaan p) async {
    final ok = await confirmDelete(
      context,
      title: 'Hapus pemeriksaan?',
      message: 'Pemeriksaan tanggal ${formatTanggal(p.tanggal)} akan dihapus.',
    );
    if (!ok) return;
    await DatabaseService.deletePemeriksaan(p.id!);
    await load();
  }

  Widget info(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final r = rumah;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Rumah'),
        actions: r == null
            ? null
            : [
                IconButton(icon: const Icon(Icons.edit), onPressed: editRumah),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: deleteRumah,
                ),
              ],
      ),
      floatingActionButton: r == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => periksa(),
              icon: const Icon(Icons.fact_check),
              label: Text(riwayat.isEmpty ? 'Periksa' : 'Periksa Lagi'),
            ),
      body: loading || r == null
          ? const Center(child: CircularProgressIndicator())
          : ContentWidth(
              child: RefreshIndicator(
                onRefresh: load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                  children: [
                    if (r.foto.isNotEmpty) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: PhotoImage(
                          data: r.foto,
                          width: double.infinity,
                          height: 230,
                          placeholderIcon: Icons.home_outlined,
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    Card(
                      color: statusColor(r.status).withAlpha(30),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    r.pemilik,
                                    style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                StatusChip(status: r.status),
                              ],
                            ),
                            info(Icons.home, r.alamat),
                            info(
                              Icons.groups,
                              '${r.rtLabel} • ${r.wilayahNama}',
                            ),
                            info(
                              Icons.history,
                              '${riwayat.length} riwayat pemeriksaan',
                            ),
                            if (r.catatan.isNotEmpty)
                              info(Icons.notes, r.catatan),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Riwayat Pemeriksaan',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (riwayat.isEmpty)
                      const EmptyState(
                        icon: Icons.history_toggle_off,
                        message: 'Rumah ini belum pernah diperiksa.',
                      ),
                    for (final p in riwayat) riwayatCard(p),
                  ],
                ),
              ),
            ),
    );
  }

  Widget riwayatCard(Pemeriksaan p) {
    final color = p.positif ? Colors.red : Colors.green;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withAlpha(40),
          child: Icon(
            p.positif ? Icons.warning : Icons.check_circle,
            color: color,
          ),
        ),
        title: Text(
          '${formatTanggal(p.tanggal)} • ${p.positif ? 'Positif' : 'Aman'}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${p.jumlahPositif} dari ${p.jumlahWadah} wadah positif\n'
          'Kader: ${p.namaKader}'
          '${p.jenisPenampungan.isEmpty ? '' : '\nJenis penampungan: ${p.jenisPenampungan.join(', ')}'}'
          '${p.tindakan.isEmpty ? '' : '\nTindakan: ${p.tindakan}'}'
          '${p.catatan.isEmpty ? '' : '\nCatatan: ${p.catatan}'}',
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          onSelected: (v) => v == 'edit' ? periksa(p) : deletePemeriksaan(p),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'hapus', child: Text('Hapus')),
          ],
        ),
      ),
    );
  }
}

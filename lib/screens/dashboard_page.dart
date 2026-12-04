import 'package:material_ui/material_ui.dart';

import '../models/kelompok_rt.dart';
import '../models/pemeriksaan.dart';
import '../models/rumah.dart';
import '../models/stats.dart';
import '../services/database_service.dart';
import '../services/storage_service.dart';
import '../utils/flows.dart';
import '../utils/format.dart';
import '../widgets/content_width.dart';
import '../widgets/empty_state.dart';
import '../widgets/summary_card.dart';
import 'rumah_detail_page.dart';
import 'rumah_list_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  Stat overall = const Stat(total: 0, positif: 0, aman: 0);
  List<RtStat> perRt = [];
  List<Pemeriksaan> terbaru = [];
  String kader = '';
  String wilayah = '';
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final List<Rumah> rumah = await DatabaseService.getRumah();
      final rts = await DatabaseService.getRt();
      final recent = await DatabaseService.getPemeriksaanTerbaru(5);
      final name = await StorageService.getName();
      final region = await StorageService.getRegion();
      if (!mounted) return;
      setState(() {
        overall = Stat.from(rumah);
        perRt = [
          for (final rt in rts)
            RtStat(rt, Stat.from(rumah.where((r) => r.rtId == rt.id))),
        ];
        terbaru = recent;
        kader = name;
        wilayah = region;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memuat data: $e')));
    }
  }

  Future<void> newInspection() async {
    final ok = await startInspection(context);
    if (ok) await load();
  }

  Future<void> openRt(KelompokRt rt) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RumahListPage(rt: rt)),
    );
    await load();
  }

  Future<void> openRumah(int id) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RumahDetailPage(rumahId: id)),
    );
    await load();
  }

  Widget statGrid(Stat s) {
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 760 ? 3 : 2;
        return GridView(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            mainAxisExtent: 154,
          ),
          children: [
            SummaryCard(
              title: 'Total Rumah',
              value: '${s.total}',
              icon: Icons.home_work,
              color: Colors.blue,
            ),
            SummaryCard(
              title: 'Sudah Diperiksa',
              value: '${s.diperiksa}',
              icon: Icons.fact_check,
              color: Colors.teal,
            ),
            SummaryCard(
              title: 'Belum Diperiksa',
              value: '${s.belum}',
              icon: Icons.pending_actions,
              color: Colors.blueGrey,
            ),
            SummaryCard(
              title: 'Rumah Positif',
              value: '${s.positif}',
              icon: Icons.warning_amber,
              color: Colors.red,
              subtitle: '${s.persenPositif.toStringAsFixed(1)}% dari diperiksa',
            ),
            SummaryCard(
              title: 'Rumah Aman',
              value: '${s.aman}',
              icon: Icons.verified,
              color: Colors.green,
            ),
            SummaryCard(
              title: 'Persentase Diperiksa',
              value: '${s.persen.toStringAsFixed(1)}%',
              icon: Icons.analytics,
              color: Colors.orange,
            ),
            SummaryCard(
              title: 'ABJ Wilayah',
              value: '${s.abj.toStringAsFixed(1)}%',
              icon: Icons.health_and_safety,
              color: s.abj >= Stat.abjTargetPercent
                  ? Colors.green
                  : Colors.orange,
              subtitle:
                  'Target minimal ${Stat.abjTargetPercent.toStringAsFixed(0)}%',
            ),
          ],
        );
      },
    );
  }

  Widget rtCard(RtStat item) {
    final s = item.stat;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => openRt(item.rt),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer
                          .withAlpha(150),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.groups,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.rt.label,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${s.persen.toStringAsFixed(0)}%',
                      style: TextStyle(
                        color: Theme.of(context)
                            .colorScheme
                            .onSecondaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  item.rt.wilayahNama,
                  style: TextStyle(fontSize: 12, color: muted),
                ),
              ),
              const SizedBox(height: 16),
              LinearProgressIndicator(
                value: s.total == 0 ? 0 : s.diperiksa / s.total,
                minHeight: 7,
                borderRadius: BorderRadius.circular(10),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _rtMetric('Rumah', s.total, muted),
                  _rtMetric('Diperiksa', s.diperiksa, muted),
                  _rtMetric('Belum', s.belum, muted),
                  _rtMetric('Positif', s.positif, Colors.red),
                  _rtMetric(
                    'ABJ',
                    s.abj,
                    s.abj >= Stat.abjTargetPercent
                        ? Colors.green
                        : Colors.orange,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rtMetric(String label, num value, Color color) => RichText(
    text: TextSpan(
      style: TextStyle(fontSize: 12, color: color),
      children: [
        TextSpan(
          text: '${value is double ? '${value.toStringAsFixed(1)}%' : value} ',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        TextSpan(text: label),
      ],
    ),
  );

  Widget welcomeCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 620;
        final message = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'RINGKASAN HARI INI',
              style: TextStyle(
                color: Colors.white.withAlpha(190),
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Halo, ${kader.isEmpty ? 'Kader' : kader}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              wilayah.isEmpty
                  ? 'Pantau pemeriksaan jentik di wilayah Anda.'
                  : 'Pantau pemeriksaan jentik di $wilayah.',
              style: TextStyle(color: Colors.white.withAlpha(220)),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: newInspection,
              icon: const Icon(Icons.add),
              label: const Text('Catat pemeriksaan'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: scheme.primary,
              ),
            ),
          ],
        );
        final illustration = Container(
          width: 112,
          height: 112,
          margin: EdgeInsets.only(
            left: compact ? 0 : 24,
            top: compact ? 18 : 0,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(30),
            borderRadius: BorderRadius.circular(32),
          ),
          child: const Icon(
            Icons.health_and_safety_outlined,
            color: Colors.white,
            size: 62,
          ),
        );
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [scheme.primary, scheme.tertiary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(26),
          ),
          child: compact
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    message,
                    Align(
                      alignment: Alignment.centerRight,
                      child: illustration,
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: message),
                    illustration,
                  ],
                ),
        );
      },
    );
  }

  Widget sectionTitle(String title, String subtitle) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 13,
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang data',
            icon: const Icon(Icons.refresh),
            onPressed: load,
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ContentWidth(
              child: RefreshIndicator(
                onRefresh: load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                  children: [
                    welcomeCard(context),
                    const SizedBox(height: 28),
                    sectionTitle(
                      'Ringkasan pemeriksaan',
                      'Gambaran kondisi rumah dan tindak lanjut pemeriksaan.',
                    ),
                    statGrid(overall),
                    const SizedBox(height: 30),
                    sectionTitle(
                      'Pemantauan per RT',
                      'Perkembangan pemeriksaan di setiap kelompok.',
                    ),
                    if (perRt.isEmpty)
                      const EmptyState(
                        icon: Icons.groups_outlined,
                        message:
                            'Belum ada kelompok RT.\nMulai dari tab Wilayah.',
                      ),
                    if (perRt.isNotEmpty)
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final columns = constraints.maxWidth >= 780 ? 2 : 1;
                          final width =
                              (constraints.maxWidth - (columns - 1) * 16) /
                              columns;
                          return Wrap(
                            spacing: 16,
                            runSpacing: 16,
                            children: [
                              for (final item in perRt)
                                SizedBox(width: width, child: rtCard(item)),
                            ],
                          );
                        },
                      ),
                    const SizedBox(height: 30),
                    sectionTitle(
                      'Pemeriksaan terbaru',
                      'Aktivitas pemeriksaan yang baru dicatat.',
                    ),
                    if (terbaru.isEmpty)
                      const EmptyState(
                        icon: Icons.history_toggle_off,
                        message: 'Belum ada pemeriksaan.',
                      ),
                    for (final p in terbaru)
                      Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          onTap: () => openRumah(p.rumahId),
                          leading: CircleAvatar(
                            backgroundColor:
                                (p.positif ? Colors.red : Colors.green)
                                    .withAlpha(40),
                            child: Icon(
                              p.positif ? Icons.warning : Icons.check_circle,
                              color: p.positif ? Colors.red : Colors.green,
                            ),
                          ),
                          title: Text(
                            p.pemilik,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${p.rtNama} • ${formatTanggal(p.tanggal)}\n'
                            '${p.jumlahPositif}/${p.jumlahWadah} wadah positif',
                          ),
                          isThreeLine: true,
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}

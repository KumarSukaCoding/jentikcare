import "package:material_ui/material_ui.dart";

import "../services/auth_service.dart";
import "../services/firestore_migration_service.dart";
import "../services/firestore_sync_service.dart";
import "../services/storage_service.dart";
import "../utils/app_theme.dart";

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final formKey = GlobalKey<FormState>();
  final nama = TextEditingController();
  final wilayah = TextEditingController();
  bool _isMigrating = false;
  int _migrationCompleted = 0;
  int _migrationTotal = 0;
  String _migrationStatus = "";

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    nama.text = await StorageService.getName();
    wilayah.text = await StorageService.getRegion();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    nama.dispose();
    wilayah.dispose();
    super.dispose();
  }

  Future<void> saveProfile() async {
    if (!formKey.currentState!.validate()) return;
    await StorageService.saveProfile(nama.text.trim(), wilayah.text.trim());
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("Profil disimpan.")));
  }

  Future<void> setTheme(ThemeMode mode) async {
    themeNotifier.value = mode;
    await StorageService.saveThemeMode(mode);
  }

  Future<void> migrateLocalData() async {
    final user = AuthService.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Silakan login untuk migrasi data.")),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Migrasikan data lokal?"),
        content: Text(
          "Semua data SQLite di perangkat ini akan disalin ke akun "
          "${user.email ?? 'Firebase'} dan tetap disimpan di perangkat. "
          "Pastikan akun ini pemilik data. Migrasi membutuhkan internet. "
          "Foto rumah dan RT akan diunggah ke Firebase Storage.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Batal"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Migrasikan"),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _isMigrating = true;
      _migrationCompleted = 0;
      _migrationTotal = 0;
      _migrationStatus = "Menyiapkan data...";
    });

    try {
      final result = await FirestoreMigrationService.migrateLocalData(
        onProgress: (completed, total, collection) {
          if (!mounted) return;
          setState(() {
            _migrationCompleted = completed;
            _migrationTotal = total;
            _migrationStatus = "Mengirim $collection: $completed dari $total";
          });
        },
      );
      if (!mounted) return;
      final message = result.total == 0
          ? "Tidak ada data lokal untuk dimigrasikan."
          : "Migrasi selesai: ${result.wilayah} wilayah, "
                "${result.kelompokRt} RT, ${result.rumah} rumah, "
                "${result.pemeriksaan} pemeriksaan.";
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Migrasi gagal: $error")));
    } finally {
      if (mounted) {
        setState(() {
          _isMigrating = false;
          _migrationStatus = "";
        });
      }
    }
  }

  Future<void> downloadCloudData() async {
    final user = AuthService.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Silakan login untuk mengunduh data.")),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Unduh data dari Firebase?"),
        content: Text(
          "Data milik ${user.email ?? 'akun ini'} yang belum ada di "
          "perangkat akan disalin ke SQLite. Data lokal yang sudah ada "
          "tidak akan ditimpa.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Batal"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Unduh"),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _isMigrating = true;
      _migrationTotal = 0;
      _migrationStatus = "Mengambil data dari Firebase...";
    });
    try {
      final imported = await FirestoreSyncService.downloadMissingData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            imported == 0
                ? "Tidak ada data baru untuk diunduh."
                : "$imported data berhasil ditambahkan ke perangkat.",
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Unduh gagal: $error")));
    } finally {
      if (mounted) {
        setState(() {
          _isMigrating = false;
          _migrationStatus = "";
        });
      }
    }
  }

  Future<void> logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Keluar akun?"),
        content: const Text("Anda perlu login kembali untuk masuk."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Batal"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Keluar"),
          ),
        ],
      ),
    );
    if (ok == true) {
      await AuthService.logout();
      await StorageService.logout();
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, "/login", (r) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Pengaturan")),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            "Profil Kader",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Form(
            key: formKey,
            child: Column(
              children: [
                TextFormField(
                  controller: nama,
                  decoration: const InputDecoration(
                    labelText: "Nama Kader",
                    prefixIcon: Icon(Icons.person),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? "Nama wajib diisi"
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: wilayah,
                  decoration: const InputDecoration(
                    labelText: "Wilayah Pemeriksaan",
                    prefixIcon: Icon(Icons.location_on),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? "Wilayah wajib diisi"
                      : null,
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  onPressed: saveProfile,
                  icon: const Icon(Icons.save),
                  label: const Text("Simpan Profil"),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            "Migrasi Data ke Firebase",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            "Salin data SQLite perangkat ini ke Firestore. Data lokal tidak "
            "dihapus. Foto lokal ikut diunggah ke Firebase Storage; Firestore "
            "menyimpan path foto, bukan data gambar.",
          ),
          if (_isMigrating) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: _migrationTotal == 0
                  ? null
                  : _migrationCompleted / _migrationTotal,
            ),
            const SizedBox(height: 6),
            Text(_migrationStatus),
          ],
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: _isMigrating ? null : migrateLocalData,
            icon: const Icon(Icons.cloud_upload_outlined),
            label: Text(
              _isMigrating
                  ? "Mengirim data dan foto..."
                  : "Kirim data dan foto ke Firebase",
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _isMigrating ? null : downloadCloudData,
            icon: const Icon(Icons.cloud_download_outlined),
            label: const Text("Unduh data baru dari Firebase"),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
          const SizedBox(height: 28),
          const Text(
            "Tema Aplikasi",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: themeNotifier,
            builder: (_, mode, _) => SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode),
                  label: Text("Terang"),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode),
                  label: Text("Gelap"),
                ),
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.phone_android),
                  label: Text("Sistem"),
                ),
              ],
              selected: {mode},
              onSelectionChanged: (s) => setTheme(s.first),
            ),
          ),
          const SizedBox(height: 20),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.info_outline),
            title: const Text("Informasi Aplikasi"),
            subtitle: const Text("JentikCare v3.0.0"),
            onTap: () => showAboutDialog(
              context: context,
              applicationName: "JentikCare",
              applicationVersion: "3.0.0",
              applicationIcon: const Icon(Icons.pest_control, size: 40),
              children: const [
                Text(
                  "Aplikasi pendataan dan monitoring pemeriksaan jentik "
                  "nyamuk untuk kader. Data utama disimpan secara lokal; "
                  "migrasi ke Firebase dapat dilakukan dari Pengaturan.",
                ),
              ],
            ),
          ),
          const Divider(),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text(
              "Keluar Akun",
              style: TextStyle(color: Colors.red),
            ),
            onTap: logout,
          ),
        ],
      ),
    );
  }
}

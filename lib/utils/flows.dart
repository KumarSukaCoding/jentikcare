import 'package:material_ui/material_ui.dart';
import '../models/rumah.dart';
import '../screens/pemeriksaan_form_page.dart';
import '../screens/rumah_list_page.dart';

/// Alur "pemeriksaan cepat": pilih rumah, lalu isi form pemeriksaan.
/// Mengembalikan true jika pemeriksaan tersimpan.
Future<bool> startInspection(BuildContext context, {int? initialWadah}) async {
  final rumah = await Navigator.push<Rumah>(
    context,
    MaterialPageRoute(builder: (_) => const RumahListPage(pickMode: true)),
  );
  if (rumah == null || !context.mounted) return false;
  final ok = await Navigator.push<bool>(
    context,
    MaterialPageRoute(
      builder: (_) =>
          PemeriksaanFormPage(rumah: rumah, initialWadah: initialWadah),
    ),
  );
  return ok == true;
}

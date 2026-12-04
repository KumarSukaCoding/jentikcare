import 'kelompok_rt.dart';
import 'rumah.dart';

class Stat {
  static const double abjTargetPercent = 95;

  final int total;
  final int positif;
  final int aman;

  const Stat({required this.total, required this.positif, required this.aman});

  factory Stat.from(Iterable<Rumah> list) {
    var total = 0, positif = 0, aman = 0;
    for (final r in list) {
      total++;
      if (r.status == StatusRumah.positif) positif++;
      if (r.status == StatusRumah.aman) aman++;
    }
    return Stat(total: total, positif: positif, aman: aman);
  }

  int get diperiksa => positif + aman;
  int get belum => total - diperiksa;
  double get persen => total == 0 ? 0 : diperiksa / total * 100;
  double get persenPositif => diperiksa == 0 ? 0 : positif / diperiksa * 100;
  double get abj => diperiksa == 0 ? 0 : aman / diperiksa * 100;
}

class RtStat {
  final KelompokRt rt;
  final Stat stat;
  const RtStat(this.rt, this.stat);
}

import 'package:material_ui/material_ui.dart';
import '../models/rumah.dart';

Color statusColor(StatusRumah s) {
  switch (s) {
    case StatusRumah.belum:
      return Colors.blueGrey;
    case StatusRumah.aman:
      return Colors.green;
    case StatusRumah.positif:
      return Colors.red;
  }
}

IconData statusIcon(StatusRumah s) {
  switch (s) {
    case StatusRumah.belum:
      return Icons.pending_actions;
    case StatusRumah.aman:
      return Icons.check_circle;
    case StatusRumah.positif:
      return Icons.warning;
  }
}

class StatusChip extends StatelessWidget {
  final StatusRumah status;
  const StatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final c = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withAlpha(35),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(statusIcon(status), size: 14, color: c),
          const SizedBox(width: 4),
          Text(status.label,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.bold, color: c)),
        ],
      ),
    );
  }
}

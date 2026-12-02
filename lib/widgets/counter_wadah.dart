import "package:material_ui/material_ui.dart";

/// Counter jumlah wadah. Jika [onUse] diisi, tombol "Gunakan hasil" tampil.
class CounterWadah extends StatefulWidget {
  final int initial;
  final ValueChanged<int>? onUse;
  final String useLabel;

  const CounterWadah({
    super.key,
    this.initial = 0,
    this.onUse,
    this.useLabel = "Gunakan hasil",
  });

  @override
  State<CounterWadah> createState() => _CounterWadahState();
}

class _CounterWadahState extends State<CounterWadah> {
  late int count = widget.initial;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text("Jumlah wadah saat ini",
            style: TextStyle(color: scheme.onSurfaceVariant)),
        const SizedBox(height: 8),
        Text("$count",
            style: const TextStyle(fontSize: 72, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.filledTonal(
              iconSize: 36,
              onPressed: count > 0 ? () => setState(() => count--) : null,
              icon: const Icon(Icons.remove),
            ),
            const SizedBox(width: 24),
            IconButton.filled(
              iconSize: 36,
              onPressed: () => setState(() => count++),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: () => setState(() => count = 0),
          icon: const Icon(Icons.restart_alt),
          label: const Text("Reset"),
        ),
        if (widget.onUse != null) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => widget.onUse!(count),
            icon: const Icon(Icons.input),
            label: Text(widget.useLabel),
            style:
                FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          ),
        ],
      ],
    );
  }
}

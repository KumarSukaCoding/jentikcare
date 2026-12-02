import 'package:material_ui/material_ui.dart';

import '../utils/flows.dart';
import '../widgets/counter_wadah.dart';
import 'dashboard_page.dart';
import 'rumah_list_page.dart';
import 'settings_page.dart';
import 'wilayah_page.dart';

/// Bottom navigation: Dashboard, Wilayah, Rumah, Counter, Pengaturan.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int index = 0;

  static const destinations = [
    NavigationDestination(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard),
      label: 'Dashboard',
    ),
    NavigationDestination(
      icon: Icon(Icons.map_outlined),
      selectedIcon: Icon(Icons.map),
      label: 'Wilayah',
    ),
    NavigationDestination(
      icon: Icon(Icons.home_work_outlined),
      selectedIcon: Icon(Icons.home_work),
      label: 'Rumah',
    ),
    NavigationDestination(
      icon: Icon(Icons.exposure),
      selectedIcon: Icon(Icons.exposure),
      label: 'Counter',
    ),
    NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings),
      label: 'Pengaturan',
    ),
  ];

  static const railDestinations = [
    NavigationRailDestination(
      icon: Icon(Icons.dashboard_outlined),
      selectedIcon: Icon(Icons.dashboard),
      label: Text('Dashboard'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.map_outlined),
      selectedIcon: Icon(Icons.map),
      label: Text('Wilayah'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.home_work_outlined),
      selectedIcon: Icon(Icons.home_work),
      label: Text('Rumah'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.exposure),
      selectedIcon: Icon(Icons.exposure),
      label: Text('Counter'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings),
      label: Text('Pengaturan'),
    ),
  ];

  Future<void> useCounter(int value) async {
    final ok = await startInspection(context, initialWadah: value);
    if (ok && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Pemeriksaan disimpan.')));
      setState(() => index = 0);
    }
  }

  Widget counterTab() {
    return Scaffold(
      appBar: AppBar(title: const Text('Counter Wadah')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: CounterWadah(
            useLabel: 'Pilih rumah & buat pemeriksaan',
            onUse: useCounter,
          ),
        ),
      ),
    );
  }

  Widget body() {
    switch (index) {
      case 0:
        return const DashboardPage();
      case 1:
        return const WilayahPage();
      case 2:
        return const RumahListPage();
      case 3:
        return counterTab();
      default:
        return const SettingsPage();
    }
  }

  Widget wideNavigation(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 252,
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(right: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 16, 20),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: Icon(Icons.pest_control, color: scheme.primary),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'JentikCare',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: NavigationRail(
                extended: true,
                minExtendedWidth: 252,
                groupAlignment: -1,
                selectedIndex: index,
                onDestinationSelected: (value) => setState(() => index = value),
                destinations: railDestinations,
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 19,
                    backgroundColor: scheme.primaryContainer,
                    child: Icon(Icons.person, color: scheme.primary, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Kader lapangan',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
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
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 900) {
          return Scaffold(
            body: Row(
              children: [
                wideNavigation(context),
                Expanded(child: body()),
              ],
            ),
          );
        }
        return Scaffold(
          body: body(),
          bottomNavigationBar: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: (value) => setState(() => index = value),
            destinations: destinations,
          ),
        );
      },
    );
  }
}

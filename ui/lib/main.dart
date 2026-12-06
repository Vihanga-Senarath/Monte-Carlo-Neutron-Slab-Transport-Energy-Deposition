// lib/main.dart
import 'package:material_ui/material_ui.dart';
import 'package:ui/theme/app_theme.dart';

import 'pages/simulation_dashboard_page.dart';

void main() {
  runApp(const NeutronTransportApp());
}

class NeutronTransportApp extends StatelessWidget {
  const NeutronTransportApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Neutron Slab Transport',
      theme: buildAppTheme(),
      home: const SimulationDashboardPage(),
    );
  }
}

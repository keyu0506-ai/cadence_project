import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/design_system/lavendays.dart';

import '../shared/widgets/cadence_bottom_navigation_bar.dart';
import '../features/schedule/today_plan.dart';

class CadenceShell extends ConsumerWidget {
  const CadenceShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(initializeTodayPlanProvider);
    return Scaffold(
      backgroundColor: Lavendays.canvas,
      body: SafeArea(child: navigationShell),
      bottomNavigationBar: CadenceBottomNavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: navigationShell.goBranch,
      ),
    );
  }
}

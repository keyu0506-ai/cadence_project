import 'package:flutter/material.dart';

import '../../core/widgets/lavendays_widgets.dart';

/// Shared navigation used by every authenticated app tab.
class CadenceBottomNavigationBar extends StatelessWidget {
  const CadenceBottomNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) => BottomNav(
    selectedIndex: selectedIndex,
    onSelected: onDestinationSelected,
    destinations: const [
      NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Today'),
      NavigationDestination(
        icon: Icon(Icons.calendar_today_outlined),
        label: 'Schedule',
      ),
      NavigationDestination(icon: Icon(Icons.bolt_outlined), label: 'Focus'),
      NavigationDestination(
        icon: Icon(Icons.add_a_photo_outlined),
        label: 'Capture',
      ),
      NavigationDestination(
        icon: Icon(Icons.person_outline_rounded),
        label: 'Profile',
      ),
    ],
  );
}

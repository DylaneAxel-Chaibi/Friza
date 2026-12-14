import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'inbox_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'sell_screen.dart';
import 'welcome_screen.dart';
import '../l10n/app_l10n.dart';

class Shell extends StatelessWidget {
  const Shell({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final pages = <Widget>[
      const HomeScreen(),
      s.loggedIn
          ? const InboxScreen()
          : GuestGate(
              icon: Icons.chat_bubble_outline,
              text: context.tr('gate_inbox')),
      s.loggedIn
          ? const SellScreen()
          : GuestGate(
              icon: Icons.add_circle_outline,
              text: context.tr('gate_sell')),
      s.loggedIn
          ? const ProfileScreen()
          : GuestGate(
              icon: Icons.person_outline, text: context.tr('gate_profile')),
    ];
    return Scaffold(
      body: IndexedStack(index: s.tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: s.tab,
        onDestinationSelected: (i) => s.update(() => s.tab = i),
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home, color: C.coral),
              label: context.tr('nav_home')),
          NavigationDestination(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.chat_bubble_outline),
                if (s.loggedIn && s.unreadNotificationsCount > 0)
                  Positioned(
                    top: -1,
                    right: -2,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Theme.of(context).colorScheme.surface,
                          width: 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            selectedIcon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.chat_bubble, color: C.coral),
                if (s.loggedIn && s.unreadNotificationsCount > 0)
                  Positioned(
                    top: -1,
                    right: -2,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Theme.of(context).colorScheme.surface,
                          width: 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            label: context.tr('nav_inbox'),
          ),
          NavigationDestination(
              icon: const Icon(Icons.add_circle_outline, size: 28),
              selectedIcon:
                  const Icon(Icons.add_circle, color: C.coral, size: 28),
              label: context.tr('nav_sell')),
          NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person, color: C.coral),
              label: context.tr('nav_profile')),
        ],
      ),
    );
  }
}

class GuestGate extends StatelessWidget {
  final IconData icon;
  final String text;
  const GuestGate({super.key, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 56, color: C.coral),
              const SizedBox(height: 16),
              Text(text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w600)),
              const SizedBox(height: 20),
              SizedBox(
                  width: 220,
                  child: FilledButton(
                      onPressed: () => showAuthSheet(context),
                      child: Text(context.tr('login_signup')))),
            ]),
          ),
        ),
      );
}

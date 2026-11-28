import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'inbox_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'sell_screen.dart';
import 'welcome_screen.dart';

class Shell extends StatelessWidget {
  const Shell({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final pages = <Widget>[
      const HomeScreen(),
      s.loggedIn ? const InboxScreen() : const GuestGate(icon: Icons.chat_bubble_outline, text: 'Log in to chat with buyers and sellers'),
      s.loggedIn ? const SellScreen() : const GuestGate(icon: Icons.add_circle_outline, text: 'Log in to list your first item'),
      s.loggedIn ? const ProfileScreen() : const GuestGate(icon: Icons.person_outline, text: 'Log in to see your profile'),
    ];
    return Scaffold(
      body: IndexedStack(index: s.tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: s.tab,
        onDestinationSelected: (i) => s.update(() => s.tab = i),
        destinations: [
          const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: C.coral), label: 'Home'),
          NavigationDestination(
            icon: Badge(isLabelVisible: s.loggedIn && s.unreadCount > 0, label: Text('${s.unreadCount}'), child: const Icon(Icons.chat_bubble_outline)),
            selectedIcon: const Icon(Icons.chat_bubble, color: C.coral),
            label: 'Inbox',
          ),
          const NavigationDestination(icon: Icon(Icons.add_circle_outline, size: 28), selectedIcon: Icon(Icons.add_circle, color: C.coral, size: 28), label: 'Sell'),
          const NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person, color: C.coral), label: 'Profile'),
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
              Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
              const SizedBox(height: 20),
              SizedBox(width: 220, child: FilledButton(onPressed: () => showAuthSheet(context), child: const Text('Log in / Sign up'))),
            ]),
          ),
        ),
      );
}

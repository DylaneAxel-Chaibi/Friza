import 'package:flutter/material.dart';
//import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'chat_screen.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});
  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  int _seg = 0;

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final unreadMsgs = s.conversations.fold<int>(0, (a, c) => a + c.unread);
    final unreadNotifs = s.notifications.where((n) => !n.read).length;
    return SafeArea(
      child: Column(children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Align(alignment: Alignment.centerLeft, child: Text('Inbox', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800))),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: C.beige, borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            _segment('Messages', 0, unreadMsgs),
            _segment('Notifications', 1, unreadNotifs),
          ]),
        ),
        const SizedBox(height: 8),
        Expanded(child: _seg == 0 ? _messages(s) : _notifications(s)),
      ]),
    );
  }

  Widget _segment(String label, int i, int badge) {
    final sel = _seg == i;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _seg = i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: sel ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: sel ? [BoxShadow(color: Colors.black.withAlpha(15), blurRadius: 6)] : null,
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: sel ? C.coral : C.muted)),
            if (badge > 0) ...[
              const SizedBox(width: 6),
              CircleAvatar(radius: 9, backgroundColor: C.coral, child: Text('$badge', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700))),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _messages(AppState s) {
    if (s.conversations.isEmpty) {
      return const Center(child: Text('No conversations yet', style: TextStyle(color: C.muted)));
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 4),
      itemCount: s.conversations.length,
      itemBuilder: (context, i) {
        final c = s.conversations[i];
        final last = c.messages.isEmpty ? 'Say hello 👋' : c.last.text;
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          leading: Avatar(name: c.otherName, path: c.otherAvatar, radius: 24),
          title: Text(c.otherName, style: TextStyle(fontWeight: c.unread > 0 ? FontWeight.w800 : FontWeight.w600)),
          subtitle: Text(last, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: c.unread > 0 ? C.text : C.muted)),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            if (c.unread > 0) ...[
              CircleAvatar(radius: 10, backgroundColor: C.coral, child: Text('${c.unread}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700))),
              const SizedBox(width: 8),
            ],
            ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 44, height: 44, child: NetImage(url: c.item.photos.first, icon: c.item.icon))),
          ]),
          onTap: () {
            s.markRead(c);
            Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(conv: c)));
          },
        );
      },
    );
  }

  Widget _notifications(AppState s) => ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 4),
        itemCount: s.notifications.length,
        itemBuilder: (context, i) {
          final n = s.notifications[i];
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            leading: CircleAvatar(radius: 22, backgroundColor: C.coral.withAlpha(28), child: Icon(n.icon, color: C.coral, size: 22)),
            title: Text(n.text, style: TextStyle(fontWeight: n.read ? FontWeight.w500 : FontWeight.w700)),
            subtitle: Text(n.time, style: const TextStyle(color: C.muted)),
            trailing: n.read ? null : const CircleAvatar(radius: 5, backgroundColor: C.coral),
            onTap: () => s.markNotificationRead(n),
          );
        },
      );
}

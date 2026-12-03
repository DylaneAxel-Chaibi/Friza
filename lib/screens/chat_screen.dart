import 'package:flutter/material.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/dialogs.dart';
import 'product_detail_screen.dart';

class ChatScreen extends StatefulWidget {
  final Conversation conv;
  const ChatScreen({super.key, required this.conv});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    AppScope.of(context).sendMessage(widget.conv, text);
    _ctrl.clear();
  }

  String _time(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    AppScope.of(context); // rebuild on new messages
    final c = widget.conv;
    final item = c.item;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(children: [
          Avatar(name: c.otherName, path: c.otherAvatar, radius: 16),
          const SizedBox(width: 10),
          Text(c.otherName),
        ]),
      ),
      body: Column(children: [
        GestureDetector(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductDetailScreen(item: item))),
          child: Container(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 52, height: 52, child: NetImage(url: item.photos.first, icon: item.icon))),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(dzd(item.price), style: const TextStyle(color: C.coral, fontWeight: FontWeight.w800)),
                ]),
              ),
              const Icon(Icons.chevron_right, color: C.muted),
            ]),
          ),
        ),
        Expanded(
          child: c.messages.isEmpty
              ? const Center(child: Text('Start the conversation 👋', style: TextStyle(color: C.muted)))
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  itemCount: c.messages.length,
                  itemBuilder: (_, i) => _bubble(context, c.messages[i]),
                ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 12, 8),
            child: Row(children: [
              IconButton(
                tooltip: 'Make an offer',
                icon: const Icon(Icons.local_offer_outlined, color: C.coral),
                onPressed: () => showOfferDialog(context, item, conv: c),
              ),
              Expanded(child: TextField(controller: _ctrl, onSubmitted: (_) => _send(), decoration: const InputDecoration(hintText: 'Message...'))),
              const SizedBox(width: 8),
              IconButton.filled(style: IconButton.styleFrom(backgroundColor: C.coral, minimumSize: const Size(48, 48)), icon: const Icon(Icons.send, size: 20), onPressed: _send),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _bubble(BuildContext context, ChatMessage m) {
    final me = m.fromMe;
    final fg = me ? Colors.white : C.text;
    return Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: me ? C.coral : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(me ? 18 : 4),
            bottomRight: Radius.circular(me ? 4 : 18),
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          if (m.offer != null) ...[
            Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.local_offer, size: 14, color: fg),
              const SizedBox(width: 6),
              Text('OFFER', style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1)),
            ]),
            const SizedBox(height: 2),
            Text(dzd(m.offer!), style: TextStyle(color: fg, fontSize: 20, fontWeight: FontWeight.w800)),
          ] else
            Text(m.text, style: TextStyle(color: fg, fontSize: 15)),
          const SizedBox(height: 4),
          Text(_time(m.time), style: TextStyle(color: fg.withAlpha(170), fontSize: 10)),
        ]),
      ),
    );
  }
}

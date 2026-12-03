import 'package:flutter/material.dart';
import '../data/mock_data.dart';
import '../models/models.dart';

class AppState extends ChangeNotifier {
  AppState() {
    items = MockData.items();
    conversations = MockData.conversations(items);
    notifications = MockData.notifications();
    orders = MockData.orders();
  }

  late List<Item> items;
  late List<Conversation> conversations;
  late List<AppNotification> notifications;
  late List<Order> orders;
  final Set<String> favorites = {};
  final Map<String, List<Comment>> _comments = {};
  int _replyCount = 0;

  bool loggedIn = false;
  bool guest = false;
  int tab = 0;

  UserProfile user = const UserProfile(
  id: 'me',
  name: 'Sara M.',
  username: '@sara.m',
  bio: 'Secondhand fashion lover in Algiers ✨',
  wilaya: '16 - Alger (Sidi Abdellah)',
);

// Read-only shims so existing code (comments, sell screen) keeps working.
String get userName => user.name;
String get bio => user.bio;

void updateProfile({
  String? name,
  String? username,
  String? bio,
  String? wilaya,
  String? phone,
  String? avatarPath,
  bool removeAvatar = false,
}) {
  user = user.copyWith(
    name: name,
    username: username,
    bio: bio,
    wilaya: wilaya,
    phone: phone,
    avatarPath: avatarPath,
    removeAvatar: removeAvatar,
  );
  // Keep every listing owned by the user in sync (cards, detail, chat banner).
  for (final i in items) {
    if (i.mine) {
      i.seller = user.name;
      i.sellerAvatar = user.avatarPath;
    }
  }
  notifyListeners();
}
  int followers = 214;
  int following = 98;

  // Feed filters
  String query = '';
  String? category;
  String? subcategory;
  Set<String> sizes = {};
  Set<String> conditions = {};
  String? location;
  String sort = 'Newest';

  void update(VoidCallback fn) {
    fn();
    notifyListeners();
  }

  // ---- auth ----
  void logIn() => update(() {
        loggedIn = true;
        guest = false;
      });
  void continueAsGuest() => update(() => guest = true);
  void logOut() => update(() {
        loggedIn = false;
        guest = false;
        tab = 0;
      });

  // ---- feed ----
  int get activeFilters =>
      (category != null ? 1 : 0) +
      (sizes.isNotEmpty ? 1 : 0) +
      (conditions.isNotEmpty ? 1 : 0) +
      (location != null ? 1 : 0) +
      (sort != 'Newest' ? 1 : 0);

  List<Item> get feed {
    final q = query.trim().toLowerCase();
    final list = items.where((i) {
      if (i.sold) return false;
      if (q.isNotEmpty &&
          !(i.title.toLowerCase().contains(q) ||
              i.brand.toLowerCase().contains(q) ||
              i.description.toLowerCase().contains(q))) {
        return false;
      }
      if (category != null && i.category != category) return false;
      if (subcategory != null && i.subcategory != subcategory) return false;
      if (sizes.isNotEmpty && !sizes.contains(i.size)) return false;
      if (conditions.isNotEmpty && !conditions.contains(i.condition)) return false;
      if (location != null && i.location != location) return false;
      return true;
    }).toList();
    if (sort == 'Price: Low to High') list.sort((a, b) => a.price.compareTo(b.price));
    return list;
  }

  List<Item> get myItems => items.where((i) => i.mine).toList();
  List<Item> get favoriteItems => items.where((i) => favorites.contains(i.id)).toList();

  void addItem(Item item) {
    items.insert(0, item);
    tab = 0;
    notifyListeners();
  }

  void toggleFavorite(Item item) {
    if (favorites.remove(item.id)) {
      item.likes--;
    } else {
      favorites.add(item.id);
      item.likes++;
    }
    notifyListeners();
  }

  // ---- comments ----
  List<Comment> commentsFor(Item i) => _comments.putIfAbsent(
        i.id,
        () => const [Comment('Yasmine', 'Is this still available?'), Comment('Nadia', 'Love this! Great price.')]
            .take(i.comments > 1 ? 2 : i.comments)
            .toList(),
      );

  void addComment(Item i, String text) {
    commentsFor(i).add(Comment(userName, text));
    i.comments++;
    notifyListeners();
  }

  // ---- inbox ----
  int get unreadCount =>
      conversations.fold<int>(0, (a, c) => a + c.unread) + notifications.where((n) => !n.read).length;

  Conversation openConversation(Item item) {
    for (final c in conversations) {
      if (c.item.id == item.id) return c;
    }
    final c = Conversation(id: 'c${DateTime.now().microsecondsSinceEpoch}', other: item.seller, item: item, messages: []);
    conversations.insert(0, c);
    return c;
  }

  void markRead(Conversation c) {
    c.unread = 0;
    notifyListeners();
  }

  void markNotificationRead(AppNotification n) {
    n.read = true;
    notifyListeners();
  }

  void sendMessage(Conversation c, String text, {int? offer}) {
    c.messages.add(ChatMessage(text: text, fromMe: true, time: DateTime.now(), offer: offer));
    conversations.remove(c);
    conversations.insert(0, c);
    notifyListeners();
    _autoReply(c, offer != null);
  }

  void _autoReply(Conversation c, bool wasOffer) {
    Future.delayed(const Duration(milliseconds: 1400), () {
      const texts = ['Thanks for your message! 😊', 'Yes, it is still available.', 'I can meet this weekend, does that work?'];
      final n = _replyCount++;
      final reply = wasOffer
          ? (n.isEven ? "Deal! Let's meet in ${c.item.location} for the handover 🤝" : 'Thanks for the offer, could you meet me in the middle?')
          : texts[n % texts.length];
      c.messages.add(ChatMessage(text: reply, fromMe: false, time: DateTime.now()));
      notifyListeners();
    });
  }

  // ---- orders ----
  void placeOrder(Item item) {
    item.sold = true;
    orders.insert(0, Order(item: item, date: DateTime.now()));
    notifyListeners();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child}) : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}

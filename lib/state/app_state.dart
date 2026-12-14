import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/listings_cubit.dart';
import '../cubits/locale_cubit.dart';
import '../l10n/app_l10n.dart';
import '../models/models.dart';

/// Facade over the three Cubits with the same API the screens already use.
class AppState {
  AppState(this._a, this._l, this._loc);
  final AuthCubit _a;
  final ListingsCubit _l;
  final LocaleCubit _loc;

  // auth / profile
  bool get loggedIn => _a.state.loggedIn;
  bool get guest => _a.state.guest;
  bool get online => _a.state.online;
  UserProfile get user => _a.state.user;
  String get userName => user.name;
  String get bio => user.bio;
  String get sellerId => _a.sellerId;

  Future<String?> authenticate({required String email, required String password, String name = '', bool signUp = false}) =>
      _a.authenticate(email: email, password: password, name: name, signUp: signUp);

  void logIn() => _a.logIn();
  void continueAsGuest() => _a.continueAsGuest();
  void restoreSession() => _a.restoreSession();
  Future<void> logOut() async {
    _l.tab = 0;
    await _a.logOut();
  }

  Future<void> updateProfile({
    String? name,
    String? username,
    String? bio,
    String? wilaya,
    String? phone,
    String? avatarPath,
    Uint8List? avatarBytes,
    bool removeAvatar = false,
  }) =>
      _a.updateProfile(
        name: name,
        username: username,
        bio: bio,
        wilaya: wilaya,
        phone: phone,
        avatarPath: avatarPath,
        avatarBytes: avatarBytes,
        removeAvatar: removeAvatar,
      );

  // locale
  Locale get locale => _loc.state;
  AppL10n get l10n => AppL10n(_loc.state.languageCode);
  void setLocale(String code) => _loc.set(code);

  // ephemeral UI state (kept as settable fields so `s.update(() => s.category = x)` still works)
  void update(VoidCallback fn) {
    fn();
    _l.touch();
  }

  int get tab => _l.tab;
  set tab(int v) => _l.tab = v;
  String get query => _l.query;
  set query(String v) => _l.query = v;
  String? get category => _l.category;
  set category(String? v) => _l.category = v;
  String? get subcategory => _l.subcategory;
  set subcategory(String? v) => _l.subcategory = v;
  Set<String> get sizes => _l.sizes;
  set sizes(Set<String> v) => _l.sizes = v;
  Set<String> get conditions => _l.conditions;
  set conditions(Set<String> v) => _l.conditions = v;
  String? get location => _l.location;
  set location(String? v) => _l.location = v;
  String get sort => _l.sort;
  set sort(String v) => _l.sort = v;

  // data
  List<Item> get items => _l.state.items;
  List<Conversation> get conversations => _l.state.conversations;
  List<AppNotification> get notifications => _l.state.notifications;
  List<Order> get orders => _l.state.orders;
  Set<String> get favorites => _l.state.favorites;
  bool isLiked(String listingId) => _l.isLiked(listingId);
  List<Item> get feed => _l.feed;
  List<Item> bySeller(String? sellerId, String name) => _l.bySeller(sellerId, name);
  SellerStats sellerStats(String? sellerId, String name) => _l.statsForSeller(sellerId, name);
  Future<bool> loadSeller(String? sellerId) => _l.loadSeller(sellerId);
  List<Item> get myItems => _l.myItems;
  List<Item> get favoriteItems => _l.favoriteItems;
  Set<String> get following => _l.following;
  bool isFollowing(String? sellerId) => _l.isFollowing(sellerId);
  int followersFor(String? sellerId) => _l.followersFor(sellerId);
  int followingFor(String? userId) => _l.followingFor(userId);
  Future<bool> toggleFollow(String? sellerId) => _l.toggleFollow(sellerId);
  Future<void> loadFollowerCount(String? sellerId) =>
      _l.loadFollowerCount(sellerId);
  Future<void> loadFollowingCount(String? userId) =>
      _l.loadFollowingCount(userId);
  int get activeFilters => _l.activeFilters;
  int get unreadCount => _l.unreadCount;
  int get unreadNotificationsCount => _l.unreadNotificationsCount;

  Future<bool> syncRemote() => _l.syncRemote();
  Future<void> refreshMessages() => _l.refreshMessages();
  Future<void> refreshOrders() => _l.refreshOrders();
  Future<void> refreshNotifications() => _l.refreshNotifications();
  void replaceNotificationsFromRows(
    List<Map<String, dynamic>> rows, {
    required String? userId,
  }) =>
      _l.replaceNotificationsFromRows(rows, userId: userId);
  void clearNotificationState() => _l.clearNotificationState();
  Future<void> clearLocalCache() => _l.clearLocalCache();
  Future<String?> addItem(Item item) => _l.addItem(item);
  Future<bool> deleteListing(Item item) => _l.deleteListing(item);
  void toggleFavorite(Item item) => _l.toggleFavorite(item);
  List<Comment> commentsFor(Item i) => _l.commentsFor(i);
  Future<List<Comment>> loadComments(Item i) => _l.loadComments(i);
  Future<void> addComment(Item i, String text) => _l.addComment(i, text, userName);
  Future<bool> deleteComment(Item item, Comment comment) => _l.deleteComment(item, comment);
  Conversation openConversation(Item item) => _l.openConversation(item);
  void markRead(Conversation c) => _l.markRead(c);
  void markNotificationRead(AppNotification n) => _l.markNotificationRead(n);
  Future<void> deleteNotification(AppNotification n) => _l.deleteNotification(n);
  Future<void> clearNotifications() => _l.clearNotifications();
  Future<void> sendMessage(Conversation c, String text, {int? offer}) => _l.sendMessage(c, text, offer: offer);
  Future<void> placeOrder(Item item) => _l.placeOrder(item);
  Future<void> sendOffer(Conversation c, int price) => _l.sendOffer(c, price);
  Future<void> respondToOffer(Conversation c, ChatMessage message, String status) => _l.respondToOffer(c, message, status);
  Future<void> confirmCashHandover(Order order, Conversation c) => _l.confirmCashHandover(order, c);
  Future<List<Review>> fetchReviewsForSeller(String sellerId) => _l.fetchReviewsForSeller(sellerId);
  Future<bool> hasReviewedOrder(String orderId) => _l.hasReviewedOrder(orderId);
  Future<Review> submitReview({required Order order, required int rating, required String comment}) =>
      _l.submitReview(order: order, rating: rating, comment: comment);
}

/// Place below MultiBlocProvider. Any Cubit emission rebuilds widgets that called AppScope.of(context).
class AppScope extends StatelessWidget {
  const AppScope({super.key, required this.child});
  final Widget child;

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Scope>()!.state;

  @override
  Widget build(BuildContext context) {
    final facade = AppState(context.read<AuthCubit>(), context.read<ListingsCubit>(), context.read<LocaleCubit>());
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (_, a) => BlocBuilder<ListingsCubit, ListingsState>(
        builder: (_, l) => BlocBuilder<LocaleCubit, Locale>(
          builder: (_, loc) => _Scope(state: facade, auth: a, listings: l, locale: loc, child: child),
        ),
      ),
    );
  }
}

class _Scope extends InheritedWidget {
  const _Scope({required this.state, required this.auth, required this.listings, required this.locale, required super.child});
  final AppState state;
  final AuthState auth;
  final ListingsState listings;
  final Locale locale;

  @override
  bool updateShouldNotify(_Scope old) =>
      !identical(auth, old.auth) || !identical(listings, old.listings) || locale != old.locale;
}

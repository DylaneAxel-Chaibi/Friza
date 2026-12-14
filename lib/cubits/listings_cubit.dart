import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../db/friza_db.dart';
import '../models/models.dart';
import '../services/backend_service.dart';
import 'auth_cubit.dart';

class ListingsState {
  final List<Item> items;
  final List<Conversation> conversations;
  final List<AppNotification> notifications;
  final List<Order> orders;
  final Set<String> favorites;
  final int rev;

  ListingsState({
    required this.items,
    required this.conversations,
    required this.notifications,
    required this.orders,
    required this.favorites,
    required this.rev,
  });

  ListingsState bump() => ListingsState(
        items: items,
        conversations: conversations,
        notifications: notifications,
        orders: orders,
        favorites: favorites,
        rev: rev + 1,
      );

  ListingsState withNotifications(List<AppNotification> value) =>
      ListingsState(
        items: items,
        conversations: conversations,
        notifications: value,
        orders: orders,
        favorites: favorites,
        rev: rev + 1,
      );
}

class SellerStats {
  final int active;
  final int sold;
  final int total;
  const SellerStats({required this.active, required this.sold, required this.total});
}

class ListingsCubit extends Cubit<ListingsState> {
  ListingsCubit(this._db, this._auth)
      : super(ListingsState(
          items: [],
          conversations: [],
          notifications: [],
          orders: [],
          favorites: <String>{},
          rev: 0,
        )) {
    // Keep seller name/avatar on the user's own listings in sync with edits.
    _sub = _auth.stream.map((s) => s.user).distinct(identical).listen(_syncSeller);
    // Reload after sign-in and clear account-scoped state after sign-out.
    _loginSub = _auth.stream
        .map((s) => s.loggedIn ? s.user.id : null)
        .distinct()
        .listen((userId) {
      if (userId == null) {
        _resetSession();
      } else {
        unawaited(load());
      }
    });
  }

  final FrizaDb _db;
  final AuthCubit _auth;
  final _be = BackendService.instance;

  late final StreamSubscription<UserProfile> _sub;
  late final StreamSubscription<String?> _loginSub;

  /// Comments are session-only until a moderation table exists. Nothing is
  /// seeded: a fresh install starts with an empty list.
  final Map<String, List<Comment>> _comments = {};

  // Ephemeral UI state (not persisted): navigation + feed filters.
  int tab = 0;
  String query = '';
  String? category;
  String? subcategory;
  Set<String> sizes = {};
  Set<String> conditions = {};
  String? location;
  String sort = 'Newest';

  /// Followed seller ids, mirrored in SQLite and (when online) Supabase.
  final Set<String> following = <String>{};
  final Map<String, int> _followerCounts = <String, int>{};
  final Map<String, int> _followingCounts = <String, int>{};
  final Set<String> _deletedListingIds = <String>{};

  @override
  Future<void> close() {
    _sub.cancel();
    _loginSub.cancel();
    return super.close();
  }

  void touch() => emit(state.bump());

  /// Loads whatever is already in SQLite. A fresh install stays empty.
  Future<void> load() async {
    final items = await _db.loadItems();
    final byId = {for (final i in items) i.id: i};
    following
      ..clear()
      ..addAll(await _db.loadFollows());
    emit(ListingsState(
      items: items,
      conversations: await _db.loadConversations(byId),
      notifications: <AppNotification>[],
      orders: await _db.loadOrders(byId),
      favorites: await _db.loadFavorites(),
      rev: 1,
    ));
    _syncSeller(_auth.state.user);
    unawaited(syncRemote()); // non-blocking, the UI already shows local data
    unawaited(_syncFollows());
  }

  /// Pull public listings (local copy wins), cache them in SQLite, and retry
  /// unpublished own listings. Returns false when the cloud is unreachable.
  Future<bool> syncRemote() async {
    final listingsFuture = _be.fetchListings();
    final commentsFuture = _be.fetchCommentRows();
    final rows = await listingsFuture;
    if (rows == null || isClosed) return false; // offline -> SQLite data only
    final commentRows = await commentsFuture;
    final commentCounts = <String, int>{};
    if (commentRows != null) {
      for (final row in commentRows) {
        final listingId = row['listing_id']?.toString();
        if (listingId == null || listingId.isEmpty) continue;
        commentCounts.update(listingId, (count) => count + 1, ifAbsent: () => 1);
      }
    }
    final known = {for (final i in state.items) i.id: i};
    final fresh = <Item>[];
    var changed = false;
    for (final r in rows) {
      final remote = _be.itemFromRow(r);
      if (commentRows != null) {
        remote.comments = commentCounts[remote.id] ?? 0;
      }
      final local = known[remote.id];
      if (local == null) {
        fresh.add(remote);
        await _db.saveItem(remote);
      } else {
        var row = false;
        if ((remote.isSold && !local.isSold) ||
            local.mine != remote.mine ||
            local.likes != remote.likes ||
            local.comments != remote.comments ||
            local.status != remote.status ||
            local.buyerId != remote.buyerId) {
          local.sold = local.isSold || remote.isSold;
          local.status = local.sold ? 'sold' : remote.status;
          local.buyerId = remote.buyerId ?? local.buyerId;
          local.mine = remote.mine;
          local.likes = remote.likes;
          local.comments = remote.comments;
          row = true;
        }
        if (remote.photos.isNotEmpty &&
            remote.photos.every((p) => p.startsWith('http')) &&
            local.photos.join('|') != remote.photos.join('|')) {
          local.photos = List<String>.from(remote.photos);
          row = true;
        }
        if (!local.mine && _copySeller(local, remote)) row = true;
        if (row) {
          await _db.saveItem(local);
          changed = true;
        }
      }
    }
    if (fresh.isNotEmpty) state.items.insertAll(0, fresh);
    final remoteIds = {for (final r in rows) '${r['id']}'};
    for (final i in state.items.where(
      (i) => _isMine(i) && i.id.startsWith('u') && !remoteIds.contains(i.id),
    )) {
      try {
        if (await _be.publish(i, _auth.state.user)) {
          await _db.saveItem(i);
        }
      } catch (e) {
        // Background sync: log and keep the local copy for the next attempt.
        debugPrint('publish failed for ${i.id}: $e');
      }
    }
    if (!isClosed && (fresh.isNotEmpty || changed)) touch();
    unawaited(_syncLikes());
    unawaited(_syncOrders());
    unawaited(_syncMessages());
    unawaited(_syncNotifications());
    return true;
  }

  Future<void> _syncLikes() async {
    final rows = await _be.fetchAllLikes();
    final me = _be.user?.id;
    if (rows == null || isClosed) return;

    final counts = <String, int>{};
    final liked = <String>{};
    for (final r in rows) {
      final lid = '${r['listing_id'] ?? ''}';
      final uid = '${r['user_id'] ?? ''}';
      if (lid.isEmpty) continue;
      counts[lid] = (counts[lid] ?? 0) + 1;
      if (me != null && uid == me) liked.add(lid);
    }

    for (final item in state.items) {
      final next = counts[item.id] ?? 0;
      if (item.likes != next) {
        item.likes = next;
        await _db.saveItem(item);
      }
    }

    if (me != null) {
      state.favorites
        ..clear()
        ..addAll(liked);
      await _db.replaceFavorites(liked);
    }
    if (!isClosed) touch();
  }

  Future<void> _syncOrders() async {
    final rows = await _be.fetchOrders();
    if (rows == null || isClosed) return;
    final byId = {for (final i in state.items) i.id: i};
    final synced = <Order>[];
    for (final r in rows) {
      final listingId = '${r['listing_id'] ?? ''}';
      final photo = (r['listing_photo'] as String?)?.trim() ?? '';
      final item = byId[listingId] ??
          Item(
            id: listingId,
            title: (r['listing_title'] as String?) ?? '',
            category: 'Women',
            size: 'M',
            condition: 'Good',
            location: (r['wilaya'] as String?) ?? '',
            price: (r['price'] as num?)?.toInt() ?? 0,
            photos: photo.isEmpty ? const [] : [photo],
            seller: (r['seller_name'] as String?) ?? '',
            sellerId: r['seller_id'] as String?,
            sold: true,
          );
      synced.add(Order(
        id: '${r['id'] ?? 'o${DateTime.now().microsecondsSinceEpoch}'}',
        item: item,
        date: DateTime.tryParse('${r['created_at'] ?? ''}') ?? DateTime.now(),
        status: (r['status'] as String?) ?? 'Awaiting cash handover',
        buyerId: r['buyer_id']?.toString(),
        sellerId: r['seller_id']?.toString(),
        buyerName: r['buyer_name']?.toString() ?? '',
      ));
    }
    state.orders
      ..clear()
      ..addAll(synced);
    await _db.replaceOrders(synced);
    if (!isClosed) touch();
  }

  Future<void> refreshMessages() => _syncMessages();
  Future<void> refreshOrders() => _syncOrders();
  Future<void> refreshNotifications() => _syncNotifications();

  Future<void> _syncMessages() async {
    final rows = await _be.fetchMessages();
    final me = _be.user?.id;
    if (rows == null || me == null || isClosed) return;

    final soldListingIds = await _be.fetchSoldListingIds() ?? <String>{};
    final activeListingIds = await _be.fetchListingIds();
    if (isClosed || _be.user?.id != me) return;
    final unavailableListingIds = <String>{
      ...soldListingIds,
      ..._deletedListingIds,
      for (final item in state.items)
        if (item.sold || item.status.toLowerCase() == 'sold') item.id,
    };
    if (activeListingIds != null) {
      unavailableListingIds.addAll(
        state.conversations
            .map((conversation) => conversation.item.id)
            .where((listingId) => !activeListingIds.contains(listingId)),
      );
      unavailableListingIds.addAll(
        rows
            .map((row) => '${row['listing_id'] ?? ''}')
            .where((listingId) => listingId.isNotEmpty && !activeListingIds.contains(listingId)),
      );
    }
    for (final listingId in unavailableListingIds) {
      await _db.deleteConversationsForListing(listingId);
    }

    final byId = {for (final i in state.items) i.id: i};
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final r in rows) {
      final listingId = '${r['listing_id'] ?? ''}';
      if (listingId.isNotEmpty && unavailableListingIds.contains(listingId)) continue;
      var tid = '${r['thread_id'] ?? ''}'.trim();
      if (tid.isEmpty) {
        final listingId = '${r['listing_id'] ?? ''}';
        final sId = '${r['sender_id'] ?? ''}';
        final rId = '${r['receiver_id'] ?? ''}';
        final pair = [sId, rId]..sort();
        tid = '${listingId}_${pair[0]}_${pair[1]}';
      }
      grouped.putIfAbsent(tid, () => []).add(r);
    }

    final threads = <Conversation>[];
    for (final entry in grouped.entries) {
      final list = entry.value;
      if (list.isEmpty) continue;
      final first = list.first;
      final listingId = '${first['listing_id'] ?? ''}';
      final item = byId[listingId] ??
          Item(
            id: listingId,
            title: listingId.isEmpty ? 'Listing' : 'Item #$listingId',
            category: 'Women',
            size: 'M',
            condition: 'Good',
            location: '',
            price: 0,
            photos: const [],
          );

      final isFirstFromMe = '${first['sender_id'] ?? ''}' == me;
      final otherId = isFirstFromMe
          ? '${first['receiver_id'] ?? ''}'
          : '${first['sender_id'] ?? ''}';
      final otherName = isFirstFromMe
          ? ((first['receiver_name'] as String?) ?? '').trim()
          : ((first['sender_name'] as String?) ?? '').trim();

      final msgs = <ChatMessage>[
        for (final r in list)
          ChatMessage(
            text: (r['content'] as String?) ?? '',
            fromMe: '${r['sender_id'] ?? ''}' == me,
            time: DateTime.tryParse('${r['created_at'] ?? ''}') ?? DateTime.now(),
            offer: (r['offer_price'] as num?)?.toInt() ?? (r['offer'] as num?)?.toInt(),
            messageType: r['message_type'] as String?,
            offerStatus: r['offer_status'] as String?,
            messageId: '${r['id'] ?? ''}',
            senderId: '${r['sender_id'] ?? ''}',
          ),
      ];

      threads.add(Conversation(
        id: entry.key,
        other: otherName.isNotEmpty ? otherName : item.seller,
        otherId: otherId.isEmpty ? null : otherId,
        item: item,
        messages: msgs,
      ));
    }

    threads.sort((a, b) {
      final ta = a.messages.isEmpty ? DateTime(0) : a.last.time;
      final tb = b.messages.isEmpty ? DateTime(0) : b.last.time;
      return tb.compareTo(ta);
    });

    state.conversations
      ..clear()
      ..addAll(threads);
    for (final c in threads) {
      await _db.saveConversation(c);
    }
    if (!isClosed) touch();
  }

  Future<void> _syncNotifications() async {
    final uid = _be.user?.id;
    if (uid == null) return;
    final rows = await _be.fetchNotifications();
    if (rows == null || isClosed || _be.user?.id != uid) return;
    replaceNotificationsFromRows(rows, userId: uid);
  }

  void replaceNotificationsFromRows(
    List<Map<String, dynamic>> rows, {
    required String? userId,
  }) {
    if (isClosed) return;
    if (userId != null && _be.user?.id != userId) return;
    final list = rows.map((r) {
      final type = r['type']?.toString().trim() ?? '';
      final title = r['title']?.toString() ?? 'Notification';
      final body = r['body']?.toString() ?? '';
      final createdAt = DateTime.tryParse(r['created_at']?.toString() ?? '');
      final reference = r['reference_id']?.toString();
      return AppNotification(
        id: r['id']?.toString(),
        type: type.isEmpty ? 'general' : type,
        referenceId: reference?.isEmpty == true ? null : reference,
        title: title,
        body: body,
        text: body.trim().isNotEmpty ? body.trim() : title,
        time: _notifTime(createdAt),
        icon: _notifIcon(type),
        read: r['is_read'] == true,
      );
    }).toList(growable: false);
    emit(state.withNotifications(list));
  }

  void clearNotificationState() {
    if (isClosed || state.notifications.isEmpty) return;
    emit(state.withNotifications(<AppNotification>[]));
  }

  static IconData _notifIcon(String type) {
    switch (type) {
      case 'like':
        return Icons.favorite;
      case 'comment':
        return Icons.chat_bubble_outline;
      case 'follow':
        return Icons.person_add_outlined;
      case 'message':
        return Icons.mail_outline;
      case 'order':
        return Icons.shopping_bag_outlined;
      default:
        return Icons.notifications_active_outlined;
    }
  }

  static String _notifTime(DateTime? t) {
    if (t == null) return '';
    final diff = DateTime.now().difference(t);
    if (diff.inMinutes < 1) return 'just_now';
    if (diff.inHours < 1) return '${diff.inMinutes}m';
    if (diff.inDays < 1) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }

  /// Fetches a public seller's listings when opened from a snapshot card.
  /// Returns false when the seller has no cloud rows or the cloud is offline.
  Future<bool> loadSeller(String? sellerId) async {
    if (sellerId == null || sellerId.isEmpty || !_be.isReady) return false;
    final rows = await _be.fetchSellerListings(sellerId);
    if (rows == null || isClosed) return false;
    final known = {for (final i in state.items) i.id: i};
    var changed = false;
    for (final r in rows) {
      final remote = _be.itemFromRow(r);
      final local = known[remote.id];
      if (local == null) {
        state.items.add(remote);
        await _db.saveItem(remote);
        changed = true;
      } else {
        var row = false;
        if (local.sold != remote.sold ||
            local.status != remote.status ||
            local.buyerId != remote.buyerId ||
            local.mine != remote.mine) {
          local.sold = remote.sold;
          local.status = remote.status;
          local.buyerId = remote.buyerId;
          local.mine = remote.mine;
          row = true;
        }
        if (_copySeller(local, remote)) row = true;
        if (row) {
          await _db.saveItem(local);
          changed = true;
        }
      }
    }
    if (!isClosed && changed) touch();
    unawaited(loadFollowerCount(sellerId));
    return true;
  }

  Future<void> clearLocalCache() async {
    await _db.clearCache();
    _comments.clear();
    if (isClosed) return;
    emit(ListingsState(
      items: [],
      conversations: [],
      notifications: const [],
      orders: [],
      favorites: <String>{},
      rev: state.rev + 1,
    ));
  }

  bool _isMine(Item i) =>
      i.mine ||
      (i.sellerId != null &&
          i.sellerId!.isNotEmpty &&
          i.sellerId == _auth.sellerId);

  /// Fills public seller fields from a cloud row. Own listings stay tied to the
  /// local profile so profile edits are reflected immediately.
  bool _copySeller(Item local, Item remote) {
    var row = false;
    if (remote.seller.isNotEmpty && local.seller != remote.seller) {
      local.seller = remote.seller;
      row = true;
    }
    if (remote.sellerId != null &&
        remote.sellerId!.isNotEmpty &&
        local.sellerId != remote.sellerId) {
      local.sellerId = remote.sellerId;
      row = true;
    }
    if (remote.sellerPhone != null &&
        remote.sellerPhone!.isNotEmpty &&
        local.sellerPhone != remote.sellerPhone) {
      local.sellerPhone = remote.sellerPhone;
      row = true;
    }
    if (remote.sellerWilaya != null &&
        remote.sellerWilaya!.isNotEmpty &&
        local.sellerWilaya != remote.sellerWilaya) {
      local.sellerWilaya = remote.sellerWilaya;
      row = true;
    }
    if (remote.sellerAvatar != null &&
        remote.sellerAvatar!.isNotEmpty &&
        local.sellerAvatar != remote.sellerAvatar) {
      local.sellerAvatar = remote.sellerAvatar;
      row = true;
    }
    return row;
  }

  void _syncSeller(UserProfile u) {
    final sid = _auth.sellerId;
    final phone = u.phone.isEmpty ? null : u.phone;
    var changed = false;
    for (final i in state.items) {
      if (!_isMine(i)) continue;
      var row = false;
      if (u.name.isNotEmpty && i.seller != u.name) {
        i.seller = u.name;
        row = true;
      }
      if (i.sellerAvatar != u.avatarPath) {
        i.sellerAvatar = u.avatarPath;
        row = true;
      }
      if (i.sellerPhone != phone) {
        i.sellerPhone = phone;
        row = true;
      }
      if (u.wilaya.isNotEmpty && i.sellerWilaya != u.wilaya) {
        i.sellerWilaya = u.wilaya;
        row = true;
      }
      if (i.sellerId != sid) {
        i.sellerId = sid;
        row = true;
      }
      if (row) {
        _db.saveItem(i);
        changed = true;
      }
    }
    if (changed && !isClosed) touch();
  }

  // ---- follows ----

  /// Adds or removes a follow locally first, then best-effort syncs to Supabase.
  /// Returns true when the seller is now followed.
  Future<bool> toggleFollow(String? sellerId) async {
    final id = sellerId?.trim() ?? '';
    final currentUserId = _be.user?.id ?? _auth.sellerId;
    if (id.isEmpty || id == currentUserId) return false;
    final now = !following.contains(id);
    if (now) {
      following.add(id);
      _followerCounts[id] = (_followerCounts[id] ?? 0) + 1;
      _followingCounts[currentUserId] =
          (_followingCounts[currentUserId] ?? (following.length - 1)) + 1;
    } else {
      following.remove(id);
      final n = (_followerCounts[id] ?? 1) - 1;
      _followerCounts[id] = n < 0 ? 0 : n;
      final ownCount = (_followingCounts[currentUserId] ?? (following.length + 1)) - 1;
      _followingCounts[currentUserId] = ownCount < 0 ? 0 : ownCount;
    }
    await _db.setFollow(id, now);
    touch();

    final synced = now ? await _be.follow(id) : await _be.unfollow(id);
    if (now) {
      final actor = _actorName();
      unawaited(_be.sendNotification(
        targetUserId: id,
        type: 'follow',
        actorName: actor,
        body: '$actor vous suit désormais.',
        referenceId: _auth.sellerId,
      ));
    }
    if (!synced) return now; // local-only until the table/network is available

    final counts = await Future.wait([
      _be.fetchFollowerCount(id),
      _be.fetchFollowingCount(currentUserId),
    ]);
    if (!isClosed) {
      final followerCount = counts[0];
      final followingCount = counts[1];
      if (followerCount != null) _followerCounts[id] = followerCount;
      if (followingCount != null) _followingCounts[currentUserId] = followingCount;
      touch();
    }
    return now;
  }

  bool isFollowing(String? sellerId) {
    final id = sellerId?.trim() ?? '';
    return id.isNotEmpty && following.contains(id);
  }

  int followersFor(String? sellerId) {
    final id = sellerId?.trim() ?? '';
    if (id.isEmpty) return 0;
    return _followerCounts[id] ?? 0;
  }

  int followingFor(String? userId) {
    final id = userId?.trim() ?? '';
    if (id.isEmpty) return 0;
    return _followingCounts[id] ?? 0;
  }

  Future<void> loadFollowerCount(String? sellerId) async {
    final id = sellerId?.trim() ?? '';
    if (id.isEmpty) return;
    final count = await _be.fetchFollowerCount(id);
    if (count == null || isClosed) return;
    _followerCounts[id] = count;
    touch();
  }

  Future<void> loadFollowingCount(String? userId) async {
    final id = userId?.trim() ?? '';
    if (id.isEmpty) return;
    final count = await _be.fetchFollowingCount(id);
    if (count == null || isClosed) return;
    _followingCounts[id] = count;
    touch();
  }

  /// Replaces cached follow ids with the authoritative cloud follow list.
  Future<void> _syncFollows() async {
    final remote = await _be.fetchFollowing();
    if (remote == null || isClosed) return;
    final current = {...following};
    following
      ..clear()
      ..addAll(remote);
    for (final id in current.difference(remote)) {
      await _db.setFollow(id, false);
    }
    for (final id in remote.difference(current)) {
      await _db.setFollow(id, true);
    }
    final userId = _be.user?.id;
    if (userId != null) {
      _followingCounts[userId] = remote.length;
    }
    if (!isClosed) touch();
  }

  /// Drops account-scoped state after sign-out. Public cached rows are removed
  /// too: the cloud becomes the source of truth on the next sign-in.
  void _resetSession() {
    following.clear();
    _followerCounts.clear();
    _followingCounts.clear();
    _deletedListingIds.clear();
    _comments.clear();
    if (isClosed) return;
    emit(ListingsState(
      items: [],
      conversations: [],
      notifications: const [],
      orders: [],
      favorites: <String>{},
      rev: state.rev + 1,
    ));
  }

  // ---- derived ----

  int get activeFilters =>
      (category != null ? 1 : 0) +
      (sizes.isNotEmpty ? 1 : 0) +
      (conditions.isNotEmpty ? 1 : 0) +
      (location != null ? 1 : 0) +
      (sort != 'Newest' ? 1 : 0);

  List<Item> get feed {
    final q = query.trim().toLowerCase();
    final list = state.items.where((i) {
      if (i.isSold) return false;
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

  /// All listings for a seller. Matches the stable id first and falls back to
  /// the public display name for snapshots published before seller ids existed.
  List<Item> bySeller(String? sellerId, String name) {
    final id = (sellerId ?? '').trim();
    final needle = name.trim().toLowerCase();
    return state.items.where((i) {
      final itemId = (i.sellerId ?? '').trim();
      if (id.isNotEmpty && itemId.isNotEmpty) return itemId == id;
      return needle.isNotEmpty && i.seller.trim().toLowerCase() == needle;
    }).toList();
  }

  SellerStats statsForSeller(String? sellerId, String name) {
    final items = bySeller(sellerId, name);
    final sold = items.where((i) => i.isSold).length;
    return SellerStats(active: items.length - sold, sold: sold, total: items.length);
  }

  List<Item> get myItems => state.items.where(_isMine).toList();
  List<Item> get favoriteItems =>
      state.items.where((i) => state.favorites.contains(i.id)).toList();
  bool isLiked(String listingId) => state.favorites.contains(listingId);

  Future<bool> deleteListing(Item item) async {
    if (item.sellerId != _auth.sellerId) return false;
    final index = state.items.indexWhere((entry) => entry.id == item.id);
    if (index < 0) return false;
    state.items.removeAt(index);
    state.favorites.remove(item.id);
    _comments.remove(item.id);
    await _db.deleteItem(item.id);
    touch();
    final deleted = await _be.deleteListing(item);
    if (deleted) {
      await _purgeListingConversations(item.id);
    } else {
      state.items.insert(index.clamp(0, state.items.length), item);
      await _db.saveItem(item);
      touch();
    }
    return deleted;
  }

  int get unreadNotificationsCount =>
      state.notifications.where((n) => !n.read).length;
  int get unreadCount => unreadNotificationsCount;

  // ---- listings ----

  /// Uploads photos to Supabase Storage, inserts the listing row with
  /// `seller_id: user.id` and `https://` photo URLs, and only adds the item
  /// locally once Supabase succeeds. Returns `null` on success or an error
  /// message on failure.
  Future<String?> addItem(Item item) async {
    final supaUser = _be.user;
    if (!_be.isReady || supaUser == null) {
      return 'Please sign in to publish a listing.';
    }

    final u = _auth.state.user;
    item.sellerId = supaUser.id;
    item.sellerWilaya ??= u.wilaya;
    if (item.seller.isEmpty && u.name.isNotEmpty) item.seller = u.name;
    if (item.sellerPhone == null && u.phone.isNotEmpty) item.sellerPhone = u.phone;
    item.sellerAvatar ??= u.avatarPath;
    item.mine = true;

    try {
      await _be.publish(
        item,
        u,
        xFiles: item.photoFiles,
        bytes: List<Uint8List>.from(item.photoBytes),
      );
    } on StorageException catch (e) {
      return e.message;
    } on PostgrestException catch (e) {
      return e.message;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return '$e';
    }

    state.items.insert(0, item);
    tab = 0;
    await _db.saveItem(item);
    if (!isClosed) touch();
    unawaited(_be.notifyFollowersNewListing(item, actorName: _actorName()));
    return null;
  }

  void toggleFavorite(Item item) {
    final bool liked;
    if (state.favorites.remove(item.id)) {
      if (item.likes > 0) item.likes--;
      liked = false;
    } else {
      state.favorites.add(item.id);
      item.likes++;
      liked = true;
    }
    _db.setFavorite(item.id, liked);
    _db.saveItem(item);
    touch();
    unawaited(_be.setLike(item.id, liked, item.likes));
    if (liked && item.sellerId != null && item.sellerId!.isNotEmpty) {
      final actor = _actorName();
      unawaited(_be.sendNotification(
        targetUserId: item.sellerId!,
        type: 'like',
        actorName: actor,
        body: '$actor a aimé votre annonce « ${item.title} ».',
        referenceId: item.id,
      ));
    }
  }

  // ---- comments ----

  List<Comment> commentsFor(Item i) => _comments.putIfAbsent(i.id, () => []);

  Future<List<Comment>> loadComments(Item i) async {
    final remote = await _be.fetchComments(i.id);
    if (remote == null || isClosed) return commentsFor(i);
    _comments[i.id] = remote;
    if (i.comments != remote.length) {
      i.comments = remote.length;
      await _db.saveItem(i);
    }
    if (!isClosed) touch();
    return remote;
  }

  Future<void> addComment(Item i, String text, String author) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final comment = Comment(author, clean, createdAt: DateTime.now(), userId: _be.user?.id ?? '');
    commentsFor(i).add(comment);
    i.comments++;
    _db.saveItem(i);
    touch();
    try {
      final serverId = await _be.addComment(i.id, author, clean, i.comments);
      if (serverId != null) comment.id = serverId;
    } catch (_) {
      commentsFor(i).remove(comment);
      i.comments = (i.comments - 1).clamp(0, 1 << 30);
      await _db.saveItem(i);
      touch();
      rethrow;
    }
    await loadComments(i);
    if (i.sellerId != null && i.sellerId!.isNotEmpty) {
      final actor = _actorName();
      unawaited(_be.sendNotification(
        targetUserId: i.sellerId!,
        type: 'comment',
        actorName: actor,
        body: '$actor a commenté votre annonce « ${i.title} » : $clean',
        referenceId: i.id,
      ));
    }
  }

  Future<bool> deleteComment(Item item, Comment comment) async {
    final comments = commentsFor(item);
    final index = comments.indexOf(comment);
    if (index < 0) return false;
    comments.removeAt(index);
    item.comments = (item.comments - 1).clamp(0, 1 << 30);
    await _db.saveItem(item);
    touch();
    bool deleted;
    try {
      deleted = await _be.deleteComment(comment.id, listingId: item.id);
    } catch (_) {
      comments.insert(index.clamp(0, comments.length), comment);
      item.comments++;
      await _db.saveItem(item);
      touch();
      rethrow;
    }
    if (!deleted) {
      comments.insert(index.clamp(0, comments.length), comment);
      item.comments++;
      await _db.saveItem(item);
      touch();
    } else {
      await loadComments(item);
    }
    return deleted;
  }

  String _actorName() {
    final profileName = _auth.state.user.name.trim();
    return _be.currentActorName(
      fallback: profileName.isNotEmpty ? profileName : _auth.state.user.username,
    );
  }

  // ---- inbox ----

  Conversation openConversation(Item item) {
    final buyerId = _auth.sellerId;
    final sellerId = item.sellerId ?? '';
    final participants = [buyerId, sellerId]..sort();
    final threadId = '${item.id}_$participants';
    for (final c in state.conversations) {
      if (c.id == threadId ||
          (c.item.id == item.id &&
              (c.otherId == sellerId || c.other == item.seller))) {
        return c;
      }
    }
    final other = item.mine ? '' : item.seller;
    final c = Conversation(
      id: threadId,
      other: other,
      otherId: sellerId.isEmpty ? null : sellerId,
      item: item,
      messages: [],
    );
    state.conversations.insert(0, c); // persisted on first message
    return c;
  }

  void markRead(Conversation c) {
    c.unread = 0;
    _db.saveConversation(c);
    touch();
  }

  void markNotificationRead(AppNotification n) {
    if (n.read) return;
    n.read = true;
    touch();
    if (n.id != null && n.id!.isNotEmpty) {
      unawaited(_be.markNotificationRead(n.id!));
    }
  }

  Future<void> deleteNotification(AppNotification n) async {
    final id = n.id;
    final notifications = List<AppNotification>.from(state.notifications)
      ..remove(n);
    emit(state.withNotifications(notifications));
    if (id != null && id.isNotEmpty) await _be.deleteNotification(id);
  }

  Future<void> clearNotifications() async {
    emit(state.withNotifications(<AppNotification>[]));
    await _be.clearNotifications();
  }

  void pushNotification(String text) {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final notifications = List<AppNotification>.from(state.notifications)
      ..insert(
      0,
      AppNotification(
        text: clean,
        time: 'just_now',
        icon: Icons.notifications_active_outlined,
      ),
    );
    emit(state.withNotifications(notifications));
  }

  Future<void> sendMessage(Conversation c, String text, {int? offer}) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    final m = ChatMessage(
      text: clean,
      fromMe: true,
      time: DateTime.now(),
      offer: offer,
    );
    final receiverId = c.otherId ?? c.item.sellerId ?? '';
    if (receiverId.isNotEmpty) {
      final actor = _actorName();
      if (offer == null) {
        await _be.sendMessage(
          listingId: c.item.id,
          listingTitle: c.item.title,
          receiverId: receiverId,
          senderName: actor,
          receiverName: c.otherName,
          content: clean,
        );
      } else {
        await _be.sendOffer(
          listingId: c.item.id,
          listingTitle: c.item.title,
          receiverId: receiverId,
          senderName: actor,
          receiverName: c.otherName,
          offerPrice: offer,
        );
      }
      unawaited(_be.sendNotification(
        targetUserId: receiverId,
        type: offer == null ? 'message' : 'offer',
        actorName: actor,
        body: offer == null
            ? '$actor vous a envoyé un message : $clean'
            : '$actor vous a fait une offre de ${dzd(offer)} sur « ${c.item.title} ».',
        referenceId: offer == null ? c.id : c.item.id,
      ));
    }
    c.messages.add(m);
    state.conversations..remove(c)..insert(0, c);
    touch();
    unawaited(_persistMessage(c, m));
    unawaited(refreshMessages());
  }

  Future<void> sendOffer(Conversation c, int price) =>
      sendMessage(c, 'Offer: $price', offer: price);

  Future<void> respondToOffer(Conversation c, ChatMessage message, String status) async {
    final messageId = message.messageId;
    final buyerId = message.senderId;
    if (messageId == null || messageId.isEmpty || buyerId == null || buyerId.isEmpty) {
      throw StateError('Offer details are unavailable. Refresh the conversation and try again.');
    }
    await _be.updateOfferStatus(
      messageId: messageId,
      buyerId: buyerId,
      listingId: c.item.id,
      status: status,
      actorName: _actorName(),
    );
    await refreshMessages();
  }

  Future<void> _persistMessage(Conversation c, ChatMessage m) async {
    await _db.saveConversation(c);
    await _db.addMessage(c.id, m);
  }

  Future<void> _purgeListingConversations(String listingId) async {
    if (listingId.isEmpty) return;
    _deletedListingIds.add(listingId);
    for (final conversation in state.conversations.where((c) => c.item.id == listingId).toList()) {
      conversation.messages.clear();
    }
    state.conversations.removeWhere((c) => c.item.id == listingId);
    if (!isClosed) touch();
    await _db.deleteConversationsForListing(listingId);
  }

  // ---- orders ----

  Future<void> placeOrder(Item item) async {
    final buyerId = _be.user?.id;
    final buyerName = _auth.state.user.name;
    final order = Order(
      item: item,
      date: DateTime.now(),
      buyerId: buyerId,
      sellerId: item.sellerId,
      buyerName: buyerName,
    );
    final previousSold = item.sold;
    final previousStatus = item.status;
    final previousBuyerId = item.buyerId;
    item.sold = true;
    item.status = 'sold';
    item.buyerId = buyerId;
    await _db.saveItem(item);
    touch();
    try {
      await _be.createOrder(order, buyerName: buyerName);
      await _purgeListingConversations(item.id);
    } catch (_) {
      item.sold = previousSold;
      item.status = previousStatus;
      item.buyerId = previousBuyerId;
      await _db.saveItem(item);
      touch();
      rethrow;
    }
    state.orders.insert(0, order);
    await _db.addOrder(order);
    touch();
    final actor = _actorName();
    if (item.sellerId != null && item.sellerId!.isNotEmpty) {
      unawaited(_be.sendNotification(
        targetUserId: item.sellerId!,
        type: 'order',
        actorName: actor,
        body: '$actor a acheté votre article « ${item.title} ».',
        referenceId: item.id,
      ));
    }
  }

  Future<void> confirmCashHandover(Order order, Conversation conversation) async {
    if (order.status.toLowerCase() == 'bought' ||
        order.status.toLowerCase() == 'completed') {
      return;
    }
    await _be.confirmCashHandover(
      order: order,
      threadId: conversation.id,
      actorName: _actorName(),
    );
    await _purgeListingConversations(order.item.id);
    order.status = 'bought';
    order.item.sold = true;
    order.item.status = 'sold';
    order.item.buyerId = order.buyerId;
    await _db.saveItem(order.item);
    await refreshOrders();
    await refreshMessages();
    touch();
  }

  Future<List<Review>> fetchReviewsForSeller(String sellerId) =>
      _be.fetchReviewsForSeller(sellerId);

  Future<bool> hasReviewedOrder(String orderId) => _be.hasReviewedOrder(orderId);

  Future<Review> submitReview({
    required Order order,
    required int rating,
    required String comment,
  }) =>
      _be.submitReview(
        order: order,
        reviewerName: _actorName(),
        rating: rating,
        comment: comment,
      );
}

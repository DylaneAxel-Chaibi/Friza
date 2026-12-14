import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/models.dart';

/// Copies a picked image (often in a purgeable cache directory) into app
/// storage so it survives restarts and can be uploaded later.
Future<String> persistImage(String src) async {
  if (src.startsWith('http') || src.startsWith('blob:')) return src;
  try {
    final dir = Directory(p.join(await getDatabasesPath(), 'photos'));
    if (p.isWithin(dir.path, src)) return src;
    await dir.create(recursive: true);
    final dest = p.join(
      dir.path,
      '${DateTime.now().microsecondsSinceEpoch}${p.extension(src)}',
    );
    await File(src).copy(dest);
    return dest;
  } catch (_) {
    return src;
  }
}

Map<String, dynamic> _itemToJson(Item i) => {
      'id': i.id,
      'title': i.title,
      'description': i.description,
      'category': i.category,
      'subcategory': i.subcategory,
      'brand': i.brand,
      'size': i.size,
      'condition': i.condition,
      'location': i.location,
      'commune': i.commune,
      'color': i.color,
      'price': i.price,
      'photos': i.photos,
      'seller': i.seller,
      'sellerId': i.sellerId,
      'sellerWilaya': i.sellerWilaya,
      'sellerAvatar': i.sellerAvatar,
      'sellerRating': i.sellerRating,
      'sellerReviews': i.sellerReviews,
      'likes': i.likes,
      'comments': i.comments,
      'posted': i.posted,
      'mine': i.mine,
      'sold': i.sold,
      'status': i.status,
      'buyerId': i.buyerId,
      'sellerPhone': i.sellerPhone,
      'latitude': i.latitude,
      'longitude': i.longitude,
    };

Item _itemFromJson(Map<String, dynamic> m) => Item(
      id: m['id'] as String,
      title: m['title'] as String,
      description: (m['description'] as String?) ?? '',
      category: m['category'] as String,
      subcategory: (m['subcategory'] as String?) ?? 'Clothing',
      brand: (m['brand'] as String?) ?? '',
      size: m['size'] as String,
      condition: m['condition'] as String,
      location: m['location'] as String,
      commune: (m['commune'] as String?) ?? '',
      color: (m['color'] as String?) ?? '',
      price: (m['price'] as num).toInt(),
      photos: List<String>.from((m['photos'] as List?) ?? const <String>[]),
      seller: (m['seller'] as String?) ?? '',
      sellerId: m['sellerId'] as String?,
      sellerWilaya: m['sellerWilaya'] as String?,
      sellerAvatar: m['sellerAvatar'] as String?,
      sellerRating: (m['sellerRating'] as num?)?.toDouble() ?? 0,
      sellerReviews: (m['sellerReviews'] as num?)?.toInt() ?? 0,
      likes: (m['likes'] as num?)?.toInt() ?? 0,
      comments: (m['comments'] as num?)?.toInt() ?? 0,
      posted: (m['posted'] as String?) ?? 'recently',
      mine: m['mine'] == true,
      sold: m['sold'] == true,
      status: (m['status'] as String?) ?? (m['sold'] == true ? 'sold' : 'active'),
      buyerId: m['buyerId'] as String?,
      sellerPhone: m['sellerPhone'] as String?,
      latitude: (m['latitude'] as num?)?.toDouble(),
      longitude: (m['longitude'] as num?)?.toDouble(),
    );

/// Local cache only. The cloud is the source of truth for listings, profiles,
/// and photos; `settings` / the last profile are the only things kept here for
/// offline startup. This class never seeds sample content.
class FrizaDb {
  FrizaDb._(this._db);

  final Database _db;

  static Future<FrizaDb> open() async {
    final path = p.join(await getDatabasesPath(), 'friza.db');
    final db = await openDatabase(
      path,
      version: 3,
      onCreate: (db, v) async {
        await db.execute(
          'CREATE TABLE listings(id TEXT PRIMARY KEY, json TEXT NOT NULL, ts INTEGER NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE favorites(item_id TEXT PRIMARY KEY)',
        );
        await db.execute(
          'CREATE TABLE profile(id TEXT PRIMARY KEY, json TEXT NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE conversations(id TEXT PRIMARY KEY, other TEXT NOT NULL, item_id TEXT NOT NULL, unread INTEGER NOT NULL, ts INTEGER NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE messages(id INTEGER PRIMARY KEY AUTOINCREMENT, conv_id TEXT NOT NULL, text TEXT NOT NULL, from_me INTEGER NOT NULL, ts INTEGER NOT NULL, offer INTEGER)',
        );
        await db.execute(
          'CREATE TABLE orders(id INTEGER PRIMARY KEY AUTOINCREMENT, item_id TEXT NOT NULL, ts INTEGER NOT NULL, status TEXT NOT NULL, order_id TEXT, buyer_id TEXT, seller_id TEXT, buyer_name TEXT)',
        );
        await db.execute(
          'CREATE TABLE notifications(id INTEGER PRIMARY KEY AUTOINCREMENT, text TEXT NOT NULL, ts INTEGER NOT NULL, read INTEGER NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE follows(seller_id TEXT PRIMARY KEY, ts INTEGER NOT NULL)',
        );
        await db.execute(
          'CREATE TABLE settings(k TEXT PRIMARY KEY, v TEXT NOT NULL)',
        );
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'CREATE TABLE IF NOT EXISTS notifications(id INTEGER PRIMARY KEY AUTOINCREMENT, text TEXT NOT NULL, ts INTEGER NOT NULL, read INTEGER NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE IF NOT EXISTS follows(seller_id TEXT PRIMARY KEY, ts INTEGER NOT NULL)',
          );
        }
        if (oldVersion < 3) {
          await db.execute('ALTER TABLE orders ADD COLUMN order_id TEXT');
          await db.execute('ALTER TABLE orders ADD COLUMN buyer_id TEXT');
          await db.execute('ALTER TABLE orders ADD COLUMN seller_id TEXT');
          await db.execute('ALTER TABLE orders ADD COLUMN buyer_name TEXT');
        }
      },
    );
    return FrizaDb._(db);
  }

  /// Drops cached listings, chats, favorites, orders, and notifications. The
  /// saved profile and settings (language, notifications) stay so the next
  /// launch is instant.
  Future<void> clearCache() async {
    await _db.transaction((txn) async {
      await txn.delete('listings');
      await txn.delete('favorites');
      await txn.delete('conversations');
      await txn.delete('messages');
      await txn.delete('orders');
      await txn.delete('notifications');
    });
  }

  /// Wipes every row that belongs to the signed-in account. Called after
  /// Supabase sign-out so a second account can never inherit the first
  /// account's profile, orders, notifications, follows, favorites, chats, or
  /// cached listings. Settings (app language, notification preference) survive.
  Future<void> clearSession() async {
    await _db.transaction((txn) async {
      await txn.delete('profile');
      await txn.delete('orders');
      await txn.delete('notifications');
      await txn.delete('follows');
      await txn.delete('favorites');
      await txn.delete('conversations');
      await txn.delete('messages');
      await txn.delete('listings');
    });
  }

  // ---- listings ----
  Future<List<Item>> loadItems() async {
    final rows = await _db.query('listings', orderBy: 'ts DESC');
    return [
      for (final r in rows)
        _itemFromJson(jsonDecode(r['json'] as String) as Map<String, dynamic>),
    ];
  }

  Future<void> saveItem(Item i) async {
    final json = jsonEncode(_itemToJson(i));
    final n = await _db.update(
      'listings',
      {'json': json, 'ts': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [i.id],
    );
    if (n == 0) {
      await _db.insert('listings', {
        'id': i.id,
        'json': json,
        'ts': DateTime.now().millisecondsSinceEpoch,
      });
    }
  }

  Future<void> saveItems(Iterable<Item> items) async {
    for (final i in items) {
      await saveItem(i);
    }
  }

  Future<void> deleteItem(String id) async {
    await _db.transaction((txn) async {
      await txn.delete('listings', where: 'id = ?', whereArgs: [id]);
      await txn.delete('favorites', where: 'item_id = ?', whereArgs: [id]);
      await txn.delete('orders', where: 'item_id = ?', whereArgs: [id]);
    });
  }

  // ---- favorites ----
  Future<Set<String>> loadFavorites() async => {
        for (final r in await _db.query('favorites')) r['item_id'] as String,
      };

  Future<void> setFavorite(String id, bool on) => on
      ? _db.insert(
          'favorites',
          {'item_id': id},
          conflictAlgorithm: ConflictAlgorithm.replace,
        )
      : _db.delete('favorites', where: 'item_id = ?', whereArgs: [id]);

  Future<void> replaceFavorites(Set<String> ids) async {
    await _db.delete('favorites');
    for (final id in ids) {
      await _db.insert(
        'favorites',
        {'item_id': id},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  // ---- follows ----
  Future<Set<String>> loadFollows() async => {
        for (final r in await _db.query('follows'))
          r['seller_id'] as String,
      };

  Future<void> setFollow(String sellerId, bool on) => on
      ? _db.insert(
          'follows',
          {
            'seller_id': sellerId,
            'ts': DateTime.now().millisecondsSinceEpoch,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        )
      : _db.delete('follows', where: 'seller_id = ?', whereArgs: [sellerId]);

  // ---- profile ----
  Future<UserProfile?> loadProfile() async {
    final rows = await _db.query('profile', where: 'id = ?', whereArgs: ['me']);
    if (rows.isEmpty) return null;
    final m = jsonDecode(rows.first['json'] as String) as Map<String, dynamic>;
    return UserProfile(
      id: 'me',
      name: (m['name'] as String?) ?? '',
      username: (m['username'] as String?) ?? '',
      bio: (m['bio'] as String?) ?? '',
      wilaya: (m['wilaya'] as String?) ?? '',
      phone: (m['phone'] as String?) ?? '',
      avatarPath: m['avatarPath'] as String?,
    );
  }

  Future<void> saveProfile(UserProfile u) => _db.insert(
        'profile',
        {
          'id': 'me',
          'json': jsonEncode({
            'name': u.name,
            'username': u.username,
            'bio': u.bio,
            'wilaya': u.wilaya,
            'phone': u.phone,
            'avatarPath': u.avatarPath,
          }),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  // ---- chat ----
  Future<List<Conversation>> loadConversations(Map<String, Item> byId) async {
    final out = <Conversation>[];
    for (final r in await _db.query('conversations', orderBy: 'ts DESC')) {
      final item = byId[r['item_id']];
      if (item == null || item.sold || item.status.toLowerCase() == 'sold') continue;
      final msgs = await _db.query(
        'messages',
        where: 'conv_id = ?',
        whereArgs: [r['id']],
        orderBy: 'ts ASC, id ASC',
      );
      out.add(Conversation(
        id: r['id'] as String,
        other: r['other'] as String,
        item: item,
        unread: (r['unread'] as num?)?.toInt() ?? 0,
        messages: [
          for (final m in msgs)
            ChatMessage(
              text: m['text'] as String,
              fromMe: (m['from_me'] as int) == 1,
              time: DateTime.fromMillisecondsSinceEpoch(m['ts'] as int),
              offer: m['offer'] as int?,
            ),
        ],
      ));
    }
    return out;
  }

  Future<void> saveConversation(Conversation c) {
    if (c.messages.isEmpty) return Future.value();
    return _db.insert(
      'conversations',
      {
        'id': c.id,
        'other': c.other,
        'item_id': c.item.id,
        'unread': c.unread,
        'ts': c.last.time.millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteConversationsForListing(String listingId) async {
    if (listingId.isEmpty) return;
    await _db.transaction((txn) async {
      final rows = await txn.query(
        'conversations',
        columns: ['id'],
        where: 'item_id = ?',
        whereArgs: [listingId],
      );
      for (final row in rows) {
        await txn.delete(
          'messages',
          where: 'conv_id = ?',
          whereArgs: [row['id']],
        );
      }
      await txn.delete(
        'conversations',
        where: 'item_id = ?',
        whereArgs: [listingId],
      );
    });
  }

  Future<void> addMessage(String convId, ChatMessage m) => _db.insert(
        'messages',
        {
          'conv_id': convId,
          'text': m.text,
          'from_me': m.fromMe ? 1 : 0,
          'ts': m.time.millisecondsSinceEpoch,
          'offer': m.offer,
        },
      );

  // ---- orders ----
  Future<List<Order>> loadOrders(Map<String, Item> byId) async {
    final out = <Order>[];
    for (final r in await _db.query('orders', orderBy: 'ts DESC, id DESC')) {
      final item = byId[r['item_id']];
      if (item != null) {
        out.add(Order(
          id: r['order_id'] as String?,
          item: item,
          date: DateTime.fromMillisecondsSinceEpoch(r['ts'] as int),
          status: r['status'] as String,
          buyerId: r['buyer_id'] as String?,
          sellerId: r['seller_id'] as String?,
          buyerName: (r['buyer_name'] as String?) ?? '',
        ));
      }
    }
    return out;
  }

  Future<void> addOrder(Order o) async {
    await _db.delete('orders', where: 'item_id = ?', whereArgs: [o.item.id]);
    await _db.insert('orders', {
      'item_id': o.item.id,
      'ts': o.date.millisecondsSinceEpoch,
      'status': o.status,
      'order_id': o.id,
      'buyer_id': o.buyerId,
      'seller_id': o.sellerId,
      'buyer_name': o.buyerName,
    });
  }

  Future<void> replaceOrders(List<Order> orders) async {
    await _db.delete('orders');
    for (final o in orders) {
      await _db.insert('orders', {
        'item_id': o.item.id,
        'ts': o.date.millisecondsSinceEpoch,
        'status': o.status,
        'order_id': o.id,
        'buyer_id': o.buyerId,
        'seller_id': o.sellerId,
        'buyer_name': o.buyerName,
      });
    }
  }

  // ---- settings ----
  Future<String?> getSetting(String k) async {
    final r = await _db.query('settings', where: 'k = ?', whereArgs: [k]);
    return r.isEmpty ? null : r.first['v'] as String;
  }

  Future<void> setSetting(String k, String v) => _db.insert(
        'settings',
        {'k': k, 'v': v},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

  Future<bool> getBool(String k, {bool fallback = true}) async =>
      (await getSetting(k) ?? (fallback ? '1' : '0')) != '0';

  Future<void> setBool(String k, bool v) => setSetting(k, v ? '1' : '0');

  Future<void> removeSetting(String k) =>
      _db.delete('settings', where: 'k = ?', whereArgs: [k]);
}

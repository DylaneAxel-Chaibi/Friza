import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../widgets/common.dart';

String discussionThreadId(String listingId, String sellerId, String buyerId) =>
    '${listingId}_${sellerId}_$buyerId';

class AuthResult {
  final String? error; // real auth failure (wrong password, weak password...)
  final bool offline; // backend unreachable -> caller falls back to local mode
  final User? user; // the freshly returned Supabase user, when available
  const AuthResult({this.error, this.offline = false, this.user});
}

/// Never throws: every call degrades to "offline" so the UI stays usable.
/// Listings own their public seller snapshot (`seller_name`, `seller_phone`,
/// `seller_wilaya`, `seller_avatar`) so a public seller profile can be rendered
/// without another table or a second round-trip.
class BackendService {
  BackendService._();

  static final instance = BackendService._();

  static const _url = String.fromEnvironment('SUPABASE_URL');
  static const _key = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const _t = Duration(seconds: 8);
  static const _photoBucket = 'listing-photos';

  bool ready = false;
  SupabaseClient? _c;

  SupabaseClient? get client => _c;
  User? get user => _c?.auth.currentUser;
  bool get isReady => ready && _c != null;
  String? get uid => user?.id;

  /// Prefer the authenticated user's own profile metadata. Callers may provide
  /// their current AuthCubit profile as a fallback when metadata is blank.
  String currentActorName({String? fallback}) {
    final metadata = user?.userMetadata ?? const <String, dynamic>{};
    for (final key in const ['name', 'full_name', 'display_name']) {
      final value = metadata[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }
    final profileName = fallback?.trim() ?? '';
    if (profileName.isNotEmpty) return profileName;
    final username = metadata['username']?.toString().trim() ?? '';
    return username.isNotEmpty ? username : 'Un membre';
  }

  Future<void> init() async {
    if (_url.isEmpty || _key.isEmpty) {
      debugPrint('Supabase keys missing - local-only mode.');
      return;
    }
    try {
      await Supabase.initialize(url: _url, publishableKey: _key).timeout(_t);
      _c = Supabase.instance.client;
      ready = true;
    } catch (e) {
      debugPrint('Supabase unavailable, using local SQLite only: $e');
    }
  }

  // ---------- auth ----------
  Future<AuthResult> signUp(String email, String password, String name) =>
      _auth(() async {
        final r = await _c!.auth.signUp(
          email: email,
          password: password,
          data: {'name': name},
        );
        if (r.session == null) {
          return const AuthResult(error: 'confirm_email');
        }
        return AuthResult(user: r.user);
      });

  Future<AuthResult> signIn(String email, String password) => _auth(() async {
        final r = await _c!.auth.signInWithPassword(
          email: email,
          password: password,
        );
        return AuthResult(user: r.user);
      });

  Future<AuthResult> _auth(Future<AuthResult> Function() run) async {
    try {
      return await run().timeout(_t);
    } on AuthRetryableFetchException {
      return const AuthResult(offline: true);
    } on AuthException catch (e) {
      return AuthResult(error: e.message);
    } catch (_) {
      return const AuthResult(offline: true); // timeout / socket / anything unexpected
    }
  }

  /// Explicitly signs out of Supabase. The caller wipes local account rows only
  /// after this completes, so the next launch cannot restore the old session.
  Future<void> signOut() async {
    if (!isReady) return;
    try {
      final current = Supabase.instance.client.auth.currentUser;
      if (current != null) {
        try {
          await Supabase.instance.client
              .from('profiles')
              .update({'fcm_token': null})
              .eq('id', current.id)
              .timeout(_t);
        } catch (e) {
          debugPrint('clear FCM token on signOut failed: $e');
        }
      }
      await Supabase.instance.client.auth.signOut().timeout(_t);
    } catch (e) {
      debugPrint('signOut failed: $e');
    }
  }

  /// Sends a recovery email. Returns null when the request was accepted (or
  /// when running without Supabase, where the UI simply confirms locally).
  Future<String?> resetPassword(String email) async {
    if (!isReady) return null;
    try {
      await _c!.auth.resetPasswordForEmail(email).timeout(_t);
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('resetPassword failed: $e');
      return null;
    }
  }

  /// Verifies the 6-digit signup code. Returns null on success, `offline` when
  /// Supabase is not configured (local-only mode), or the error message.
  Future<String?> verifySignupOtp(String email, String token) async {
    if (!isReady) return 'offline';
    try {
      await _c!.auth
          .verifyOTP(type: OtpType.signup, email: email, token: token)
          .timeout(_t);
      return null;
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('verifySignupOtp failed: $e');
      return 'offline';
    }
  }

  Future<void> resendSignupOtp(String email) async {
    if (!isReady) return;
    try {
      await _c!.auth.resend(type: OtpType.signup, email: email).timeout(_t);
    } catch (e) {
      debugPrint('resendSignupOtp failed: $e');
    }
  }

  /// Writes display name, phone, wilaya, and avatar into Supabase user metadata
  /// when online. Local SQLite remains the source of truth for a fast startup.
  Future<void> updateUserMetadata({
    String? name,
    String? phone,
    String? wilaya,
    String? avatar,
  }) async {
    final current = user;
    if (!ready || current == null) return;
    try {
      final data = Map<String, dynamic>.from(current.userMetadata ?? {});
      if (name != null) data['name'] = name;
      if (phone != null) data['phone'] = phone;
      if (wilaya != null) data['wilaya'] = wilaya;
      if (avatar != null) data['avatar'] = avatar;
      await _c!.auth.updateUser(UserAttributes(data: data)).timeout(_t);
    } catch (e) {
      debugPrint('updateUser failed (kept locally): $e');
    }
  }

  Future<void> updateFcmToken(String token) async {
    final current = user;
    if (!isReady || current == null || token.isEmpty) return;
    try {
      final client = Supabase.instance.client;
      try {
        await client.rpc('claim_fcm_token', params: {'p_token': token}).timeout(_t);
      } catch (e) {
        debugPrint('claim_fcm_token failed; clearing prior token owner: $e');
        await client
            .from('profiles')
            .update({'fcm_token': null})
            .eq('fcm_token', token)
            .neq('id', current.id)
            .timeout(_t);
      }
      await client.from('profiles').upsert({
        'id': current.id,
        'fcm_token': token,
      }).timeout(_t);
    } catch (e) {
      debugPrint('updateFcmToken failed: $e');
    }
  }

  /// Uploads raw picked-image bytes into Storage and returns its public URL.
  /// Only the returned URL may be persisted as the avatar source.
  Future<String?> uploadAvatarBytes(
    String userId,
    Uint8List bytes, {
    String ext = '.jpg',
  }) async {
    if (!isReady || bytes.isEmpty) return null;
    try {
      final object = 'avatars/$userId/avatar$ext';
      final store = _c!.storage.from(_photoBucket);
      await store.uploadBinary(
        object,
        bytes,
        fileOptions: const FileOptions(
          contentType: 'image/jpeg',
          upsert: true,
        ),
      );
      return store.getPublicUrl(object);
    } catch (e) {
      debugPrint('uploadAvatarBytes failed (kept local): $e');
      return null;
    }
  }

  /// Legacy path-based entry point: reads the file bytes, then delegates to the
  /// byte uploader. Returns the input unchanged for an already-public URL.
  Future<String?> uploadAvatar(String userId, String path) async {
    if (!isReady || path.isEmpty) return null;
    if (path.startsWith('http')) return path;
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      final ext = path.contains('.') ? '.${path.split('.').last}' : '.jpg';
      return await uploadAvatarBytes(userId, await file.readAsBytes(), ext: ext);
    } catch (e) {
      debugPrint('uploadAvatar failed (kept local): $e');
      return null;
    }
  }

  // ---------- profiles ----------
  Future<void> upsertProfile(UserProfile u, {String? createdAt}) async {
    final current = user;
    if (!isReady || current == null) return;
    final avatar = (u.avatarPath ?? '').trim();
    try {
      await _c!.from('profiles').upsert({
        'id': current.id,
        'name': u.name,
        'username': u.username,
        'phone': u.phone,
        'wilaya': u.wilaya,
        'bio': u.bio,
        'avatar_url': avatar.startsWith('http') ? avatar : null,
        'created_at': createdAt ?? current.createdAt,
      }).timeout(_t);
    } catch (e) {
      debugPrint('upsertProfile failed: $e');
    }
  }

  Future<List<PublicProfile>> searchProfiles(String query) async {
    final q = query.trim();
    if (!isReady || q.isEmpty) return const [];
    try {
      final rows = await _c!
          .from('profiles')
          .select()
          .or('name.ilike.%$q%,username.ilike.%$q%')
          .limit(40)
          .timeout(_t);
      return [
        for (final r in rows) PublicProfile.fromRow(Map<String, dynamic>.from(r)),
      ];
    } catch (e) {
      debugPrint('searchProfiles failed: $e');
      return const [];
    }
  }

  // ---------- follows ----------
  /// Returns the ids followed by the signed-in user, or null when offline /
  /// when the `follows` table is unavailable. Local SQLite remains the fallback.
  Future<Set<String>?> fetchFollowing() async {
    final me = user?.id;
    if (!isReady || me == null) return null;
    try {
      final rows = await _c!
          .from('follows')
          .select('following_id')
          .eq('follower_id', me)
          .timeout(_t);
      return {
        for (final r in rows)
          if (r['following_id'] != null) '${r['following_id']}',
      };
    } catch (e) {
      debugPrint('fetchFollowing failed (kept locally): $e');
      return null;
    }
  }

  Future<int?> fetchFollowerCount(String sellerId) async {
    if (!isReady || sellerId.isEmpty) return null;
    try {
      final rows = await _c!
          .from('follows')
          .select('follower_id')
          .eq('following_id', sellerId)
          .timeout(_t);
      return {
        for (final row in rows)
          if (row['follower_id'] != null) '${row['follower_id']}',
      }.length;
    } catch (e) {
      debugPrint('fetchFollowerCount failed: $e');
      return null;
    }
  }

  Future<int?> fetchFollowingCount(String sellerId) async {
    if (!isReady || sellerId.isEmpty) return null;
    try {
      final rows = await _c!
          .from('follows')
          .select('following_id')
          .eq('follower_id', sellerId)
          .timeout(_t);
      return {
        for (final row in rows)
          if (row['following_id'] != null) '${row['following_id']}',
      }.length;
    } catch (e) {
      debugPrint('fetchFollowingCount failed: $e');
      return null;
    }
  }

  Future<List<PublicProfile>> fetchFollowersList(String userId) =>
      _fetchFollowProfiles(
        filterCol: 'following_id',
        targetCol: 'follower_id',
        userId: userId,
      );

  Future<List<PublicProfile>> fetchFollowingList(String userId) =>
      _fetchFollowProfiles(
        filterCol: 'follower_id',
        targetCol: 'following_id',
        userId: userId,
      );

  Future<List<PublicProfile>> _fetchFollowProfiles({
    required String filterCol,
    required String targetCol,
    required String userId,
  }) async {
    if (!isReady || userId.isEmpty) return const [];
    try {
      final rows = await _c!
          .from('follows')
          .select(targetCol)
          .eq(filterCol, userId)
          .timeout(_t);
      final ids = <String>{
        for (final r in rows)
          if (r[targetCol] != null) '${r[targetCol]}',
      }.toList();
      if (ids.isEmpty) return const [];
      final profRows = await _c!
          .from('profiles')
          .select()
          .inFilter('id', ids)
          .timeout(_t);
      return [
        for (final r in profRows)
          PublicProfile.fromRow(Map<String, dynamic>.from(r)),
      ];
    } catch (e) {
      debugPrint('_fetchFollowProfiles failed: $e');
      return const [];
    }
  }

  /// Follows a seller. Returns false when the cloud is unavailable; the caller
  /// has already persisted the follow locally and will retry on the next sync.
  Future<bool> follow(String sellerId) async {
    final me = user?.id;
    if (!isReady || me == null || sellerId.isEmpty || sellerId == me) {
      return false;
    }
    try {
      await _c!
          .from('follows')
          .upsert(
            {'follower_id': me, 'following_id': sellerId},
            onConflict: 'follower_id,following_id',
          )
          .timeout(_t);
      return true;
    } catch (e) {
      debugPrint('follow failed (kept locally): $e');
      return false;
    }
  }

  Future<bool> unfollow(String sellerId) async {
    final me = user?.id;
    if (!isReady || me == null || sellerId.isEmpty) return false;
    try {
      await _c!
          .from('follows')
          .delete()
          .eq('follower_id', me)
          .eq('following_id', sellerId)
          .timeout(_t);
      return true;
    } catch (e) {
      debugPrint('unfollow failed (kept locally): $e');
      return false;
    }
  }

  // ---------- listings ----------
  Future<List<Map<String, dynamic>>?> fetchListings() async {
    if (!ready) return null;
    try {
      final rows = await _c!
          .from('listings')
          .select()
          .order('created_at', ascending: false)
          .timeout(_t);
      return List<Map<String, dynamic>>.from(rows);
    } catch (e) {
      debugPrint('fetchListings failed: $e');
      return null; // null = offline, keep local data
    }
  }

  /// Returns each comment's listing id so callers can derive exact counts
  /// without relying on a possibly stale listings.comments_count snapshot.
  Future<List<Map<String, dynamic>>?> fetchCommentRows() async {
    if (!ready) return null;
    try {
      final rows = await Supabase.instance.client
          .from('comments')
          .select('id, listing_id')
          .timeout(_t);
      return List<Map<String, dynamic>>.from(rows);
    } catch (e) {
      debugPrint('fetchCommentRows failed: $e');
      return null;
    }
  }

  /// Loads a single seller's public listings. Used by SellerProfileScreen when
  /// the seller was opened from a feed card that only contains a snapshot.
  Future<List<Map<String, dynamic>>?> fetchSellerListings(String sellerId) async {
    if (!ready || sellerId.isEmpty) return null;
    try {
      final rows = await _c!
          .from('listings')
          .select()
          .eq('seller_id', sellerId)
          .order('created_at', ascending: false)
          .limit(200)
          .timeout(_t);
      return List<Map<String, dynamic>>.from(rows);
    } catch (e) {
      debugPrint('fetchSellerListings failed: $e');
      return null;
    }
  }

  /// Latest public snapshot for a seller (name, avatar, phone, wilaya).
  /// Returns null when there is no cloud row for this seller.
  Future<Map<String, dynamic>?> fetchSellerRow(String sellerId) async {
    if (!ready || sellerId.isEmpty) return null;
    try {
      final rows = await _c!
          .from('listings')
          .select()
          .eq('seller_id', sellerId)
          .order('created_at', ascending: false)
          .limit(1)
          .timeout(_t);
      if (rows.isEmpty) return null;
      return Map<String, dynamic>.from(rows.first);
    } catch (e) {
      debugPrint('fetchSellerRow failed: $e');
      return null;
    }
  }

  /// Uploads the picked photos first (so the row only carries public
  /// Storage URLs), then inserts the listing row. Throws on failure; the
  /// caller decides how to surface the error.
  Future<bool> publish(
    Item i,
    UserProfile u, {
    List<XFile>? xFiles,
    List<Uint8List>? bytes,
  }) async {
    final currentUser = user;
    if (!isReady || currentUser == null) {
      throw const AuthException('Please sign in to publish a listing.');
    }
    final sellerId = currentUser.id;
    // Photos first: only the returned public URLs are kept in `i.photos`.
    final urls = await _upload(i, sellerId, xFiles: xFiles, bytes: bytes);
    i.photos = urls;

    var avatar = (i.sellerAvatar ?? u.avatarPath ?? '').trim();
    if (avatar.isNotEmpty && !avatar.startsWith('http')) {
      final uploaded = await uploadAvatar(sellerId, avatar);
      if (uploaded != null && uploaded.startsWith('http')) {
        avatar = uploaded;
        i.sellerAvatar = uploaded;
      }
    }

    await _c!.from('listings').insert({
      'id': i.id,
      'seller_id': sellerId,
      'seller_name': u.name,
      'seller_phone': u.phone,
      'seller_wilaya': u.wilaya,
      'seller_avatar': avatar.startsWith('http') ? avatar : null,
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
      'photos': urls,
      'latitude': i.latitude,
      'longitude': i.longitude,
      'location_label': i.locationLabel,
      'sold': i.sold,
      'status': i.status,
      'buyer_id': i.buyerId,
    }).timeout(const Duration(seconds: 15));
    return true;
  }

  Future<bool> deleteListing(Item item) async {
    if (!isReady || user?.id != item.sellerId) return false;
    try {
      await Supabase.instance.client
          .from('messages')
          .delete()
          .eq('listing_id', item.id)
          .timeout(_t);
      await _c!.from('listings').delete().eq('id', item.id).eq('seller_id', user!.id).timeout(_t);
      final paths = <String>[];
      final marker = '/storage/v1/object/public/$_photoBucket/';
      for (final photo in item.photos) {
        final index = photo.indexOf(marker);
        if (index >= 0) paths.add(Uri.decodeComponent(photo.substring(index + marker.length)));
      }
      if (paths.isNotEmpty) {
        try { await _c!.storage.from(_photoBucket).remove(paths).timeout(_t); }
        catch (e) { debugPrint('listing photo cleanup failed: $e'); }
      }
      return true;
    } catch (e) {
      debugPrint('deleteListing failed: $e');
      return false;
    }
  }

  Future<List<String>> _upload(
    Item i,
    String userId, {
    List<XFile>? xFiles,
    List<Uint8List>? bytes,
  }) async {
    final out = <String>[];
    final count = xFiles != null && xFiles.length > i.photos.length
        ? xFiles.length
        : i.photos.length;
    final store = (_c ?? Supabase.instance.client).storage.from(_photoBucket);

    for (var index = 0; index < count; index++) {
      final photo = index < i.photos.length ? i.photos[index].trim() : '';
      if (photo.startsWith('http://') || photo.startsWith('https://')) {
        out.add(photo);
        continue;
      }

      Uint8List? data;
      if (xFiles != null && index < xFiles.length) {
        data = await xFiles[index].readAsBytes();
      } else if (bytes != null && index < bytes.length) {
        data = bytes[index];
      } else if (photo.isNotEmpty) {
        final file = File(photo);
        if (await file.exists()) {
          data = await file.readAsBytes();
        }
      }

      if (data == null || data.isEmpty) continue;

      final path = '$userId/${DateTime.now().millisecondsSinceEpoch}_$index.jpg';
      try {
        await store.uploadBinary(
          path,
          data,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: true,
          ),
        );
      } on StorageException {
        rethrow;
      }

      final publicUrl = store.getPublicUrl(path).trim();
      if (publicUrl.isNotEmpty &&
          (publicUrl.startsWith('http://') ||
              publicUrl.startsWith('https://'))) {
        out.add(publicUrl);
      }
    }
    return out;
  }

  /// Maps a Supabase `listings` row to the UI model. All seller fields are
  /// copied explicitly so Listing Detail / Seller Profile never need a join.
  Item itemFromRow(Map<String, dynamic> r) {
    final sellerId = (r['seller_id'] as String?)?.trim();
    final location = (r['location'] as String?) ?? '';
    final sellerWilaya = (r['seller_wilaya'] as String?)?.trim();
    final status = (r['status'] as String?)?.trim().toLowerCase() ??
        (r['sold'] == true ? 'sold' : 'active');
    final sold = r['sold'] == true || status == 'sold';
    return Item(
      id: '${r['id']}',
      title: (r['title'] as String?) ?? '',
      description: (r['description'] as String?) ?? '',
      category: (r['category'] as String?) ?? 'Women',
      subcategory: (r['subcategory'] as String?) ?? 'Clothing',
      brand: (r['brand'] as String?) ?? '',
      size: (r['size'] as String?) ?? 'M',
      condition: (r['condition'] as String?) ?? 'Good',
      location: location,
      commune: (r['commune'] as String?) ?? '',
      color: (r['color'] as String?) ?? '',
      price: (r['price'] as num?)?.toInt() ?? 0,
      photos: [
        for (final p in (r['photos'] as List?) ?? const <dynamic>[])
          if ('$p'.trim().isNotEmpty) '$p'.trim(),
      ],
      seller: (r['seller_name'] as String?)?.trim() ?? '',
      sellerId: sellerId,
      sellerPhone: (r['seller_phone'] as String?)?.trim(),
      sellerWilaya: (sellerWilaya != null && sellerWilaya.isNotEmpty)
          ? sellerWilaya
          : (location.isEmpty ? null : location),
      sellerAvatar: (r['seller_avatar'] as String?)?.trim(),
      sellerRating: (r['seller_rating'] as num?)?.toDouble() ?? 0,
      sellerReviews: (r['seller_reviews'] as num?)?.toInt() ?? 0,
      likes: (r['likes_count'] as num?)?.toInt() ??
          (r['likes'] as num?)?.toInt() ??
          0,
      comments: (r['comments_count'] as num?)?.toInt() ??
          (r['comments'] as num?)?.toInt() ??
          0,
      sold: sold,
      status: sold ? 'sold' : status,
      buyerId: r['buyer_id'] as String?,
      latitude: double.tryParse('${r['latitude'] ?? ''}'),
      longitude: double.tryParse('${r['longitude'] ?? ''}'),
      mine: sellerId != null && sellerId.isNotEmpty && sellerId == user?.id,
      posted: _ago(DateTime.tryParse('${r['created_at']}')),
    );
  }

  static String _ago(DateTime? t) {
    if (t == null) return 'recently';
    final d = DateTime.now().difference(t).inDays;
    if (d <= 0) return 'today';
    if (d == 1) return '1_day';
    return 'days:$d';
  }

  // ---------- likes ----------
  Future<List<Map<String, dynamic>>?> fetchAllLikes() async {
    if (!isReady) return null;
    try {
      final rows = await _c!
          .from('likes')
          .select('listing_id, user_id')
          .timeout(_t);
      return List<Map<String, dynamic>>.from(rows);
    } catch (e) {
      debugPrint('fetchAllLikes failed: $e');
      return null;
    }
  }

  Future<Set<String>?> fetchLikedListingIds() async {
    final me = user?.id;
    if (!isReady || me == null) return null;
    try {
      final rows = await _c!
          .from('likes')
          .select('listing_id')
          .eq('user_id', me)
          .timeout(_t);
      return {
        for (final r in rows)
          if (r['listing_id'] != null) '${r['listing_id']}',
      };
    } catch (e) {
      debugPrint('fetchLikedListingIds failed: $e');
      return null;
    }
  }

  Future<bool> setLike(String listingId, bool liked, int likesCount) async {
    final me = user?.id;
    if (!isReady || me == null || listingId.isEmpty) return false;
    try {
      if (liked) {
        await _c!
            .from('likes')
            .upsert(
              {'user_id': me, 'listing_id': listingId},
              onConflict: 'user_id,listing_id',
            )
            .timeout(_t);
      } else {
        await _c!
            .from('likes')
            .delete()
            .eq('user_id', me)
            .eq('listing_id', listingId)
            .timeout(_t);
      }
      await _c!
          .from('listings')
          .update({'likes_count': likesCount})
          .eq('id', listingId)
          .timeout(_t);
      return true;
    } catch (e) {
      debugPrint('setLike failed: $e');
      return false;
    }
  }

  // ---------- comments ----------
  Future<List<Comment>?> fetchComments(String listingId) async {
    if (!isReady || listingId.isEmpty) return null;
    try {
      final rows = await _c!
          .from('comments')
          .select()
          .eq('listing_id', listingId)
          .order('created_at', ascending: true)
          .timeout(_t);
      return [
        for (final r in rows)
          Comment(
            ((r['user_name'] as String?) ?? '').trim().isEmpty
                ? 'Member'
                : (r['user_name'] as String).trim(),
            (r['content'] as String?) ?? '',
            createdAt: DateTime.tryParse('${r['created_at'] ?? ''}'),
            id: '${r['id'] ?? ''}',
            userId: '${r['user_id'] ?? ''}',
          ),
      ];
    } catch (e) {
      debugPrint('fetchComments failed: $e');
      return null;
    }
  }

  Future<bool> deleteComment(String commentId, {String? listingId}) async {
    if (!isReady || commentId.isEmpty) return false;
    await Supabase.instance.client.from('comments').delete().eq('id', commentId);
    if (listingId != null && listingId.isNotEmpty) {
      final rows = await Supabase.instance.client.from('comments').select('id').eq('listing_id', listingId);
      await Supabase.instance.client.from('listings').update({'comments_count': rows.length}).eq('id', listingId);
    }
    return true;
  }

  Future<String?> addComment(
    String listingId,
    String userName,
    String content,
    int commentsCount,
  ) async {
    final me = user?.id;
    if (!isReady || me == null || listingId.isEmpty) return null;
    final row = await Supabase.instance.client.from('comments').insert({
      'listing_id': listingId,
      'user_id': me,
      'user_name': userName,
      'content': content,
    }).select().single();
    final commentId = '${row['id']}';
    try {
      await Supabase.instance.client
          .from('listings')
          .update({'comments_count': commentsCount})
          .eq('id', listingId)
          .timeout(_t);
    } catch (e) {
      debugPrint('update comment count failed: $e');
    }
    return commentId;
  }

  // ---------- orders ----------
  Future<void> createOrder(
    Order o, {
    required String buyerName,
  }) async {
    final me = user?.id;
    if (!isReady || me == null) throw const AuthException('Please sign in to complete this purchase.');
    final item = o.item;
    final client = Supabase.instance.client;
    final sellerId = item.sellerId ?? '';
    final threadId = discussionThreadId(item.id, sellerId, me);
    await client.from('orders').upsert({
        'listing_id': item.id,
        'listing_title': item.title,
        'listing_photo': item.photos.isNotEmpty ? item.photos.first : '',
        'price': item.price,
        'buyer_id': me,
        'buyer_name': buyerName,
        'seller_id': item.sellerId,
        'seller_name': item.seller,
        'wilaya': item.locationLabel,
        'status': 'awaiting_handover',
      }, onConflict: 'listing_id,buyer_id').select().single();
    await client.from('messages').insert({
      'thread_id': threadId,
      'listing_id': item.id,
      'listing_title': item.title,
      'sender_id': me,
      'sender_name': buyerName,
      'receiver_id': item.sellerId,
      'receiver_name': item.seller,
      'content': 'Purchase confirmed: ${item.title}',
      'message_type': 'purchase',
    }).select().single();
  }

  Future<List<Map<String, dynamic>>?> fetchOrders() async {
    final me = user?.id;
    if (!isReady || me == null) return null;
    try {
      final rows = await _c!
          .from('orders')
          .select()
          .or('buyer_id.eq.$me,seller_id.eq.$me')
          .order('created_at', ascending: false)
          .timeout(_t);
      return List<Map<String, dynamic>>.from(rows);
    } catch (e) {
      debugPrint('fetchOrders failed: $e');
      return null;
    }
  }

  Future<void> confirmCashHandover({
    required Order order,
    required String threadId,
    required String actorName,
  }) async {
    final current = Supabase.instance.client.auth.currentUser;
    final sellerId = current?.id;
    final actor = currentActorName(fallback: actorName);
    final buyerId = order.buyerId;
    if (!isReady || sellerId == null || buyerId == null || buyerId.isEmpty) {
      throw const AuthException('This order cannot be confirmed from this account.');
    }
    final client = Supabase.instance.client;
    await client
        .from('orders')
        .update({'status': 'bought'})
        .eq('id', order.id)
        .eq('seller_id', sellerId)
        .select('id')
        .single();
    await client
        .from('listings')
        .update({'sold': true, 'status': 'sold', 'buyer_id': buyerId})
        .eq('id', order.item.id)
        .eq('seller_id', sellerId)
        .select('id')
        .single();
    await client.from('messages').insert({
      'thread_id': threadId,
      'listing_id': order.item.id,
      'listing_title': order.item.title,
      'sender_id': sellerId,
      'sender_name': actor,
      'receiver_id': buyerId,
      'receiver_name': order.buyerName,
      'content': '$actor a confirmé la remise en main propre de « ${order.item.title} ».',
      'message_type': 'handover',
    }).select().single();
    await _deleteListingMessages(client, order.item.id);
    await sendNotification(
      targetUserId: buyerId,
      type: 'cash_handover',
      actorName: actor,
      body: '$actor a confirmé la remise en main propre de « ${order.item.title} ».',
      referenceId: order.item.id,
    );
  }

  Future<List<Review>> fetchReviewsForSeller(String sellerId) async {
    if (!isReady || sellerId.isEmpty) return const [];
    try {
      final rows = await Supabase.instance.client
          .from('reviews')
          .select()
          .eq('seller_id', sellerId)
          .order('created_at', ascending: false)
          .timeout(_t);
      return [for (final row in rows) _reviewFromRow(Map<String, dynamic>.from(row))];
    } catch (e) {
      debugPrint('fetchReviewsForSeller failed: $e');
      return const [];
    }
  }

  Future<bool> hasReviewedOrder(String orderId) async {
    final reviewerId = user?.id;
    if (!isReady || reviewerId == null || orderId.isEmpty) return false;
    try {
      final rows = await Supabase.instance.client
          .from('reviews')
          .select('id')
          .eq('order_id', orderId)
          .eq('reviewer_id', reviewerId)
          .limit(1)
          .timeout(_t);
      return rows.isNotEmpty;
    } catch (e) {
      debugPrint('hasReviewedOrder failed: $e');
      return false;
    }
  }

  Future<Review> submitReview({
    required Order order,
    required String reviewerName,
    required int rating,
    required String comment,
  }) async {
    final reviewerId = Supabase.instance.client.auth.currentUser?.id;
    final sellerId = order.sellerId ?? order.item.sellerId;
    if (!isReady || reviewerId == null || sellerId == null || sellerId.isEmpty) {
      throw const AuthException('Sign in as the buyer to leave a review.');
    }
    if (order.buyerId != reviewerId || !_isCompletedOrder(order.status)) {
      throw const AuthException('Only the buyer can review after the handover.');
    }
    final row = await Supabase.instance.client.from('reviews').insert({
      'order_id': order.id,
      'listing_id': order.item.id,
      'listing_title': order.item.title,
      'reviewer_id': reviewerId,
      'reviewer_name': reviewerName,
      'seller_id': sellerId,
      'rating': rating.clamp(1, 5),
      'comment': comment.trim(),
    }).select().single();
    return _reviewFromRow(Map<String, dynamic>.from(row));
  }

  static bool _isCompletedOrder(String status) =>
      status.toLowerCase() == 'bought' || status.toLowerCase() == 'completed';

  static Review _reviewFromRow(Map<String, dynamic> row) {
    final createdAt = DateTime.tryParse(row['created_at']?.toString() ?? '');
    return Review(
      (row['reviewer_name']?.toString().trim().isNotEmpty ?? false)
          ? row['reviewer_name'].toString().trim()
          : 'Buyer',
      (row['rating'] as num?)?.round() ?? 0,
      row['comment']?.toString() ?? '',
      createdAt == null
          ? ''
          : '${createdAt.year.toString().padLeft(4, '0')}-${createdAt.month.toString().padLeft(2, '0')}-${createdAt.day.toString().padLeft(2, '0')}',
      id: row['id']?.toString() ?? '',
      orderId: row['order_id']?.toString() ?? '',
      listingId: row['listing_id']?.toString() ?? '',
      listingTitle: row['listing_title']?.toString() ?? '',
      sellerId: row['seller_id']?.toString() ?? '',
      createdAt: createdAt,
    );
  }

  // ---------- messages ----------
  Future<List<Map<String, dynamic>>?> fetchMessages() async {
    final me = user?.id;
    if (!isReady || me == null) return null;
    try {
      final rows = await _c!
          .from('messages')
          .select()
          .or('sender_id.eq.$me,receiver_id.eq.$me')
          .order('created_at', ascending: true)
          .timeout(_t);
      return List<Map<String, dynamic>>.from(rows);
    } catch (e) {
      debugPrint('fetchMessages failed: $e');
      return null;
    }
  }

  Future<Set<String>?> fetchSoldListingIds() async {
    if (!isReady) return null;
    try {
      final rows = await _c!
          .from('listings')
          .select('id')
          .or('status.eq.sold,sold.eq.true')
          .timeout(_t);
      return {for (final row in rows) '${row['id'] ?? ''}'};
    } catch (e) {
      debugPrint('fetchSoldListingIds failed: $e');
      return null;
    }
  }

  Future<Set<String>?> fetchListingIds() async {
    if (!isReady) return null;
    try {
      final rows = await _c!.from('listings').select('id').timeout(_t);
      return {for (final row in rows) '${row['id'] ?? ''}'};
    } catch (e) {
      debugPrint('fetchListingIds failed: $e');
      return null;
    }
  }

  Future<void> _deleteListingMessages(SupabaseClient client, String listingId) async {
    if (listingId.isEmpty) return;
    await client.from('messages').delete().eq('listing_id', listingId);
  }

  Future<bool> sendMessage({
    String? listingId,
    String? listingTitle,
    String? listingSellerId,
    required String receiverId,
    required String senderName,
    required String receiverName,
    required String content,
    int? offer,
  }) async {
    final currentUser = Supabase.instance.client.auth.currentUser;
    if (!isReady || currentUser == null) {
      throw const AuthException('Please sign in to send a message.');
    }
    if (receiverId.isEmpty) throw ArgumentError('A recipient is required.');
    final senderId = currentUser.id;
    final listing = listingId == null || listingSellerId != null ? null : await clientListing(listingId);
    final sellerId = listingSellerId ?? listing?['seller_id']?.toString() ??
        (senderId == _c!.auth.currentUser?.id ? receiverId : senderId);
    final buyerId = senderId == sellerId ? receiverId : senderId;
    final threadId = discussionThreadId(listingId ?? 'direct', sellerId, buyerId);
    await _c!.from('messages').insert({
        'thread_id': threadId,
        'listing_id': listingId,
        'listing_title': listingTitle,
        'sender_id': currentUser.id,
        'sender_name': senderName,
        'receiver_id': receiverId,
        'receiver_name': receiverName,
        'content': content,
        'offer': offer,
        'offer_price': offer,
        'offer_status': offer == null ? null : 'pending',
        'message_type': offer == null ? 'message' : 'offer',
      }).select().single();
    return true;
  }

  Future<void> sendOffer({
    required String listingId,
    required String listingTitle,
    required String receiverId,
    required String senderName,
    required String receiverName,
    required int offerPrice,
    required String sellerId,
  }) async {
    await sendMessage(
      listingId: listingId,
      listingTitle: listingTitle,
      listingSellerId: sellerId,
      receiverId: receiverId,
      senderName: senderName,
      receiverName: receiverName,
      content: 'Offer: $offerPrice',
      offer: offerPrice,
    );
  }

  Future<void> updateOfferStatus({
    required String messageId,
    required String buyerId,
    required String listingId,
    required String status,
    required String actorName,
    required Item item,
    required int offerPrice,
  }) async {
    final actor = currentActorName(fallback: actorName);
    await Supabase.instance.client.from('messages').update({'offer_status': status}).eq('id', messageId);
    if (status == 'accepted') {
      final client = Supabase.instance.client;
      final existing = await client.from('orders').select('id').eq('listing_id', listingId).eq('buyer_id', buyerId).limit(1);
      final order = <String, dynamic>{
        'listing_id': listingId,
        'listing_title': item.title,
        'listing_photo': item.photos.isNotEmpty ? item.photos.first : '',
        'price': offerPrice,
        'buyer_id': buyerId,
        'seller_id': item.sellerId,
        'seller_name': item.seller,
        'wilaya': item.locationLabel,
        'status': 'awaiting_handover',
      };
      if (existing.isEmpty) {
        await client.from('orders').insert(order);
      } else {
        await client.from('orders').update(order).eq('id', existing.first['id']);
      }
      final threadId = discussionThreadId(listingId, item.sellerId ?? '', buyerId);
      await client.from('messages').insert({
        'thread_id': threadId, 'listing_id': listingId, 'listing_title': item.title,
        'sender_id': item.sellerId, 'sender_name': actor, 'receiver_id': buyerId,
        'content': 'Your offer of $offerPrice DZD was accepted.', 'message_type': 'system',
      });
    }
    await sendNotification(
      targetUserId: buyerId,
      type: 'offer_$status',
      actorName: actor,
      body: status == 'accepted'
          ? '$actor a accepté votre offre pour l’annonce « $listingId ».'
          : '$actor a refusé votre offre pour l’annonce « $listingId ».',
      referenceId: status == 'accepted'
          ? discussionThreadId(listingId, item.sellerId ?? '', buyerId)
          : listingId,
    );
  }

  Future<Map<String, dynamic>?> clientListing(String id) async {
    try {
      final row = await _c!.from('listings').select('seller_id').eq('id', id).maybeSingle();
      return row == null ? null : Map<String, dynamic>.from(row);
    } catch (_) { return null; }
  }

  Future<void> notifyFollowersNewListing(Item item, {String? actorName}) async {
    final me = user?.id;
    if (!isReady || me == null) return;
    final actor = currentActorName(fallback: actorName);
    try {
      final rows = await Supabase.instance.client.from('follows').select('follower_id').eq('following_id', me);
      for (final row in rows) {
        final followerId = '${row['follower_id'] ?? ''}';
        if (followerId.isEmpty) continue;
        await sendNotification(
          targetUserId: followerId,
          type: 'new_listing',
          actorName: actor,
          body: '$actor a publié une nouvelle annonce : « ${item.title} ».',
          referenceId: item.id,
        );
      }
    } catch (e) {
      debugPrint('notifyFollowersNewListing failed: $e');
    }
  }

  // ---------- notifications ----------
  Future<void> sendNotification({
    required String targetUserId,
    required String type,
    required String actorName,
    required String body,
    String? referenceId,
    bool allowSelf = false,
  }) async {
    final me = user?.id;
    if (!isReady || targetUserId.isEmpty || (!allowSelf && targetUserId == me)) {
      return;
    }
    try {
      final actor = currentActorName(fallback: actorName);
      await _c!.from('notifications').insert({
        'user_id': targetUserId,
        'type': type,
        'title': actor,
        'body': body,
        'reference_id': referenceId,
        'is_read': false,
      }).timeout(_t);
    } on PostgrestException catch (e) {
      debugPrint('sendNotification failed: $e');
    } catch (e) {
      debugPrint('sendNotification failed: $e');
    }
  }

  Future<List<Map<String, dynamic>>?> fetchNotifications() async {
    final me = user?.id;
    if (!isReady || me == null) return null;
    try {
      final rows = await _c!
          .from('notifications')
          .select()
          .eq('user_id', me)
          .order('created_at', ascending: false)
          .timeout(_t);
      return List<Map<String, dynamic>>.from(rows);
    } catch (e) {
      debugPrint('fetchNotifications failed: $e');
      return null;
    }
  }

  Future<void> markNotificationRead(String id) async {
    final me = user?.id;
    if (!isReady || me == null || id.isEmpty) return;
    try {
      await _c!
          .from('notifications')
          .update({'is_read': true})
          .eq('id', id)
          .eq('user_id', me)
          .timeout(_t);
    } catch (e) {
      debugPrint('markNotificationRead failed: $e');
    }
  }

  Future<void> deleteNotification(String id) async {
    final me = user?.id;
    if (!isReady || me == null || id.isEmpty) return;
    try {
      await _c!
          .from('notifications')
          .delete()
          .eq('id', id)
          .eq('user_id', me)
          .timeout(_t);
    } catch (e) {
      debugPrint('deleteNotification failed: $e');
    }
  }

  Future<void> clearNotifications() async {
    final me = user?.id;
    if (!isReady || me == null) return;
    try {
      await _c!
          .from('notifications')
          .delete()
          .eq('user_id', me)
          .timeout(_t);
    } catch (e) {
      debugPrint('clearNotifications failed: $e');
    }
  }
}

// ───────────── external services (share_plus + url_launcher) ─────────────
String _wilayaName(String w) => w.replaceFirst(RegExp(r'^\d+\s*-\s*'), '');

Future<void> shareItem(BuildContext context, Item i) => Share.share(
      context.tr('share_text', {
        'title': i.title,
        'size': i.size,
        'price': dzd(i.price),
        'place': i.locationLabel,
      }),
      subject: i.title,
    );

Future<bool> _open(Uri u) async {
  try {
    return await launchUrl(u, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

Future<void> openMeetupMap(BuildContext context, Item i) async {
  final Uri mapUri;
  if (i.latitude != null && i.longitude != null) {
    mapUri = Uri.parse('https://www.google.com/maps/search/?api=1&query=${i.latitude},${i.longitude}');
  } else {
    final q = Uri.encodeComponent('${_wilayaName(i.location)}, Algeria');
    mapUri = Uri.parse('https://www.google.com/maps/search/?api=1&query=$q');
  }
  final ok = await _open(mapUri);
  if (!ok && context.mounted) toast(context, context.tr('map_fail'));
}

Future<void> contactSeller(BuildContext context, Item i) async {
  final d = (i.sellerPhone ?? '').replaceAll(RegExp(r'[^0-9]'), '');
  if (d.isEmpty) return toast(context, context.tr('no_phone', {'name': i.seller}));
  // 0555… -> 213555…
  final n = d.startsWith('0') ? '213${d.substring(1)}' : d;
  final msg = Uri.encodeComponent(
    context.tr('wa_message', {'title': i.title, 'price': dzd(i.price)}),
  );
  final ok = await _open(Uri.parse('https://wa.me/$n?text=$msg')) ||
      await _open(Uri.parse('tel:+$n'));
  if (!ok && context.mounted) toast(context, context.tr('wa_fail'));
}

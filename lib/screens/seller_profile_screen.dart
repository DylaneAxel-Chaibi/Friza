import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../services/backend_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/review_feed.dart';
import 'follow_list_screen.dart';
import 'welcome_screen.dart';

/// Opens another seller's public profile. Own listings jump back to the
/// Profile tab instead of pushing a duplicate public profile.
void openSeller(BuildContext context, Item item) {
  final s = AppScope.of(context);
  final isMe = item.mine ||
      (item.sellerId != null &&
          item.sellerId!.isNotEmpty &&
          item.sellerId == s.sellerId);
  if (isMe && s.loggedIn) {
    s.update(() => s.tab = 3);
    Navigator.of(context).popUntil((route) => route.isFirst);
    return;
  }
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => SellerProfileScreen(
        sellerId: item.sellerId,
        sellerName: item.seller,
        avatar: item.sellerAvatar,
        wilaya: item.sellerWilaya ?? item.location,
      ),
    ),
  );
}

class SellerProfileScreen extends StatefulWidget {
  const SellerProfileScreen({
    super.key,
    required this.sellerName,
    this.sellerId,
    this.avatar,
    this.wilaya,
  });

  final String sellerName;
  final String? sellerId;
  final String? avatar;
  final String? wilaya;

  @override
  State<SellerProfileScreen> createState() => _SellerProfileScreenState();
}

class _SellerProfileScreenState extends State<SellerProfileScreen> {
  bool _started = false;
  bool _loading = false;
  bool _followingBusy = false;
  DateTime? _joinedAt;
  String? _reviewsFor;
  Future<List<Review>>? _reviewsFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final id = widget.sellerId;
    if (id != null && id.isNotEmpty) {
      if (id == BackendService.instance.user?.id) {
        _joinedAt =
            DateTime.tryParse(BackendService.instance.user?.createdAt ?? '');
      }
      _loading = true;
      final s = AppScope.of(context);
      unawaited(s.loadSeller(id).then((_) {
        if (mounted) setState(() => _loading = false);
      }));
      unawaited(BackendService.instance.fetchSellerRow(id).then((row) {
        final dt = DateTime.tryParse('${row?['created_at'] ?? ''}');
        if (mounted && dt != null && _joinedAt == null) {
          setState(() => _joinedAt = dt);
        }
      }));
      unawaited(s.loadFollowingCount(id));
      unawaited(s.loadFollowerCount(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final items = s.bySeller(widget.sellerId, widget.sellerName);
    final stats = s.sellerStats(widget.sellerId, widget.sellerName);
    final photo = _photo(items);
    final place = _place(items);
    final isMe = s.loggedIn &&
        (widget.sellerId != null &&
            widget.sellerId!.isNotEmpty &&
            widget.sellerId == s.sellerId);
    final canFollow = !isMe &&
        widget.sellerId != null &&
        widget.sellerId!.trim().isNotEmpty;
    final following = s.isFollowing(widget.sellerId);
    final followers = s.followersFor(widget.sellerId);
    final name = widget.sellerName.trim().isEmpty
        ? context.tr('member_badge')
        : widget.sellerName;
    final reviewSellerId = widget.sellerId ?? '';
    if (_reviewsFor != reviewSellerId) {
      _reviewsFor = reviewSellerId;
      _reviewsFuture = s.fetchReviewsForSeller(reviewSellerId);
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
      appBar: AppBar(
        title: Text(
          widget.sellerName.isEmpty
              ? context.tr('seller_profile')
              : widget.sellerName,
        ),
        bottom: TabBar(
          onTap: (index) {
            if (index == 1) {
              setState(() {
                _reviewsFor = reviewSellerId;
                _reviewsFuture = s.fetchReviewsForSeller(reviewSellerId);
              });
            }
          },
          labelColor: C.coral,
          unselectedLabelColor: C.muted,
          indicatorColor: C.coral,
          tabs: [
            Tab(text: context.tr('listings')),
            Tab(text: context.tr('reviews')),
          ],
        ),
      ),
      body: TabBarView(children: [
        ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Column(children: [
            Avatar(name: name, path: photo, radius: 42),
            const SizedBox(height: 10),
            Text(name,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            if (isMe)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: C.leaf.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  context.tr('your_profile'),
                  style: const TextStyle(
                    color: C.leaf,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: C.coral.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                context.formatMemberSince(_joinedAt),
                style: const TextStyle(
                  color: C.coral,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
            if (place.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.place, size: 16, color: C.coral),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    place,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: C.coral,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ]),
            ],
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
              _stat('${stats.sold}/${stats.total}', context.tr('sold')),
              _stat(
                '$followers',
                context.tr('followers_label'),
                onTap: widget.sellerId == null || widget.sellerId!.isEmpty
                    ? null
                    : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => FollowListScreen(
                        userId: widget.sellerId!,
                        showFollowers: true,
                      ),
                    ),
                  ),
              ),
              _stat(
                '${s.followingFor(widget.sellerId)}',
                context.tr('following_label'),
                onTap: widget.sellerId == null || widget.sellerId!.isEmpty
                    ? null
                    : () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => FollowListScreen(
                        userId: widget.sellerId!,
                        showFollowers: false,
                      ),
                    ),
                  ),
              ),
            ]),
            if (canFollow) ...[
              const SizedBox(height: 16),
              _followButton(context, s, following),
              const SizedBox(height: 6),
              Text(
                context.tr('followers_count', {'count': '$followers'}),
                style: const TextStyle(color: C.muted, fontSize: 12),
              ),
            ],
            const SizedBox(height: 8),
          ]),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              context.tr('seller_listings', {'name': name}),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
          if (_loading && items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator(color: C.coral)),
            )
          else if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Text(
                  context.tr('empty_seller'),
                  style: const TextStyle(color: C.muted),
                ),
              ),
            )
          else
            MasonryGrid(items: items),
        ],
        ),
        FutureBuilder<List<Review>>(
          future: _reviewsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: C.coral));
            }
            return ReviewFeed(reviews: snapshot.data ?? const []);
          },
        ),
      ]),
      ),
    );
  }

  String? _photo(List<Item> items) {
    final own = widget.avatar;
    if (own != null && own.isNotEmpty) return own;
    for (final i in items) {
      final p = i.sellerAvatar;
      if (p != null && p.isNotEmpty) return p;
    }
    return null;
  }

  String _place(List<Item> items) {
    final w = widget.wilaya;
    if (w != null && w.isNotEmpty) return w;
    for (final i in items) {
      final p = i.sellerWilaya;
      if (p != null && p.isNotEmpty) return p;
      if (i.location.isNotEmpty) return i.location;
    }
    return '';
  }

  Widget _followButton(BuildContext context, AppState s, bool following) {
    return OutlinedButton.icon(
      onPressed: _followingBusy
          ? null
          : () async {
              if (!await requireAuth(context)) return;
              if (!mounted) return;
              setState(() => _followingBusy = true);
              await s.toggleFollow(widget.sellerId);
              if (mounted) setState(() => _followingBusy = false);
            },
      icon: Icon(
        following ? Icons.check : Icons.person_add_alt_1,
        size: 18,
      ),
      label: Text(context.tr(following ? 'following' : 'follow')),
      style: OutlinedButton.styleFrom(
        foregroundColor: following ? C.leaf : C.coral,
        side: BorderSide(color: following ? C.leaf : C.coral),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        minimumSize: const Size(140, 40),
      ),
    );
  }

  Widget _stat(String n, String label, {VoidCallback? onTap}) {
    final col = Column(children: [
      Text(n,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      const SizedBox(height: 2),
      Text(
        label,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: C.muted, fontSize: 11),
      ),
    ]);
    return Expanded(
      child: onTap == null
          ? col
          : InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: col,
              ),
            ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../services/backend_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/product_image.dart';
import '../widgets/review_feed.dart';
import 'edit_profile_screen.dart';
import 'follow_list_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _q = '';
  String? _countsFor;
  String? _reviewsFor;
  Future<List<Review>>? _reviewsFuture;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final s = AppScope.of(context);
    final userId = s.sellerId;
    if (userId.isEmpty || _countsFor == userId) return;
    _countsFor = userId;
    unawaited(s.loadFollowerCount(userId));
    unawaited(s.loadFollowingCount(userId));
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return SafeArea(
      child: DefaultTabController(
        length: 3,
        child: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverToBoxAdapter(child: _header(context, s)),
            SliverToBoxAdapter(
              child: TabBar(
                onTap: (index) {
                  if (index == 1) {
                    setState(() {
                      _reviewsFor = s.sellerId;
                      _reviewsFuture = s.fetchReviewsForSeller(s.sellerId);
                    });
                  }
                },
                labelColor: C.coral,
                unselectedLabelColor: C.muted,
                indicatorColor: C.coral,
                labelStyle: const TextStyle(fontWeight: FontWeight.w700),
                tabs: [
                  Tab(text: context.tr('listings')),
                  Tab(text: context.tr('reviews')),
                  Tab(text: context.tr('about')),
                ],
              ),
            ),
          ],
          body: TabBarView(children: [_listings(s), _reviews(s), _about(s)]),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, AppState s) {
    final u = s.user;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(children: [
        Row(children: [
          const Spacer(),
          IconButton(
            tooltip: context.tr('settings'),
            icon: const Icon(Icons.settings_outlined, color: C.muted),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
          IconButton(
              tooltip: context.tr('log_out'),
              icon: const Icon(Icons.logout, color: C.muted),
              onPressed: () => confirmLogout(context)),
        ]),
        Avatar(name: u.name, path: u.avatarPath, radius: 40),
        const SizedBox(height: 10),
        Text(u.name,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(u.username, style: const TextStyle(color: C.muted)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
              color: C.coral.withAlpha(24),
              borderRadius: BorderRadius.circular(20)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.place, size: 14, color: C.coral),
            const SizedBox(width: 4),
            Flexible(
                child: Text(u.wilaya,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: C.coral,
                        fontWeight: FontWeight.w700,
                        fontSize: 12))),
          ]),
        ),
        const SizedBox(height: 8),
        Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.star, size: 16, color: Color(0xFFF5A623)),
          const SizedBox(width: 4),
          Text(context.tr('no_reviews_yet'), style: const TextStyle(color: C.muted)),
        ]),
        const SizedBox(height: 12),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 24)),
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const EditProfileScreen())),
          child: Text(context.tr('edit_profile')),
        ),
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          _stat(
            '${s.myItems.where((i) => i.sold).length}/${s.myItems.length}',
            context.tr('sold'),
          ),
          _stat(
            '${s.followersFor(s.sellerId)}',
            context.tr('followers_label'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => FollowListScreen(
                  userId: s.sellerId,
                  showFollowers: true,
                ),
              ),
            ),
          ),
          _stat(
            '${s.followingFor(s.sellerId)}',
            context.tr('following_label'),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => FollowListScreen(
                  userId: s.sellerId,
                  showFollowers: false,
                ),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: FilledButton.icon(
              icon: const Icon(Icons.receipt_long_outlined, size: 20),
              label: Text(context.tr('my_orders')),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const OrdersScreen())),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              icon: const Icon(Icons.favorite_border, size: 20),
              label: Text(context.tr('favorites')),
              onPressed: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const FavoritesScreen())),
            ),
          ),
        ]),
        const SizedBox(height: 8),
      ]),
    );
  }

  Widget _stat(String n, String l, {VoidCallback? onTap}) {
    final col = Column(children: [
      Text(n,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      Text(l, style: const TextStyle(color: C.muted, fontSize: 12)),
    ]);
    return onTap == null
        ? col
        : InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: col,
            ),
          );
  }

  Widget _listings(AppState s) {
    final q = _q.trim().toLowerCase();
    final list = s.myItems
        .where((i) => q.isEmpty || i.title.toLowerCase().contains(q))
        .toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      child: Column(children: [
        TextField(
          onChanged: (v) => setState(() => _q = v),
          decoration: InputDecoration(
              hintText: context.tr('search_listings_hint'),
              prefixIcon: const Icon(Icons.search, color: C.muted)),
        ),
        const SizedBox(height: 14),
        MasonryGrid(items: list),
      ]),
    );
  }

  Widget _reviews(AppState s) {
    if (_reviewsFor != s.sellerId) {
      _reviewsFor = s.sellerId;
      _reviewsFuture = s.fetchReviewsForSeller(s.sellerId);
    }
    return FutureBuilder<List<Review>>(
      future: _reviewsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: C.coral));
        }
        return ReviewFeed(reviews: snapshot.data ?? const []);
      },
    );
  }

  Widget _about(AppState s) {
    final u = s.user;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(u.bio.isEmpty ? context.tr('no_bio') : u.bio,
              style: TextStyle(
                  height: 1.4,
                  color: u.bio.isEmpty
                      ? C.muted
                      : Theme.of(context).colorScheme.onSurface)),
          const SizedBox(height: 16),
          _info(Icons.place_outlined, u.wilaya),
          _info(Icons.alternate_email, u.username.replaceFirst('@', '')),
          _info(
            Icons.calendar_today_outlined,
            context.formatMemberSince(
              DateTime.tryParse(BackendService.instance.user?.createdAt ?? ''),
            ),
          ),
          _info(Icons.bolt_outlined, context.tr('replies_fast')),
          if (u.phone.isNotEmpty)
            _info(Icons.verified_outlined, context.tr('phone_added')),
        ]),
      ),
    ]);
  }

  Widget _info(IconData i, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          Icon(i, size: 20, color: C.coral),
          const SizedBox(width: 10),
          Expanded(child: Text(t))
        ]),
      );
}

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final favs = AppScope.of(context).favoriteItems;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('favorites'))),
      body: favs.isEmpty
          ? Center(child: Text(context.tr('empty_favs'), style: const TextStyle(color: C.muted)))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: MasonryGrid(items: favs)),
    );
  }
}

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('my_orders'))),
      body: s.orders.isEmpty
          ? Center(child: Text(context.tr('empty_orders'), style: const TextStyle(color: C.muted)))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: s.orders.length,
              itemBuilder: (_, i) {
                final o = s.orders[i];
                final done = o.status.toLowerCase() == 'bought' ||
                    o.status.toLowerCase() == 'completed';
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(16)),
                  child: Row(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                          width: 64,
                          height: 64,
                          child: ProductImageWidget(
                              path: o.item.photos.isNotEmpty
                                  ? o.item.photos.first
                                  : '',
                              icon: o.item.icon)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(o.item.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            Text(context.tr('from_seller', {'price': dzd(o.item.price), 'seller': o.item.seller}),
                                style: const TextStyle(
                                    color: C.muted, fontSize: 12)),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: (done ? C.leaf : C.coral).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                context.trStatus(o.status),
                                style: TextStyle(
                                  color: done ? C.leaf : C.coral,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ]),
                    ),
                  ]),
                );
              },
            ),
    );
  }
}

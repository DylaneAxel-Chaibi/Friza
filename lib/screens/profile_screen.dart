import 'package:flutter/material.dart';
import '../data/mock_data.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/product_image.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return SafeArea(
      child: DefaultTabController(
        length: 3,
        child: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverToBoxAdapter(child: _header(context, s)),
            const SliverToBoxAdapter(
              child: TabBar(
                labelColor: C.coral,
                unselectedLabelColor: C.muted,
                indicatorColor: C.coral,
                labelStyle: TextStyle(fontWeight: FontWeight.w700),
                tabs: [Tab(text: 'Listings'), Tab(text: 'Reviews'), Tab(text: 'About')],
              ),
            ),
          ],
          body: TabBarView(children: [_listings(s), _reviews(), _about(s)]),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, AppState s) {
    final u = s.user;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(children: [
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(tooltip: 'Log out', icon: const Icon(Icons.logout, color: C.muted), onPressed: s.logOut),
        ),
        Avatar(name: u.name, path: u.avatarPath, radius: 40),
        const SizedBox(height: 10),
        Text(u.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(u.username, style: const TextStyle(color: C.muted)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(color: C.coral.withAlpha(24), borderRadius: BorderRadius.circular(20)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.place, size: 14, color: C.coral),
            const SizedBox(width: 4),
            Flexible(child: Text(u.wilaya, overflow: TextOverflow.ellipsis, style: const TextStyle(color: C.coral, fontWeight: FontWeight.w700, fontSize: 12))),
          ]),
        ),
        const SizedBox(height: 8),
        const Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.star, size: 16, color: Color(0xFFF5A623)),
          SizedBox(width: 4),
          Text('4.8 · 36 reviews', style: TextStyle(color: C.muted)),
        ]),
        const SizedBox(height: 12),
        OutlinedButton(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40), padding: const EdgeInsets.symmetric(horizontal: 24)),
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EditProfileScreen())),
          child: const Text('Edit profile'),
        ),
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          _stat('${s.myItems.length}', 'Listings'),
          _stat('${s.followers}', 'Followers'),
          _stat('${s.following}', 'Following'),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: FilledButton.icon(
              icon: const Icon(Icons.receipt_long_outlined, size: 20),
              label: const Text('My orders'),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const OrdersScreen())),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              icon: const Icon(Icons.favorite_border, size: 20),
              label: const Text('Favorites'),
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FavoritesScreen())),
            ),
          ),
        ]),
        const SizedBox(height: 8),
      ]),
    );
  }

  Widget _stat(String n, String l) => Column(children: [
        Text(n, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        Text(l, style: const TextStyle(color: C.muted)),
      ]);

  Widget _listings(AppState s) {
    final q = _q.trim().toLowerCase();
    final list = s.myItems.where((i) => q.isEmpty || i.title.toLowerCase().contains(q)).toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      child: Column(children: [
        TextField(
          onChanged: (v) => setState(() => _q = v),
          decoration: const InputDecoration(hintText: 'Search your listings', prefixIcon: Icon(Icons.search, color: C.muted)),
        ),
        const SizedBox(height: 14),
        MasonryGrid(items: list),
      ]),
    );
  }

  Widget _reviews() => ListView(padding: const EdgeInsets.all(16), children: [
        for (final r in MockData.reviews)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Avatar(name: r.author, radius: 16),
                const SizedBox(width: 10),
                Expanded(child: Text(r.author, style: const TextStyle(fontWeight: FontWeight.w700))),
                Text(r.when, style: const TextStyle(color: C.muted, fontSize: 12)),
              ]),
              const SizedBox(height: 8),
              Row(children: [for (var i = 0; i < 5; i++) Icon(i < r.stars ? Icons.star : Icons.star_border, size: 16, color: const Color(0xFFF5A623))]),
              const SizedBox(height: 6),
              Text(r.text),
            ]),
          ),
      ]);

  Widget _about(AppState s) {
    final u = s.user;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(u.bio.isEmpty ? 'No bio yet.' : u.bio, style: TextStyle(height: 1.4, color: u.bio.isEmpty ? C.muted : C.text)),
          const SizedBox(height: 16),
          _info(Icons.place_outlined, u.wilaya),
          _info(Icons.alternate_email, u.username.replaceFirst('@', '')),
          _info(Icons.calendar_today_outlined, 'Member since March 2025'),
          _info(Icons.bolt_outlined, 'Usually replies within an hour'),
          if (u.phone.isNotEmpty) _info(Icons.verified_outlined, 'Phone number added'),
        ]),
      ),
    ]);
  }

  Widget _info(IconData i, String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [Icon(i, size: 20, color: C.coral), const SizedBox(width: 10), Expanded(child: Text(t))]),
      );
}

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final favs = AppScope.of(context).favoriteItems;
    return Scaffold(
      appBar: AppBar(title: const Text('Favorites')),
      body: favs.isEmpty
          ? const Center(child: Text('Tap the heart on an item to save it here', style: TextStyle(color: C.muted)))
          : SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), child: MasonryGrid(items: favs)),
    );
  }
}

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('My orders')),
      body: s.orders.isEmpty
          ? const Center(child: Text('No orders yet', style: TextStyle(color: C.muted)))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: s.orders.length,
              itemBuilder: (_, i) {
                final o = s.orders[i];
                final done = o.status == 'Completed';
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                  child: Row(children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(width: 64, height: 64, child: ProductImageWidget(path: o.item.photos.first, icon: o.item.icon)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(o.item.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text('${dzd(o.item.price)} · from ${o.item.seller}', style: const TextStyle(color: C.muted, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text(o.status, style: TextStyle(color: done ? C.leaf : C.coral, fontWeight: FontWeight.w700, fontSize: 12)),
                      ]),
                    ),
                  ]),
                );
              },
            ),
    );
  }
}
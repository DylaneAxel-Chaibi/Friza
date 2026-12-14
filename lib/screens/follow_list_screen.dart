import 'package:flutter/material.dart';

import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../services/backend_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'seller_profile_screen.dart';

/// Displays the followers or following list for [userId] by querying
/// `public.follows` + `public.profiles`.
class FollowListScreen extends StatefulWidget {
  const FollowListScreen({
    super.key,
    required this.userId,
    required this.showFollowers,
  });

  final String userId;
  final bool showFollowers;

  @override
  State<FollowListScreen> createState() => _FollowListScreenState();
}

class _FollowListScreenState extends State<FollowListScreen> {
  bool _loading = true;
  List<PublicProfile> _profiles = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = widget.showFollowers
        ? await BackendService.instance.fetchFollowersList(widget.userId)
        : await BackendService.instance.fetchFollowingList(widget.userId);
    if (!mounted) return;
    setState(() {
      _profiles = list;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final title = context.tr(
      widget.showFollowers ? 'followers_label' : 'following_label',
    );
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: C.coral))
          : _profiles.isEmpty
              ? Center(
                  child: Text(
                    context.tr('no_users_yet'),
                    style: const TextStyle(color: C.muted),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _profiles.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final p = _profiles[i];
                    final display = p.name.isNotEmpty
                        ? p.name
                        : (p.username.isNotEmpty
                            ? p.username
                            : context.tr('member_badge'));
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      tileColor: Theme.of(context).cardColor,
                      leading: Avatar(
                        name: display,
                        path: p.avatarUrl,
                        radius: 22,
                      ),
                      title: Text(
                        display,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        [
                          if (p.username.isNotEmpty) p.username,
                          if (p.wilaya.isNotEmpty) p.wilaya,
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: C.muted, fontSize: 12),
                      ),
                      trailing:
                          const Icon(Icons.chevron_right, color: C.muted),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => SellerProfileScreen(
                            sellerId: p.id,
                            sellerName: display,
                            avatar: p.avatarUrl,
                            wilaya: p.wilaya,
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

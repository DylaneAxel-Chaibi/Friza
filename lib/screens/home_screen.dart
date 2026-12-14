import 'dart:async';

import 'package:flutter/material.dart';
import '../models/catalog.dart';
import '../l10n/app_l10n.dart';
import '../models/models.dart';
import '../services/backend_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'sell_screen.dart';
import 'seller_profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();
  bool _searchMembers = false;
  bool _searchingMembers = false;
  List<PublicProfile> _memberResults = const [];
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearchChanged(AppState s, String v) {
    if (!_searchMembers) {
      s.update(() => s.query = v);
      return;
    }
    _debounce?.cancel();
    final q = v.trim();
    if (q.isEmpty) {
      setState(() {
        _searchingMembers = false;
        _memberResults = const [];
      });
      return;
    }
    setState(() => _searchingMembers = true);
    _debounce = Timer(const Duration(milliseconds: 280), () async {
      final res = await BackendService.instance.searchProfiles(q);
      if (!mounted) return;
      setState(() {
        _memberResults = res;
        _searchingMembers = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final feed = s.feed;
    return SafeArea(
      child: Column(children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Align(alignment: Alignment.centerLeft, child: FrizaLogo(size: 30)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _search,
                onChanged: (v) => _onSearchChanged(s, v),
                decoration: InputDecoration(
                  hintText: context.tr(_searchMembers ? 'search_members_hint' : 'search_hint'),
                  prefixIcon: const Icon(Icons.search, color: C.muted),
                ),
              ),
            ),
            if (!_searchMembers) ...[
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () => showFilterSheet(context),
                child: Badge(
                  isLabelVisible: s.activeFilters > 0,
                  label: Text('${s.activeFilters}'),
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(color: C.coral, borderRadius: BorderRadius.circular(16)),
                    child: const Icon(Icons.tune, color: Colors.white),
                  ),
                ),
              ),
            ],
          ]),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton<bool>(
            segments: [
              ButtonSegment<bool>(
                value: false,
                icon: const Icon(Icons.checkroom_outlined, size: 16),
                label: Text(context.tr('search_articles')),
              ),
              ButtonSegment<bool>(
                value: true,
                icon: const Icon(Icons.person_search_outlined, size: 16),
                label: Text(context.tr('search_members')),
              ),
            ],
            selected: {_searchMembers},
            onSelectionChanged: (sel) {
              final next = sel.first;
              if (next == _searchMembers) return;
              setState(() => _searchMembers = next);
              if (next) {
                s.update(() => s.query = '');
                _onSearchChanged(s, _search.text);
              } else {
                s.update(() => s.query = _search.text);
              }
            },
          ),
        ),
        const SizedBox(height: 10),
        if (_searchMembers)
          Expanded(child: _membersBody())
        else ...[
          SizedBox(
            height: 40,
            child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
              GestureDetector(
                onTap: () => showBrowseSheet(context),
                child: Container(
                  width: 40,
                  height: 40,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Theme.of(context).dividerColor),
                  ),
                  child: const Icon(Icons.menu, size: 20),
                ),
              ),
              _gap(Pill(label: context.tr('all'), selected: s.category == null, onTap: () => s.update(() {
                    s.category = null;
                    s.subcategory = null;
                  }))),
              for (final c in Catalog.categories)
                _gap(Pill(label: context.trCat(c), selected: s.category == c, onTap: () => s.update(() {
                      s.category = c;
                      s.subcategory = null;
                    }))),
            ]),
          ),
          if (s.category != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SizedBox(
                height: 32,
                child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
                  _gap(Pill(compact: true, label: context.tr('all_in', {'name': context.trCat(s.category!)}), selected: s.subcategory == null, onTap: () => s.update(() => s.subcategory = null))),
                  for (final sub in Catalog.subcategories[s.category]!)
                    _gap(Pill(compact: true, label: context.trSub(sub), selected: s.subcategory == sub, onTap: () => s.update(() => s.subcategory = sub))),
                ]),
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              child: MasonryGrid(items: feed),
            ),
          ),
        ],
      ]),
    );
  }

  Widget _membersBody() {
    if (_searchingMembers) {
      return const Center(child: CircularProgressIndicator(color: C.coral));
    }
    if (_search.text.trim().isEmpty) {
      return Center(
        child: Text(
          context.tr('search_members_hint'),
          style: const TextStyle(color: C.muted),
        ),
      );
    }
    if (_memberResults.isEmpty) {
      return Center(
        child: Text(
          context.tr('no_members_found'),
          style: const TextStyle(color: C.muted),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: _memberResults.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final p = _memberResults[i];
        final display = p.name.isNotEmpty
            ? p.name
            : (p.username.isNotEmpty ? p.username : context.tr('member_badge'));
        return ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          tileColor: Theme.of(context).cardColor,
          leading: Avatar(name: display, path: p.avatarUrl, radius: 22),
          title: Text(display, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(
            [
              if (p.username.isNotEmpty) p.username,
              if (p.wilaya.isNotEmpty) p.wilaya,
            ].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: C.muted, fontSize: 12),
          ),
          trailing: const Icon(Icons.chevron_right, color: C.muted),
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
    );
  }

  Widget _gap(Widget w) => Padding(padding: const EdgeInsets.only(right: 8), child: w);
}

const _sheetShape = RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24)));

void showBrowseSheet(BuildContext context) {
  final s = AppScope.of(context);
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: _sheetShape,
    builder: (ctx) => SafeArea(
      child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(12), children: [
        Padding(padding: const EdgeInsets.all(8), child: Text(ctx.tr('browse'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
        for (final c in Catalog.categories)
          Theme(
            data: Theme.of(ctx).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              leading: Icon(categoryIcon(c), color: C.coral),
              title: Text(ctx.trCat(c), style: const TextStyle(fontWeight: FontWeight.w700)),
              children: [
                for (final sub in Catalog.subcategories[c]!)
                  ListTile(
                    dense: true,
                    title: Text(ctx.trSub(sub)),
                    onTap: () {
                      s.update(() {
                        s.category = c;
                        s.subcategory = sub;
                      });
                      Navigator.pop(ctx);
                    },
                  ),
              ],
            ),
          ),
      ]),
    ),
  );
}

void showFilterSheet(BuildContext context) {
  final s = AppScope.of(context);
  String? cat = s.category;
  final sizes = {...s.sizes};
  final conds = {...s.conditions};
  String? loc = s.location;
  String sort = s.sort;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: _sheetShape,
    builder: (ctx) => StatefulBuilder(builder: (ctx, setS) {
      Widget section(String title, List<Widget> pills) => Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: pills),
            ]),
          );
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Text(ctx.tr('filters'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const Spacer(),
              TextButton(
                onPressed: () => setS(() {
                  cat = null;
                  sizes.clear();
                  conds.clear();
                  loc = null;
                  sort = 'Newest';
                }),
                child: Text(ctx.tr('reset')),
              ),
            ]),
            Flexible(
              child: SingleChildScrollView(
                child: SizedBox(
                  width: double.infinity,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    section(ctx.tr('category'), [
                      for (final c in Catalog.categories) Pill(label: ctx.trCat(c), selected: cat == c, onTap: () => setS(() => cat = cat == c ? null : c)),
                    ]),
                    section(ctx.tr('size'), [
                      for (final z in Catalog.sizes) Pill(label: z, selected: sizes.contains(z), onTap: () => setS(() => sizes.contains(z) ? sizes.remove(z) : sizes.add(z))),
                    ]),
                    section(ctx.tr('condition'), [
                      for (final z in Catalog.conditions) Pill(label: ctx.trCond(z), selected: conds.contains(z), onTap: () => setS(() => conds.contains(z) ? conds.remove(z) : conds.add(z))),
                    ]),
                    section(ctx.tr('location'), [
                      Pill(
                        label: loc ?? ctx.tr('any_wilaya'),
                        selected: loc != null,
                        onTap: () async {
                          final p = await showLocationSheet(ctx, askCommune: false, initial: loc == null ? null : LocationPick(loc!));
                          if (p != null) setS(() => loc = p.wilaya);
                        },
                      ),
                      if (loc != null) Pill(label: ctx.tr('any_wilaya'), selected: false, onTap: () => setS(() => loc = null)),
                    ]),
                    section(ctx.tr('sort'), [
                      for (final z in Catalog.sorts) Pill(label: ctx.trSort(z), selected: sort == z, onTap: () => setS(() => sort = z)),
                    ]),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  s.update(() {
                    if (s.category != cat) s.subcategory = null;
                    s.category = cat;
                    s.sizes = sizes;
                    s.conditions = conds;
                    s.location = loc;
                    s.sort = sort;
                  });
                  Navigator.pop(ctx);
                },
                child: Text(ctx.tr('apply_filters')),
              ),
            ),
          ]),
        ),
      );
    }),
  );
}

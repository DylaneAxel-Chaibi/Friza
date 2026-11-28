import 'package:flutter/material.dart';
import '../data/mock_data.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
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
                onChanged: (v) => s.update(() => s.query = v),
                decoration: const InputDecoration(hintText: 'Search linen dress...', prefixIcon: Icon(Icons.search, color: C.muted)),
              ),
            ),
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
          ]),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 40,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
            GestureDetector(
              onTap: () => showBrowseSheet(context),
              child: Container(
                width: 40,
                height: 40,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: C.line)),
                child: const Icon(Icons.menu, size: 20),
              ),
            ),
            _gap(Pill(label: 'All', selected: s.category == null, onTap: () => s.update(() {
                  s.category = null;
                  s.subcategory = null;
                }))),
            for (final c in MockData.categories)
              _gap(Pill(label: c, selected: s.category == c, onTap: () => s.update(() {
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
                _gap(Pill(compact: true, label: 'All ${s.category}', selected: s.subcategory == null, onTap: () => s.update(() => s.subcategory = null))),
                for (final sub in MockData.subcategories[s.category]!)
                  _gap(Pill(compact: true, label: sub, selected: s.subcategory == sub, onTap: () => s.update(() => s.subcategory = sub))),
              ]),
            ),
          ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            child: MasonryGrid(items: feed),
          ),
        ),
      ]),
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
    backgroundColor: Colors.white,
    shape: _sheetShape,
    builder: (ctx) => SafeArea(
      child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(12), children: [
        const Padding(padding: EdgeInsets.all(8), child: Text('Browse', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800))),
        for (final c in MockData.categories)
          Theme(
            data: Theme.of(ctx).copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              leading: Icon(categoryIcon(c), color: C.coral),
              title: Text(c, style: const TextStyle(fontWeight: FontWeight.w700)),
              children: [
                for (final sub in MockData.subcategories[c]!)
                  ListTile(
                    dense: true,
                    title: Text(sub),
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
    backgroundColor: Colors.white,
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
              const Text('Filters', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const Spacer(),
              TextButton(
                onPressed: () => setS(() {
                  cat = null;
                  sizes.clear();
                  conds.clear();
                  loc = null;
                  sort = 'Newest';
                }),
                child: const Text('Reset'),
              ),
            ]),
            Flexible(
              child: SingleChildScrollView(
                child: SizedBox(
                  width: double.infinity,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    section('Category', [
                      for (final c in MockData.categories) Pill(label: c, selected: cat == c, onTap: () => setS(() => cat = cat == c ? null : c)),
                    ]),
                    section('Size', [
                      for (final z in MockData.sizes) Pill(label: z, selected: sizes.contains(z), onTap: () => setS(() => sizes.contains(z) ? sizes.remove(z) : sizes.add(z))),
                    ]),
                    section('Condition', [
                      for (final z in MockData.conditions) Pill(label: z, selected: conds.contains(z), onTap: () => setS(() => conds.contains(z) ? conds.remove(z) : conds.add(z))),
                    ]),
                    section('Location', [
                      for (final z in MockData.locations) Pill(label: z, selected: loc == z, onTap: () => setS(() => loc = loc == z ? null : z)),
                    ]),
                    section('Sort', [
                      for (final z in MockData.sorts) Pill(label: z, selected: sort == z, onTap: () => setS(() => sort = z)),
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
                child: const Text('Apply filters'),
              ),
            ),
          ]),
        ),
      );
    }),
  );
}

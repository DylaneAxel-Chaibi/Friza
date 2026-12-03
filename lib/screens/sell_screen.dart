import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../data/mock_data.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/product_image.dart';

// ───────────────────────── Algeria locations ─────────────────────────
const kPilotWilaya = '16 - Alger';
const kPilotCommune = 'Sidi Abdellah';
const kPilotLabel = '16 - Alger (Sidi Abdellah)';

const _wilayaNames = [
  'Adrar', 'Chlef', 'Laghouat', 'Oum El Bouaghi', 'Batna', 'Béjaïa', 'Biskra', 'Béchar', 'Blida', 'Bouira',
  'Tamanrasset', 'Tébessa', 'Tlemcen', 'Tiaret', 'Tizi Ouzou', 'Alger', 'Djelfa', 'Jijel', 'Sétif', 'Saïda',
  'Skikda', 'Sidi Bel Abbès', 'Annaba', 'Guelma', 'Constantine', 'Médéa', 'Mostaganem', "M'Sila", 'Mascara', 'Ouargla',
  'Oran', 'El Bayadh', 'Illizi', 'Bordj Bou Arréridj', 'Boumerdès', 'El Tarf', 'Tindouf', 'Tissemsilt', 'El Oued', 'Khenchela',
  'Souk Ahras', 'Tipaza', 'Mila', 'Aïn Defla', 'Naâma', 'Aïn Témouchent', 'Ghardaïa', 'Relizane', 'Timimoun', 'Bordj Badji Mokhtar',
  'Ouled Djellal', 'Béni Abbès', 'In Salah', 'In Guezzam', 'Touggourt', 'Djanet', "El M'Ghair", 'El Meniaa',
];

/// "01 - Adrar" … "58 - El Meniaa"
final List<String> kWilayas = [
  for (var i = 0; i < _wilayaNames.length; i++) '${(i + 1).toString().padLeft(2, '0')} - ${_wilayaNames[i]}',
];

class LocationPick {
  final String wilaya;
  final String commune;
  const LocationPick(this.wilaya, [this.commune = '']);
  String get label => commune.isEmpty ? wilaya : '$wilaya ($commune)';
  factory LocationPick.fromLabel(String label) {
    final m = RegExp(r'^(.*?)\s*\((.*)\)$').firstMatch(label.trim());
    return m == null ? LocationPick(label.trim()) : LocationPick(m.group(1)!.trim(), m.group(2)!.trim());
  }
}

/// Searchable wilaya picker. With [askCommune] false (e.g. Home filter) a tap returns immediately.
Future<LocationPick?> showLocationSheet(BuildContext context, {LocationPick? initial, bool askCommune = true}) =>
    showModalBottomSheet<LocationPick>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _LocationSheet(initial: initial, askCommune: askCommune),
    );

class _LocationSheet extends StatefulWidget {
  final LocationPick? initial;
  final bool askCommune;
  const _LocationSheet({this.initial, required this.askCommune});
  @override
  State<_LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends State<_LocationSheet> {
  final _search = TextEditingController();
  final _commune = TextEditingController();
  String? _sel;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _sel = widget.initial?.wilaya;
    _commune.text = widget.initial?.commune ?? '';
  }

  @override
  void dispose() {
    _search.dispose();
    _commune.dispose();
    super.dispose();
  }

  void _choose(String wilaya, {String? commune}) {
    if (!widget.askCommune) {
      Navigator.pop(context, LocationPick(wilaya));
      return;
    }
    setState(() {
      _sel = wilaya;
      if (commune != null) _commune.text = commune;
    });
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final list = kWilayas.where((w) => q.isEmpty || w.toLowerCase().contains(q)).toList();
    final showHub = q.isEmpty || kPilotLabel.toLowerCase().contains(q);
    final hubSelected = _sel == kPilotWilaya && _commune.text.trim() == kPilotCommune;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 150),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.82,
        child: Column(children: [
          const SizedBox(height: 10),
          Container(width: 40, height: 4, decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(2))),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 8, 6),
            child: Row(children: [
              const Text('Select Location', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const Spacer(),
              IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(hintText: 'Search wilaya...', prefixIcon: Icon(Icons.search, color: C.muted)),
            ),
          ),
          Expanded(
            child: ListView(padding: const EdgeInsets.symmetric(horizontal: 8), children: [
              if (showHub)
                GestureDetector(
                  onTap: () => _choose(kPilotWilaya, commune: kPilotCommune),
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(8, 2, 8, 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: C.coral.withAlpha(24),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: hubSelected ? C.coral : C.coral.withAlpha(70), width: hubSelected ? 2 : 1),
                    ),
                    child: Row(children: [
                      const Icon(Icons.location_on, color: C.coral),
                      const SizedBox(width: 10),
                      const Expanded(child: Text(kPilotLabel, style: TextStyle(fontWeight: FontWeight.w800))),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(color: C.coral, borderRadius: BorderRadius.circular(8)),
                        child: const Text('Pilot hub', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                      ),
                    ]),
                  ),
                ),
              for (final w in list)
                ListTile(
                  dense: true,
                  title: Text(w, style: TextStyle(fontWeight: _sel == w ? FontWeight.w800 : FontWeight.w500)),
                  trailing: _sel == w ? const Icon(Icons.check_circle, color: C.coral) : null,
                  onTap: () => _choose(w),
                ),
              if (list.isEmpty && !showHub)
                const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('No wilaya found', style: TextStyle(color: C.muted)))),
            ]),
          ),
          if (widget.askCommune)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(children: [
                TextField(
                  controller: _commune,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Commune / Neighborhood (optional) e.g. Hydra, Bab Ezzouar',
                    prefixIcon: Icon(Icons.home_work_outlined, color: C.muted),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _sel == null ? null : () => Navigator.pop(context, LocationPick(_sel!, _commune.text.trim())),
                    child: const Text('Confirm location'),
                  ),
                ),
              ]),
            ),
        ]),
      ),
    );
  }
}

// ───────────────────────── Sell screen ─────────────────────────
class SellScreen extends StatefulWidget {
  const SellScreen({super.key});
  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> {
  static const _maxPhotos = 20;
  final _form = GlobalKey<FormState>();
  final _picker = ImagePicker();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _brand = TextEditingController();
  final _color = TextEditingController();
  final _price = TextEditingController();
  final List<String> _photos = [];
  String? _cat, _sub, _size, _cond, _wilaya, _error;
  String _commune = '';

  @override
  void dispose() {
    for (final c in [_title, _desc, _brand, _color, _price]) {
      c.dispose();
    }
    super.dispose();
  }

  // Resolves the user's manual pick if set, otherwise defaults to their profile location.
  LocationPick _loc(AppState s) =>
      _wilaya == null ? LocationPick.fromLabel(s.user.wilaya) : LocationPick(_wilaya!, _commune);

  // ---- photos ----
  Future<void> _choosePhotoSource() async {
    if (_photos.length >= _maxPhotos) return toast(context, 'You can add up to $_maxPhotos photos');
    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            _sourceTile(ctx, Icons.photo_library_outlined, 'Choose from Gallery', 'Pick several photos at once', ImageSource.gallery),
            const SizedBox(height: 10),
            _sourceTile(ctx, Icons.photo_camera_outlined, 'Take a Photo', 'Use your camera', ImageSource.camera),
          ]),
        ),
      ),
    );
    if (src != null) await _pick(src);
  }

  Widget _sourceTile(BuildContext ctx, IconData icon, String title, String sub, ImageSource src) => GestureDetector(
        onTap: () => Navigator.pop(ctx, src),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: C.bg, borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            CircleAvatar(backgroundColor: C.coral.withAlpha(28), child: Icon(icon, color: C.coral)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                Text(sub, style: const TextStyle(color: C.muted, fontSize: 12)),
              ]),
            ),
            const Icon(Icons.chevron_right, color: C.muted),
          ]),
        ),
      );

  Future<void> _pick(ImageSource src) async {
    try {
      List<XFile> files;
      if (src == ImageSource.camera) {
        final f = await _picker.pickImage(source: ImageSource.camera, imageQuality: 85, maxWidth: 1600);
        files = f == null ? [] : [f];
      } else {
        files = await _picker.pickMultiImage(imageQuality: 85, maxWidth: 1600);
      }
      if (!mounted || files.isEmpty) return;
      final room = _maxPhotos - _photos.length;
      final fresh = files.map((f) => f.path).where((p) => !_photos.contains(p)).take(room).toList();
      setState(() => _photos.addAll(fresh));
      if (files.length > room) toast(context, 'Only $_maxPhotos photos allowed - extra ones were skipped');
    } catch (_) {
      if (mounted) toast(context, src == ImageSource.camera ? 'Could not open the camera' : 'Could not open the gallery');
    }
  }

  // ---- location ----
  Future<void> _pickLocation() async {
    final p = await showLocationSheet(context, initial: _loc(AppScope.of(context)));
    if (p != null) {
      setState(() {
        _wilaya = p.wilaya;
        _commune = p.commune;
      });
    }
  }

  // ---- submit ----
  void _submit() {
    final s = AppScope.of(context);
    final valid = _form.currentState!.validate();
    String? err;
    if (_photos.isEmpty) {
      err = 'Add at least one photo';
    } else if (_cat == null) {
      err = 'Choose a category';
    } else if (_size == null) {
      err = 'Choose a size';
    } else if (_cond == null) {
      err = 'Choose a condition';
    }
    setState(() => _error = err);
    if (!valid || err != null) return;

    final loc = _loc(s);
    s.addItem(Item(
      id: 'u${DateTime.now().microsecondsSinceEpoch}',
      title: _title.text.trim(),
      description: _desc.text.trim(),
      category: _cat!,
      subcategory: _sub ?? MockData.subcategories[_cat!]!.first,
      brand: _brand.text.trim(),
      size: _size!,
      condition: _cond!,
      location: loc.wilaya,
      commune: loc.commune,
      color: _color.text.trim(),
      price: int.parse(_price.text.trim()),
      photos: List.of(_photos),
      seller: s.userName,
      sellerAvatar: s.user.avatarPath,
      mine: true,
    ));
    for (final c in [_title, _desc, _brand, _color, _price]) {
      c.clear();
    }
    setState(() {
      _photos.clear();
      _cat = _sub = _size = _cond = _wilaya = _error = null;
      _commune = '';
    });
    toast(context, 'Your item is live on friza!');
  }

  // ---- UI helpers ----
  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      );

  Widget _wrap(List<String> opts, String? sel, void Function(String) onPick, {bool compact = false}) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [for (final o in opts) Pill(label: o, selected: sel == o, compact: compact, onTap: () => setState(() => onPick(o)))],
      );

  Widget _photoSection() {
    if (_photos.isEmpty) {
      return GestureDetector(
        onTap: _choosePhotoSource,
        child: CustomPaint(
          painter: _DashedBorder(C.coral, 16),
          child: Container(
            height: 130,
            width: double.infinity,
            alignment: Alignment.center,
            child: const Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.add_a_photo_outlined, color: C.coral, size: 32),
              SizedBox(height: 8),
              Text('Add up to 20 photos', style: TextStyle(color: C.coral, fontWeight: FontWeight.w700)),
              SizedBox(height: 2),
              Text('Gallery or camera · first photo is the cover', style: TextStyle(color: C.muted, fontSize: 12)),
            ]),
          ),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('${_photos.length}/$_maxPhotos photos · first photo is your cover', style: const TextStyle(color: C.muted, fontSize: 12)),
      const SizedBox(height: 8),
      SizedBox(
        height: 92,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _photos.length + 1,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) {
            if (i == 0) {
              return GestureDetector(
                onTap: _choosePhotoSource,
                child: CustomPaint(
                  painter: _DashedBorder(C.coral, 14),
                  child: const SizedBox(width: 92, height: 92, child: Icon(Icons.add, color: C.coral, size: 30)),
                ),
              );
            }
            final idx = i - 1;
            return SizedBox(
              width: 92,
              height: 92,
              child: Stack(fit: StackFit.expand, children: [
                ClipRRect(borderRadius: BorderRadius.circular(14), child: ProductImageWidget(path: _photos[idx])),
                if (idx == 0)
                  Positioned(
                    left: 6,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(color: C.coral, borderRadius: BorderRadius.circular(8)),
                      child: const Text('Cover', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
                    ),
                  ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: GestureDetector(
                    onTap: () => setState(() => _photos.removeAt(idx)),
                    child: const CircleAvatar(radius: 11, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 14, color: Colors.white)),
                  ),
                ),
              ]),
            );
          },
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final locLabel = _loc(AppScope.of(context)).label;
    return SafeArea(
      child: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 28), children: [
          const Text('Sell an item', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          _photoSection(),
          _label('Title'),
          TextFormField(
            controller: _title,
            decoration: const InputDecoration(hintText: 'e.g. Linen summer dress'),
            validator: (v) => (v == null || v.trim().length < 3) ? 'Add a title' : null,
          ),
          _label('Description'),
          TextFormField(controller: _desc, maxLines: 3, decoration: const InputDecoration(hintText: 'Describe the item, fit, any flaws...')),
          _label('Category'),
          _wrap(MockData.categories, _cat, (o) {
            _cat = o;
            _sub = null;
          }),
          if (_cat != null) ...[
            const SizedBox(height: 10),
            _wrap(MockData.subcategories[_cat!]!, _sub, (o) => _sub = o, compact: true),
          ],
          _label('Brand & color'),
          Row(children: [
            Expanded(child: TextFormField(controller: _brand, decoration: const InputDecoration(hintText: 'Brand'))),
            const SizedBox(width: 10),
            Expanded(child: TextFormField(controller: _color, decoration: const InputDecoration(hintText: 'Color'))),
          ]),
          _label('Size'),
          _wrap(MockData.sizes, _size, (o) => _size = o),
          _label('Condition'),
          _wrap(MockData.conditions, _cond, (o) => _cond = o),
          _label('Location'),
          GestureDetector(
            onTap: _pickLocation,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              decoration: BoxDecoration(color: C.beige, borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                const Icon(Icons.place_outlined, color: C.coral),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(locLabel, style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                const Icon(Icons.chevron_right, color: C.muted),
              ]),
            ),
          ),
          _label('Price'),
          TextFormField(
            controller: _price,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(hintText: '0', suffixText: 'DZD'),
            validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0 ? 'Enter a price' : null,
          ),
          if (_error != null)
            Padding(padding: const EdgeInsets.only(top: 14), child: Text(_error!, style: const TextStyle(color: C.coral, fontWeight: FontWeight.w600))),
          const SizedBox(height: 20),
          FilledButton(onPressed: _submit, child: const Text('Upload item')),
        ]),
      ),
    );
  }
}

class _DashedBorder extends CustomPainter {
  final Color color;
  final double radius;
  _DashedBorder(this.color, this.radius);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (final m in path.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        canvas.drawPath(m.extractPath(d, d + 7), paint);
        d += 12;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
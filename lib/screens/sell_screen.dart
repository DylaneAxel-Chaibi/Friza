import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart'
    show FlutterMap, MapController, MapOptions, TileLayer, MarkerLayer, Marker;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import '../models/catalog.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/product_image.dart';
import '../l10n/app_l10n.dart';

// ───────────────────────── Algeria locations ─────────────────────────
const kPilotWilaya = '16 - Alger';
const kPilotCommune = 'Sidi Abdellah';
const kPilotLabel = '16 - Alger (Sidi Abdellah)';

// Approximate administrative-center coordinates, keyed by the wilaya number.
const Map<int, LatLng> kWilayaCenters = {
  1: LatLng(27.8742, -0.2939), 2: LatLng(36.1653, 1.3345), 3: LatLng(33.8000, 2.8650),
  4: LatLng(35.8754, 7.1135), 5: LatLng(35.55597, 6.17414), 6: LatLng(36.7509, 5.0567),
  7: LatLng(34.8504, 5.7281), 8: LatLng(31.6167, -2.2167), 9: LatLng(36.4700, 2.8277),
  10: LatLng(36.3749, 3.9020), 11: LatLng(22.7850, 5.5228), 12: LatLng(35.4042, 8.1242),
  13: LatLng(34.8828, -1.3167), 14: LatLng(35.3709, 1.3170), 15: LatLng(36.7118, 4.0459),
  16: LatLng(36.7538, 3.0588), 17: LatLng(34.6728, 3.2630), 18: LatLng(36.8167, 5.7667),
  19: LatLng(36.1911, 5.4137), 20: LatLng(34.8303, 0.1517), 21: LatLng(36.8791, 6.9063),
  22: LatLng(35.1899, -0.6309), 23: LatLng(36.9000, 7.7667), 24: LatLng(36.4621, 7.4261),
  25: LatLng(36.3650, 6.6147), 26: LatLng(36.2674, 2.7500), 27: LatLng(35.9311, 0.0892),
  28: LatLng(35.7058, 4.5419), 29: LatLng(35.3966, 0.1403), 30: LatLng(31.9539, 5.3333),
  31: LatLng(35.6971, -0.6308), 32: LatLng(33.6831, 1.0193), 33: LatLng(26.4833, 8.4667),
  34: LatLng(36.0732, 4.7611), 35: LatLng(36.7667, 3.4667), 36: LatLng(36.7672, 8.3138),
  37: LatLng(27.6711, -8.1474), 38: LatLng(35.6072, 1.8108), 39: LatLng(33.3561, 6.8632),
  40: LatLng(35.4269, 7.1460), 41: LatLng(36.2864, 7.9511), 42: LatLng(36.5897, 2.4475),
  43: LatLng(36.4500, 6.2667), 44: LatLng(36.2641, 1.9679), 45: LatLng(33.2667, -0.3167),
  46: LatLng(35.2975, -1.1404), 47: LatLng(32.4909, 3.6735), 48: LatLng(35.7373, 0.55599),
  49: LatLng(29.2500, 0.2333), 50: LatLng(21.3274, 0.9550), 51: LatLng(34.4333, 4.9667),
  52: LatLng(29.2560, -2.2710), 53: LatLng(27.1975, 2.4803), 54: LatLng(19.5685, 5.7721),
  55: LatLng(33.1000, 6.0667), 56: LatLng(24.5547, 9.4840), 57: LatLng(33.9500, 5.9167),
  58: LatLng(32.1667, 3.6667), 59: LatLng(34.1128, 2.1023), 60: LatLng(35.3890, 5.3658),
  61: LatLng(35.2122, 2.3186), 62: LatLng(35.4500, 3.6833), 63: LatLng(35.4514, 2.9058),
  64: LatLng(35.3328, 4.2104), 65: LatLng(32.8930, 0.5480), 66: LatLng(35.6712, 5.3716),
  67: LatLng(34.7449, 5.7462), 68: LatLng(35.8890, 2.7491), 69: LatLng(34.7820, -1.5480),
};

int _wilayaNumber(String wilaya) => int.tryParse(wilaya.split(' - ').first) ??
    (_wilayaNames.indexOf(wilaya.replaceFirst(RegExp(r'^\\d+\\s*-\\s*'), '')) + 1);

LatLng _centerForWilaya(String wilaya) => kWilayaCenters[_wilayaNumber(wilaya)] ?? const LatLng(36.7538, 3.0588);

const _wilayaNames = [
  'Adrar', 'Chlef', 'Laghouat', 'Oum El Bouaghi', 'Batna', 'Béjaïa', 'Biskra', 'Béchar', 'Blida', 'Bouira',
  'Tamanrasset', 'Tébessa', 'Tlemcen', 'Tiaret', 'Tizi Ouzou', 'Alger', 'Djelfa', 'Jijel', 'Sétif', 'Saïda',
  'Skikda', 'Sidi Bel Abbès', 'Annaba', 'Guelma', 'Constantine', 'Médéa', 'Mostaganem', "M'Sila", 'Mascara', 'Ouargla',
  'Oran', 'El Bayadh', 'Illizi', 'Bordj Bou Arréridj', 'Boumerdès', 'El Tarf', 'Tindouf', 'Tissemsilt', 'El Oued', 'Khenchela',
  'Souk Ahras', 'Tipaza', 'Mila', 'Aïn Defla', 'Naâma', 'Aïn Témouchent', 'Ghardaïa', 'Relizane', 'Timimoun', 'Bordj Badji Mokhtar',
  'Ouled Djellal', 'Béni Abbès', 'In Salah', 'In Guezzam', 'Touggourt', 'Djanet', "El M'Ghair", 'El Meniaa',
  'Aflou', 'Barika', 'Ksar Chellala', 'Messaad', 'Aïn Oussera', 'Boussaâda', 'El Abiodh Sidi Cheikh',
  'El Kantara', 'Bir El Ater', 'Ksar El Boukhari', 'El Aricha',
];

/// "01 - Adrar" … "69 - El Aricha"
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
      backgroundColor: Theme.of(context).colorScheme.surface,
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
          Container(width: 40, height: 4, decoration: BoxDecoration(color: Theme.of(context).dividerColor, borderRadius: BorderRadius.circular(2))),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 8, 6),
            child: Row(children: [
              Text(context.tr('select_location'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
              const Spacer(),
              IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: context.tr('search_wilaya'),
                prefixIcon: const Icon(Icons.search, color: C.muted),
              ),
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
                        child: Text(context.tr('pilot_hub'), style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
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
                Padding(padding: const EdgeInsets.all(32), child: Center(child: Text(context.tr('no_wilaya'), style: const TextStyle(color: C.muted)))),
            ]),
          ),
          if (widget.askCommune)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(children: [
                TextField(
                  controller: _commune,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: context.tr('commune_hint'),
                    prefixIcon: const Icon(Icons.home_work_outlined, color: C.muted),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _sel == null ? null : () => Navigator.pop(context, LocationPick(_sel!, _commune.text.trim())),
                    child: Text(context.tr('confirm_location')),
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
  final MapController _mapController = MapController();
  final _form = GlobalKey<FormState>();
  final _picker = ImagePicker();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _brand = TextEditingController();
  final _color = TextEditingController();
  final _price = TextEditingController();
  final List<String> _photos = [];
  final List<Uint8List> _photoBytes = [];
  final List<XFile> _pickedFiles = [];
  String? _cat, _sub, _size, _cond, _wilaya, _error;
  String _commune = '';
  LatLng? _selectedPosition;
  bool _hasCustomPosition = false;
  bool _locationInitialized = false;
  bool _submitting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_locationInitialized) return;
    _locationInitialized = true;
    _selectedPosition = _centerForWilaya(_loc(AppScope.of(context)).wilaya);
  }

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
    if (_photos.length >= _maxPhotos) {
      return toast(context, context.tr('err_photos_max', {'n': '$_maxPhotos'}));
    }
    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Theme.of(context).dividerColor, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            _sourceTile(ctx, Icons.photo_library_outlined, context.tr('choose_gallery'), context.tr('choose_gallery_sub'), ImageSource.gallery),
            const SizedBox(height: 10),
            _sourceTile(ctx, Icons.photo_camera_outlined, context.tr('take_photo'), context.tr('take_photo_sub'), ImageSource.camera),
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
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
          ),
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
      final paths = <String>[];
      final picked = <Uint8List>[];
      final chosen = <XFile>[];
      for (final f in files) {
        if (paths.length >= room) break;
        if (_photos.contains(f.path) || paths.contains(f.path)) continue;
        picked.add(await f.readAsBytes()); // real bytes from the picker
        paths.add(f.path); // local preview only
        chosen.add(f);
      }
      setState(() {
        _photos.addAll(paths);
        _photoBytes.addAll(picked);
        _pickedFiles.addAll(chosen);
      });
      if (files.length > room) {
        if (!mounted) return;
        toast(context, context.tr('err_photos_extra', {'n': '$_maxPhotos'}));
      }
    } catch (_) {
      if (mounted) {
        toast(context, context.tr(src == ImageSource.camera ? 'err_camera' : 'err_gallery'));
      }
    }
  }

  // ---- location ----
  Future<void> _pickLocation() async {
    final p = await showLocationSheet(context, initial: _loc(AppScope.of(context)));
    if (p != null) {
      final center = _centerForWilaya(p.wilaya);
      setState(() {
        _wilaya = p.wilaya;
        _commune = p.commune;
        if (!_hasCustomPosition) _selectedPosition = center;
      });
      if (!_hasCustomPosition) _mapController.move(center, 11);
    }
  }

  // ---- submit ----
  Future<void> _submit() async {
    if (_submitting) return;
    final s = AppScope.of(context);
    final valid = _form.currentState!.validate();
    String? err;
    if (_photos.isEmpty) {
      err = context.tr('err_photo');
    } else if (_cat == null) {
      err = context.tr('err_category');
    } else if (_size == null) {
      err = context.tr('err_size');
    } else if (_cond == null) {
      err = context.tr('err_condition');
    }
    setState(() => _error = err);
    if (!valid || err != null) return;

    setState(() => _submitting = true);
    final loc = _loc(s);
    String? publishErr;
    try {
      publishErr = await s.addItem(Item(
        id: 'u${DateTime.now().microsecondsSinceEpoch}',
        title: _title.text.trim(),
        description: _desc.text.trim(),
        category: _cat!,
        subcategory: _sub ?? Catalog.subcategories[_cat!]!.first,
        brand: _brand.text.trim(),
        size: _size!,
        condition: _cond!,
        location: loc.wilaya,
        commune: loc.commune,
        color: _color.text.trim(),
        price: int.parse(_price.text.trim()),
        photos: List.of(_photos),
        photoBytes: List.of(_photoBytes),
        photoFiles: List.of(_pickedFiles),
        seller: s.userName,
        sellerAvatar: s.user.avatarPath,
        mine: true,
        sellerPhone: s.user.phone.isEmpty ? null : s.user.phone,
        latitude: _selectedPosition?.latitude,
        longitude: _selectedPosition?.longitude,
      ));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }

    if (!mounted) return;
    if (publishErr != null) {
      setState(() => _error = publishErr);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(publishErr),
          behavior: SnackBarBehavior.floating,
          backgroundColor: C.coral,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      return;
    }

    for (final c in [_title, _desc, _brand, _color, _price]) {
      c.clear();
    }
    setState(() {
      _photos.clear();
      _photoBytes.clear();
      _pickedFiles.clear();
      _cat = _sub = _size = _cond = _wilaya = _error = null;
      _commune = '';
      _selectedPosition = _centerForWilaya(s.user.wilaya);
      _hasCustomPosition = false;
    });
    _mapController.move(_selectedPosition!, 11);
    toast(context, context.tr('item_live'));
  }

  // ---- UI helpers ----
  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      );

  Widget _wrap(
    List<String> opts,
    String? sel,
    void Function(String) onPick, {
    bool compact = false,
    String Function(String)? label,
  }) =>
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final o in opts)
            Pill(
              label: label?.call(o) ?? o,
              selected: sel == o,
              compact: compact,
              onTap: () => setState(() => onPick(o)),
            ),
        ],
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
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.add_a_photo_outlined, color: C.coral, size: 32),
              const SizedBox(height: 8),
              Text(context.tr('add_photos_title'), style: const TextStyle(color: C.coral, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(context.tr('add_photos_sub'), style: const TextStyle(color: C.muted, fontSize: 12)),
            ]),
          ),
        ),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(context.tr('photos_meta', {'n': '${_photos.length}', 'max': '$_maxPhotos'}), style: const TextStyle(color: C.muted, fontSize: 12)),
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
                      child: Text(context.tr('cover'), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
                    ),
                  ),
                Positioned(
                  top: 4,
                  right: 4,
                  child: GestureDetector(
                    onTap: () => setState(() {
                          _photos.removeAt(idx);
                          if (idx < _photoBytes.length) _photoBytes.removeAt(idx);
                          if (idx < _pickedFiles.length) _pickedFiles.removeAt(idx);
                        }),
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
          Text(context.tr('sell_title'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          _photoSection(),
          _label(context.tr('field_title')),
          TextFormField(
            controller: _title,
            decoration: InputDecoration(hintText: context.tr('hint_title')),
            validator: (v) => (v == null || v.trim().length < 3) ? context.tr('err_title') : null,
          ),
          _label(context.tr('field_description')),
          TextFormField(controller: _desc, maxLines: 3, decoration: InputDecoration(hintText: context.tr('hint_desc'))),
          _label(context.tr('field_category')),
          _wrap(Catalog.categories, _cat, (o) {
            _cat = o;
            _sub = null;
          }, label: context.trCat),
          if (_cat != null) ...[
            const SizedBox(height: 10),
            _wrap(Catalog.subcategories[_cat!]!, _sub, (o) => _sub = o, compact: true, label: context.trSub),
          ],
          _label(context.tr('field_brand_color')),
          Row(children: [
            Expanded(child: TextFormField(controller: _brand, decoration: InputDecoration(hintText: context.tr('hint_brand')))),
            const SizedBox(width: 10),
            Expanded(child: TextFormField(controller: _color, decoration: InputDecoration(hintText: context.tr('hint_color')))),
          ]),
          _label(context.tr('field_size')),
          _wrap(Catalog.sizes, _size, (o) => _size = o),
          _label(context.tr('field_condition')),
          _wrap(Catalog.conditions, _cond, (o) => _cond = o, label: context.trCond),
          _label(context.tr('field_location')),
          GestureDetector(
            onTap: _pickLocation,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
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
          const SizedBox(height: 18),
          _label('Choisir la position sur la carte (OpenStreetMap) (optionnel)'),
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Theme.of(context).dividerColor),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                height: 220,
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _selectedPosition ?? _centerForWilaya(_loc(AppScope.of(context)).wilaya),
                    initialZoom: 11,
                    onTap: (_, point) => setState(() {
                      _selectedPosition = point;
                      _hasCustomPosition = true;
                    }),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.friza',
                    ),
                    if (_selectedPosition case final position?)
                      MarkerLayer(markers: [
                        Marker(
                          point: position,
                          width: 44,
                          height: 44,
                          child: const Icon(Icons.location_pin, color: C.coral, size: 42),
                        ),
                      ]),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
                child: Row(children: [
                  Expanded(child: Text(
                    _selectedPosition == null
                        ? '© OpenStreetMap contributors'
                    : 'Pinned coordinates: ${_selectedPosition!.latitude.toStringAsFixed(5)}, ${_selectedPosition!.longitude.toStringAsFixed(5)}',
                    style: const TextStyle(color: C.muted, fontSize: 11),
                    overflow: TextOverflow.ellipsis,
                  )),
                  if (_selectedPosition != null)
                    TextButton.icon(
                      onPressed: () {
                        final center = _centerForWilaya(_loc(AppScope.of(context)).wilaya);
                        setState(() {
                          _selectedPosition = center;
                          _hasCustomPosition = false;
                        });
                        _mapController.move(center, 11);
                      },
                      icon: const Icon(Icons.close, size: 16),
                      label: const Text('Effacer'),
                    ),
                ]),
              ),
            ]),
          ),
          _label(context.tr('field_price')),
          TextFormField(
            controller: _price,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(hintText: context.tr('hint_price'), suffixText: 'DZD'),
            validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0 ? context.tr('err_price') : null,
          ),
          if (_error != null)
            Padding(padding: const EdgeInsets.only(top: 14), child: Text(_error!, style: const TextStyle(color: C.coral, fontWeight: FontWeight.w600))),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text(context.tr('upload_item')),
          ),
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
    final path = ui.Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)));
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

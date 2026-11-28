import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/mock_data.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

class SellScreen extends StatefulWidget {
  const SellScreen({super.key});
  @override
  State<SellScreen> createState() => _SellScreenState();
}

class _SellScreenState extends State<SellScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _brand = TextEditingController();
  final _color = TextEditingController();
  final _price = TextEditingController();
  final List<String> _photos = [];
  int _next = 0;
  String? _cat, _sub, _size, _cond, _loc, _error;

  @override
  void dispose() {
    for (final c in [_title, _desc, _brand, _color, _price]) {
      c.dispose();
    }
    super.dispose();
  }

  void _addPhoto() {
    if (_photos.length >= 20) return toast(context, 'You can add up to 20 photos');
    setState(() => _photos.add(MockData.samplePhotos[_next++ % MockData.samplePhotos.length]));
  }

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
    } else if (_loc == null) {
      err = 'Choose a location';
    }
    setState(() => _error = err);
    if (!valid || err != null) return;

    s.addItem(Item(
      id: 'u${DateTime.now().microsecondsSinceEpoch}',
      title: _title.text.trim(),
      description: _desc.text.trim(),
      category: _cat!,
      subcategory: _sub ?? MockData.subcategories[_cat!]!.first,
      brand: _brand.text.trim(),
      size: _size!,
      condition: _cond!,
      location: _loc!,
      color: _color.text.trim(),
      price: int.parse(_price.text.trim()),
      photos: List.of(_photos),
      seller: s.userName,
      mine: true,
    ));
    for (final c in [_title, _desc, _brand, _color, _price]) {
      c.clear();
    }
    setState(() {
      _photos.clear();
      _cat = _sub = _size = _cond = _loc = _error = null;
    });
    toast(context, 'Your item is live on friza!');
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      );

  Widget _wrap(List<String> opts, String? sel, void Function(String) onPick, {bool compact = false}) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [for (final o in opts) Pill(label: o, selected: sel == o, compact: compact, onTap: () => setState(() => onPick(o)))],
      );

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 28), children: [
          const Text('Sell an item', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: _addPhoto,
            child: CustomPaint(
              painter: _DashedBorder(C.coral, 16),
              child: Container(
                height: 130,
                width: double.infinity,
                alignment: Alignment.center,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.add_a_photo_outlined, color: C.coral, size: 32),
                  const SizedBox(height: 8),
                  const Text('Add up to 20 photos', style: TextStyle(color: C.coral, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text('${_photos.length}/20 · tap to add a sample photo', style: const TextStyle(color: C.muted, fontSize: 12)),
                ]),
              ),
            ),
          ),
          if (_photos.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: SizedBox(
                height: 84,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _photos.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => Stack(children: [
                    ClipRRect(borderRadius: BorderRadius.circular(12), child: SizedBox(width: 84, height: 84, child: NetImage(url: _photos[i]))),
                    Positioned(
                      top: 2,
                      right: 2,
                      child: GestureDetector(
                        onTap: () => setState(() => _photos.removeAt(i)),
                        child: const CircleAvatar(radius: 10, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 13, color: Colors.white)),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          _label('Title'),
          TextFormField(controller: _title, decoration: const InputDecoration(hintText: 'e.g. Linen summer dress'), validator: (v) => (v == null || v.trim().length < 3) ? 'Add a title' : null),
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
          _wrap(MockData.locations, _loc, (o) => _loc = o),
          _label('Price'),
          TextFormField(
            controller: _price,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(hintText: '0', suffixText: 'DZD'),
            validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0 ? 'Enter a price' : null,
          ),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 14), child: Text(_error!, style: const TextStyle(color: C.coral, fontWeight: FontWeight.w600))),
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

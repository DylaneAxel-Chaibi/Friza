import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../l10n/app_l10n.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'sell_screen.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  final _picker = ImagePicker();
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _bio = TextEditingController();
  final _phone = TextEditingController();
  String? _avatar;
  Uint8List? _avatarBytes;
  String _wilaya = '';
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return; // pre-fill once, never overwrite user edits
    _ready = true;
    final u = AppScope.of(context).user;
    _name.text = u.name;
    _username.text = u.username.replaceFirst('@', '');
    _bio.text = u.bio;
    _phone.text = u.phone;
    _avatar = u.avatarPath;
    _wilaya = u.wilaya;
  }

  @override
  void dispose() {
    for (final c in [_name, _username, _bio, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  // ---- photo ----
  Widget _opt(BuildContext ctx, IconData icon, String title, String value, {bool danger = false}) {
    final color = danger ? Colors.red.shade700 : C.coral;
    return ListTile(
      leading: CircleAvatar(backgroundColor: color.withAlpha(28), child: Icon(icon, color: color)),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.w700, color: danger ? color : Theme.of(ctx).colorScheme.onSurface)),
      onTap: () => Navigator.pop(ctx, value),
    );
  }

  Future<void> _photoSheet() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Theme.of(ctx).dividerColor, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 10),
            _opt(ctx, Icons.photo_library_outlined, context.tr('choose_gallery'), 'gallery'),
            _opt(ctx, Icons.photo_camera_outlined, context.tr('take_photo'), 'camera'),
            if (_avatar != null) _opt(ctx, Icons.delete_outline, context.tr('remove_photo'), 'remove', danger: true),
          ]),
        ),
      ),
    );
    if (choice == null) return;
    if (choice == 'remove') {
      setState(() {
        _avatar = null;
        _avatarBytes = null;
      });
      return;
    }
    try {
      final f = await _picker.pickImage(
        source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 800,
        imageQuality: 85,
      );
      if (f != null && mounted) {
        final bytes = await f.readAsBytes();
        setState(() {
          _avatar = f.path; // local preview only
          _avatarBytes = bytes; // uploaded, then replaced by the public URL
        });
      }
    } catch (_) {
      if (mounted) toast(context, context.tr(choice == 'camera' ? 'err_camera' : 'err_gallery'));
    }
  }

  // ---- location ----
  Future<void> _pickLocation() async {
    final p = await showLocationSheet(context, initial: LocationPick.fromLabel(_wilaya));
    if (p != null) setState(() => _wilaya = p.label);
  }

  // ---- save ----
  void _save() {
    if (!_form.currentState!.validate()) return;
    AppScope.of(context).updateProfile(
      name: _name.text.trim(),
      username: '@${_username.text.trim()}',
      bio: _bio.text.trim(),
      wilaya: _wilaya,
      phone: _phone.text.trim(),
      avatarPath: _avatar,
      avatarBytes: _avatarBytes,
      removeAvatar: _avatar == null,
    );
    toast(context, context.tr('profile_updated'));
    Navigator.pop(context);
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      );

  @override
  Widget build(BuildContext context) {
    final nameForInitial = _name.text.trim().isEmpty ? 'S' : _name.text.trim();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('edit_profile'))),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 28), children: [
            Center(
              child: GestureDetector(
                onTap: _photoSheet,
                child: Stack(clipBehavior: Clip.none, children: [
                  Avatar(name: nameForInitial, path: _avatar, radius: 52),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: C.coral, shape: BoxShape.circle, border: Border.all(color: Theme.of(context).scaffoldBackgroundColor, width: 3)),
                      child: const Icon(Icons.photo_camera, size: 18, color: Colors.white),
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 8),
            Center(child: TextButton(onPressed: _photoSheet, child: Text(context.tr('change_photo')))),
            _label(context.tr('full_name')),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(hintText: context.tr('hint_name')),
              validator: (v) => (v == null || v.trim().isEmpty) ? context.tr('err_name_required') : null,
            ),
            _label(context.tr('username')),
            TextFormField(
              controller: _username,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9._]'))],
              decoration: InputDecoration(hintText: context.tr('hint_username'), prefixText: '@'),
              validator: (v) => RegExp(r'^[A-Za-z0-9._]{3,20}$').hasMatch(v?.trim() ?? '') ? null : context.tr('err_username'),
            ),
            _label(context.tr('bio')),
            TextFormField(
              controller: _bio,
              maxLines: 3,
              maxLength: 120,
              decoration: InputDecoration(hintText: context.tr('hint_bio')),
            ),
            _label(context.tr('default_location')),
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
                  Expanded(child: Text(_wilaya, style: const TextStyle(fontWeight: FontWeight.w600))),
                  const Icon(Icons.chevron_right, color: C.muted),
                ]),
              ),
            ),
            _label(context.tr('phone_optional')),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]'))],
              decoration: InputDecoration(hintText: context.tr('hint_phone'), prefixIcon: const Icon(Icons.phone_outlined, color: C.muted)),
              validator: (v) {
                final t = (v ?? '').replaceAll(' ', '');
                if (t.isEmpty) return null;
                return RegExp(r'^\+?[0-9]{8,15}$').hasMatch(t) ? null : context.tr('err_phone');
              },
            ),
            const SizedBox(height: 28),
            FilledButton(onPressed: _save, child: Text(context.tr('save_changes'))),
          ]),
        ),
      ),
    );
  }
}

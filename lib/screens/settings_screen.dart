import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/locale_cubit.dart';
import '../cubits/theme_cubit.dart';
import '../l10n/app_l10n.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'edit_profile_screen.dart';
import 'sell_screen.dart';

Future<void> confirmLogout(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Theme.of(ctx).colorScheme.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(ctx.tr('logout_title')),
      content: Text(ctx.tr('logout_body')),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(ctx.tr('cancel'))),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.tr('log_out'))),
      ],
    ),
  );
  if (ok == true && context.mounted) AppScope.of(context).logOut();
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  String _wilaya = '';
  String? _error;
  bool? _notif;
  bool _syncing = false;
  bool _ready = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ready) return;
    _ready = true;
    final u = AppScope.of(context).user;
    _name.text = u.name;
    _phone.text = u.phone;
    _wilaya = u.wilaya;
    context.read<LocaleCubit>().notificationsOn().then((on) {
      if (mounted) setState(() => _notif = on);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _pickWilaya() async {
    final p = await showLocationSheet(
      context,
      initial: _wilaya.isEmpty ? null : LocationPick.fromLabel(_wilaya),
      askCommune: false,
    );
    if (p != null) setState(() => _wilaya = p.wilaya);
  }

  Future<void> _saveAccount() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = context.tr('err_name_required'));
      return;
    }
    final phone = _phone.text.trim();
    final digits = phone.replaceAll(' ', '');
    if (digits.isNotEmpty && !RegExp(r'^\+?[0-9]{8,15}$').hasMatch(digits)) {
      setState(() => _error = context.tr('err_phone'));
      return;
    }
    await AppScope.of(context)
        .updateProfile(name: name, phone: phone, wilaya: _wilaya);
    if (!mounted) return;
    setState(() => _error = null);
    toast(context, context.tr('account_saved'));
  }

  Future<void> _sync() async {
    setState(() => _syncing = true);
    final ok = await AppScope.of(context).syncRemote();
    if (!mounted) return;
    setState(() => _syncing = false);
    toast(context, context.tr(ok ? 'sync_ok' : 'sync_offline'));
  }

  Future<void> _clearCache() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(ctx.tr('clear_cache_title')),
        content: Text(ctx.tr('clear_cache_body')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.tr('cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ctx.tr('confirm'))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await AppScope.of(context).clearLocalCache();
    if (!mounted) return;
    toast(context, context.tr('cache_cleared'));
  }

  void _safety() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(ctx).colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(ctx.tr('safety_title')),
        content: SingleChildScrollView(
            child: Text(ctx.tr('safety_body'),
                style: const TextStyle(height: 1.4))),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ctx.tr('close'))),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final code = context.watch<LocaleCubit>().state.languageCode;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('settings_title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _section(context.tr('section_language')),
          _card(Column(
            children: [
              for (final c in LocaleCubit.supported)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  title: Text(context.tr('lang_$c'),
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  trailing: c == code
                      ? const Icon(Icons.check_circle, color: C.coral)
                      : Icon(Icons.circle_outlined, color: Theme.of(context).dividerColor),
                  onTap: () => context.read<LocaleCubit>().set(c),
                ),
            ],
          )),
          _section(context.tr('section_appearance')),
          _card(SwitchListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            secondary:
                const Icon(Icons.dark_mode_outlined, color: C.coral),
            title: Text(context.tr('dark_mode'),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(context.tr('dark_mode_sub')),
            value: context.watch<ThemeCubit>().isDark,
            activeThumbColor: C.coral,
            onChanged: (v) => context.read<ThemeCubit>().setDark(v),
          )),
          _section(context.tr('section_account')),
          _card(Column(children: [
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 14),
              leading: const Icon(Icons.person_outline, color: C.coral),
              title: Text(context.tr('edit_profile'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(context.tr('bio')),
              trailing: const Icon(Icons.chevron_right, color: C.muted),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const EditProfileScreen()),
                );
                if (!context.mounted) return;
                final u = AppScope.of(context).user;
                setState(() {
                  _name.text = u.name;
                  _phone.text = u.phone;
                  _wilaya = u.wilaya;
                });
              },
            ),
            Divider(height: 1, color: Theme.of(context).dividerColor),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('display_name'),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    TextField(
                        controller: _name,
                        textCapitalization: TextCapitalization.words,
                        decoration:
                            InputDecoration(hintText: context.tr('hint_name'))),
                    const SizedBox(height: 14),
                    Text(context.tr('phone_number'),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                          hintText: context.tr('hint_phone'),
                          prefixIcon:
                              const Icon(Icons.phone_outlined, color: C.muted)),
                    ),
                    const SizedBox(height: 14),
                    Text(context.tr('default_wilaya'),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: _pickWilaya,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 15),
                        decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(16)),
                        child: Row(children: [
                          const Icon(Icons.place_outlined, color: C.coral),
                          const SizedBox(width: 10),
                          Expanded(
                              child: Text(
                                  _wilaya.isEmpty
                                      ? context.tr('any_wilaya')
                                      : _wilaya,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600))),
                          const Icon(Icons.chevron_right, color: C.muted),
                        ]),
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 10),
                      Text(_error!,
                          style: const TextStyle(
                              color: C.coral, fontWeight: FontWeight.w600)),
                    ],
                    const SizedBox(height: 16),
                    SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                            onPressed: _saveAccount,
                            child: Text(context.tr('save_account')))),
                  ]),
            ),
          ])),
          _section(context.tr('section_notifications')),
          _card(SwitchListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            title: Text(context.tr('notif_on'),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(context.tr('notif_sub')),
            value: _notif ?? true,
            activeThumbColor: C.coral,
            onChanged: _notif == null
                ? null
                : (v) async {
                    setState(() => _notif = v);
                    await context.read<LocaleCubit>().setNotifications(v);
                  },
          )),
          _section(context.tr('section_data')),
          _card(Column(children: [
            ListTile(
              leading: const Icon(Icons.cloud_sync_outlined, color: C.coral),
              title: Text(
                  _syncing ? context.tr('syncing') : context.tr('sync_cloud'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              trailing: _syncing
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: C.coral))
                  : const Icon(Icons.chevron_right, color: C.muted),
              onTap: _syncing ? null : _sync,
            ),
            Divider(height: 1, color: Theme.of(context).dividerColor),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: C.coral),
              title: Text(context.tr('clear_cache'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              trailing: const Icon(Icons.chevron_right, color: C.muted),
              onTap: _clearCache,
            ),
          ])),
          _section(context.tr('section_about')),
          _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ListTile(
              leading: const Icon(Icons.info_outline, color: C.coral),
              title: Text(context.tr('app_version'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(context.tr('about_blurb')),
            ),
            Divider(height: 1, color: Theme.of(context).dividerColor),
            ListTile(
              leading: const Icon(Icons.shield_outlined, color: C.coral),
              title: Text(context.tr('terms'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              trailing: const Icon(Icons.chevron_right, color: C.muted),
              onTap: _safety,
            ),
            Divider(height: 1, color: Theme.of(context).dividerColor),
            ListTile(
              leading: const Icon(Icons.logout, color: C.coral),
              title: Text(context.tr('log_out'),
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              onTap: () async {
                await confirmLogout(context);
                if (!context.mounted) return;
                if (!AppScope.of(context).loggedIn) Navigator.pop(context);
              },
            ),
          ])),
        ],
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
        child: Text(title,
            style: const TextStyle(
                fontWeight: FontWeight.w800, fontSize: 13, color: C.muted)),
      );

  Widget _card(Widget child) => Container(
        decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: child,
      );
}

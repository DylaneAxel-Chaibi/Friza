import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../db/friza_db.dart';
import '../models/models.dart';
import '../services/backend_service.dart';
import '../services/fcm_service.dart';

const _keepEmail = Object();

class AuthState {
  final bool loggedIn;
  final bool guest;
  final UserProfile user;
  final bool online; // true = signed in against Supabase
  final String? email;

  const AuthState({
    required this.loggedIn,
    required this.guest,
    required this.user,
    this.online = false,
    this.email,
  });

  AuthState copyWith({
    bool? loggedIn,
    bool? guest,
    UserProfile? user,
    bool? online,
    Object? email = _keepEmail,
  }) =>
      AuthState(
        loggedIn: loggedIn ?? this.loggedIn,
        guest: guest ?? this.guest,
        user: user ?? this.user,
        online: online ?? this.online,
        email: email == _keepEmail ? this.email : email as String?,
      );
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._db, UserProfile initial)
      : super(AuthState(loggedIn: false, guest: false, user: initial));

  final FrizaDb _db;
  final _be = BackendService.instance;

  static const defaultUser = UserProfile(
    id: 'me',
    name: '',
    username: '',
    bio: '',
    wilaya: '16 - Alger',
  );

  /// The id used on published listings. Falls back to the local profile id when
  /// Supabase is unavailable, so offline listings still belong to "me".
  String get sellerId => _be.user?.id ?? state.user.id;

  /// Supabase persists its session across restarts. Adopt the cloud identity
  /// and metadata directly so a stale SQLite profile can never win.
  void restoreSession() {
    final cloudUser = _be.user;
    if (cloudUser == null) return;
    final next = _profileFrom(cloudUser, fallback: state.user);
    emit(state.copyWith(
      loggedIn: true,
      guest: false,
      online: true,
      email: cloudUser.email,
      user: next,
    ));
    unawaited(_db.saveProfile(next));
    unawaited(_be.upsertProfile(next, createdAt: cloudUser.createdAt));
    unawaited(FcmService.instance.syncToken());
  }

  /// Builds the local profile from the Supabase user returned by sign-in /
  /// sign-up. Metadata is authoritative; [fallback] only fills fields that the
  /// cloud has not set yet (for example an offline avatar path).
  UserProfile _profileFrom(
    User cloud, {
    UserProfile? fallback,
    String displayName = '',
  }) {
    final meta = cloud.userMetadata ?? const <String, dynamic>{};
    final metaName = (meta['name'] as String?)?.trim() ?? '';
    final metaUsername = (meta['username'] as String?)?.trim() ?? '';
    final metaBio = (meta['bio'] as String?)?.trim() ?? '';
    final metaPhone = (meta['phone'] as String?)?.trim() ?? '';
    final metaWilaya = (meta['wilaya'] as String?)?.trim() ?? '';
    final metaAvatar = (meta['avatar'] as String?)?.trim() ?? '';
    final email = cloud.email ?? '';

    final handle = metaUsername.isNotEmpty
        ? (metaUsername.startsWith('@') ? metaUsername : '@$metaUsername')
        : '@${_handleFromEmail(email)}';

    return UserProfile(
      id: cloud.id,
      name: metaName.isNotEmpty
          ? metaName
          : (displayName.isNotEmpty
              ? displayName
              : (fallback?.name ?? '')),
      username: handle,
      bio: metaBio.isNotEmpty ? metaBio : (fallback?.bio ?? ''),
      wilaya: metaWilaya.isNotEmpty
          ? metaWilaya
          : (fallback?.wilaya ?? defaultUser.wilaya),
      phone: metaPhone.isNotEmpty
          ? metaPhone
          : (fallback?.phone ?? ''),
      avatarPath:
          metaAvatar.isNotEmpty ? metaAvatar : fallback?.avatarPath,
    );
  }

  /// Returns an error message, or null on success.
  Future<String?> authenticate({
    required String email,
    required String password,
    String name = '',
    bool signUp = false,
  }) async {
    var online = false;
    User? cloud;
    if (_be.ready) {
      final r = signUp
          ? await _be.signUp(email, password, name)
          : await _be.signIn(email, password);
      if (r.error != null) return r.error; // genuine failure, never bypassed
      online = !r.offline; // unreachable server -> continue in local mode
      cloud = r.user ?? _be.user;
    }

    // Always derive the profile from the newly returned Supabase user. Never
    // reuse the previous SQLite profile, otherwise switching accounts silently
    // restores the first account's name / avatar / wilaya.
    final next = cloud == null
        ? state.user.copyWith(name: name.isEmpty ? null : name)
        : _profileFrom(cloud, fallback: state.user, displayName: name);

    emit(state.copyWith(
      loggedIn: true,
      guest: false,
      online: online,
      email: cloud?.email ?? email,
      user: next,
    ));
    await _db.saveProfile(next);

    if (cloud != null && !isClosed) {
      unawaited(FcmService.instance.syncToken());
      // Cloud metadata may lag behind the signup form; mirror the chosen name
      // once so every device shows it.
      final metaName =
          (cloud.userMetadata?['name'] as String?)?.trim() ?? '';
      if (signUp && name.isNotEmpty && metaName.isEmpty) {
        await updateProfile(name: name);
      } else {
        unawaited(_be.upsertProfile(next, createdAt: cloud.createdAt));
      }
    }
    return null;
  }

  void logIn() {
    final cloud = _be.user;
    if (cloud == null) {
      emit(state.copyWith(loggedIn: true, guest: false));
      return;
    }
    final next = _profileFrom(cloud, fallback: state.user);
    emit(state.copyWith(
      loggedIn: true,
      guest: false,
      online: true,
      email: cloud.email,
      user: next,
    ));
    unawaited(_db.saveProfile(next));
    unawaited(_be.upsertProfile(next, createdAt: cloud.createdAt));
    unawaited(FcmService.instance.syncToken());
  }

  void continueAsGuest() => emit(state.copyWith(guest: true));

  /// Signs out of Supabase, then wipes every local row tied to the account.
  /// The logged-out state is emitted immediately so the UI can leave the
  /// profile/settings screens while the network call finishes.
  Future<void> logOut() async {
    if (!isClosed) {
      emit(AuthState(
        loggedIn: false,
        guest: false,
        user: defaultUser,
        online: false,
        email: null,
      ));
    }
    await _be.signOut();
    await _db.clearSession();
  }

  Future<void> updateProfile({
    String? name,
    String? username,
    String? bio,
    String? wilaya,
    String? phone,
    String? avatarPath,
    Uint8List? avatarBytes,
    bool removeAvatar = false,
  }) async {
    var u = state.user.copyWith(
      name: name,
      username: username,
      bio: bio,
      wilaya: wilaya,
      phone: phone,
      avatarPath: avatarPath,
      removeAvatar: removeAvatar,
    );
    emit(state.copyWith(user: u)); // ListingsCubit syncs seller fields
    await _db.saveProfile(u); // local preview; replaced by the public URL below

    final path = u.avatarPath;
    final needsUpload = !removeAvatar &&
        path != null &&
        path.isNotEmpty &&
        !path.startsWith('http') &&
        _be.isReady;

    if (needsUpload) {
      Uint8List? data = avatarBytes;
      var ext = '.jpg';
      if (path.contains('.')) ext = '.${path.split('.').last}';

      // Fallback for callers that still hand us a file path rather than bytes.
      if (data == null) {
        final saved = await persistImage(path);
        if (saved != path && !isClosed) {
          u = state.user.copyWith(avatarPath: saved);
          emit(state.copyWith(user: u));
          await _db.saveProfile(u);
        }
        final file = File(saved);
        if (await file.exists()) data = await file.readAsBytes();
      }

      if (data != null) {
        final uploaded =
            await _be.uploadAvatarBytes(sellerId, data, ext: ext);
        if (uploaded != null && !isClosed) {
          u = state.user.copyWith(avatarPath: uploaded);
          emit(state.copyWith(user: u));
          await _db.saveProfile(u);
        }
      }
    }

    // Never write a /data/user/... cache path into Supabase metadata. If the
    // upload failed, clear the cloud avatar instead.
    final publicAvatar =
        u.avatarPath != null && u.avatarPath!.startsWith('http')
            ? u.avatarPath
            : '';
    await _be.updateUserMetadata(
      name: u.name,
      phone: u.phone,
      wilaya: u.wilaya,
      avatar: publicAvatar,
    );
    await _be.upsertProfile(u, createdAt: _be.user?.createdAt);
  }

  static String _handleFromEmail(String email) {
    final raw = email.split('@').first.replaceAll(RegExp(r'[^A-Za-z0-9._]'), '');
    return raw.length < 3 ? '${raw}user' : raw;
  }
}

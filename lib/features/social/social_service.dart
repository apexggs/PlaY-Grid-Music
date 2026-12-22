import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/env_config.dart';
import '../../core/storage/prefs.dart';

class SocialUser {
  final String username;
  final String avatar;
  final int followers;
  final int following;
  const SocialUser(this.username, this.avatar, this.followers, this.following);

  factory SocialUser.fromJson(Map j) => SocialUser(
        '${j['username'] ?? ''}',
        '${j['avatar'] ?? ''}',
        (j['followers'] as num?)?.toInt() ?? 0,
        (j['following'] as num?)?.toInt() ?? 0,
      );
}

class SocialState {
  final List<SocialUser> friends;
  final List<SocialUser> incoming;
  final List<SocialUser> outgoing;
  final int followers;
  final int following;
  final String avatar;
  final bool online;
  const SocialState({
    this.friends = const [],
    this.incoming = const [],
    this.outgoing = const [],
    this.followers = 0,
    this.following = 0,
    this.avatar = '',
    this.online = false,
  });
}

class RoomInvite {
  final String from;
  final String code;
  const RoomInvite(this.from, this.code);
}

/// Talks to server/username_server.js (USERNAME_SERVER_URL in .env.example).
class SocialService {
  final Prefs prefs;
  SocialService(this.prefs);

  String get _base => EnvConfig.get('USERNAME_SERVER_URL');
  bool get configured => _base.isNotEmpty && prefs.appUsername.isNotEmpty;

  final _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 8),
    receiveTimeout: const Duration(seconds: 8),
    validateStatus: (_) => true,
  ));

  Future<SocialState> load() async {
    if (!configured) return const SocialState();
    try {
      final r = await _dio.get('$_base/friends/${prefs.appUsername}');
      if (r.statusCode != 200) return const SocialState();
      final j = r.data as Map;
      List<SocialUser> l(String k) => [
            for (final e in (j[k] as List? ?? const []))
              SocialUser.fromJson(e as Map)
          ];
      return SocialState(
        friends: l('friends'),
        incoming: l('incoming'),
        outgoing: l('outgoing'),
        followers: (j['followers'] as num?)?.toInt() ?? 0,
        following: (j['following'] as num?)?.toInt() ?? 0,
        avatar: '${j['avatar'] ?? ''}',
        online: true,
      );
    } catch (_) {
      return const SocialState();
    }
  }

  Future<bool> _post(String path, Map<String, Object?> body) async {
    if (!configured) return false;
    try {
      final r = await _dio.post('$_base$path', data: body);
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Map<String, Object?> get _me =>
      {'deviceId': prefs.deviceId};

  /// Sends a friend request. Null = ok, otherwise an error message.
  Future<String?> request(String to) async {
    if (!configured) return 'Social server is not set up (USERNAME_SERVER_URL).';
    try {
      final r = await _dio.post('$_base/friends/request',
          data: {'from': prefs.appUsername, 'to': to, ..._me});
      if (r.statusCode == 200) return null;
      if (r.statusCode == 404) return 'No user called "$to".';
      return 'Could not send the request.';
    } catch (_) {
      return 'No connection.';
    }
  }

  Future<bool> respond(String from, {required bool accept}) =>
      _post('/friends/accept', {
        'me': prefs.appUsername,
        'from': from,
        'decline': !accept,
        ..._me,
      });

  Future<bool> follow(String to, {bool unfollow = false}) => _post('/follow', {
        'from': prefs.appUsername,
        'to': to,
        'unfollow': unfollow,
        ..._me,
      });

  Future<bool> setAvatar(String dataUrl) => _post('/profile/avatar', {
        'username': prefs.appUsername,
        'avatar': dataUrl,
        ..._me,
      });

  Future<bool> invite(String to, String roomCode) => _post('/invite', {
        'from': prefs.appUsername,
        'to': to,
        'code': roomCode,
        ..._me,
      });

  Future<List<RoomInvite>> takeInvites() async {
    if (!configured) return const [];
    try {
      final r = await _dio.post('$_base/invites/take',
          data: {'me': prefs.appUsername, ..._me});
      if (r.statusCode != 200) return const [];
      return [
        for (final i in (r.data['invites'] as List? ?? const []))
          RoomInvite('${i['from']}', '${i['code']}')
      ];
    } catch (_) {
      return const [];
    }
  }
}

final socialServiceProvider =
    Provider<SocialService>((ref) => SocialService(ref.watch(prefsProvider)));

final socialStateProvider = FutureProvider.autoDispose<SocialState>(
    (ref) => ref.watch(socialServiceProvider).load());

import 'package:dio/dio.dart';

import '../../core/env_config.dart';

/// Unique-username claim for PlaYGrid Music.
///
/// Uniqueness needs a shared server. Deploy `server/username_server.js`
/// (Render / Vercel / any Node host) and paste its URL here, e.g.
/// `https://playgrid-users.onrender.com`. While this is empty the name is
/// only validated locally (format) and cannot be checked against others.
String get usernameServerUrl => EnvConfig.get('USERNAME_SERVER_URL');

enum UsernameResult { ok, taken, invalid, offline }

class UsernameService {
  UsernameService._();
  static final instance = UsernameService._();

  static final _valid = RegExp(r'^[A-Za-z0-9_.]{3,20}$');

  static bool isValidFormat(String name) => _valid.hasMatch(name);

  /// Reserves [name] for this install ([deviceId] lets the same device
  /// re-claim its own name after a reinstall of settings).
  Future<UsernameResult> claim(String name, String deviceId) async {
    if (!isValidFormat(name)) return UsernameResult.invalid;
    if (usernameServerUrl.isEmpty) return UsernameResult.ok;
    try {
      final res = await Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
        validateStatus: (_) => true,
      )).post(
        '$usernameServerUrl/claim',
        data: {'username': name, 'deviceId': deviceId},
      );
      if (res.statusCode == 200) return UsernameResult.ok;
      if (res.statusCode == 409) return UsernameResult.taken;
      if (res.statusCode == 400) return UsernameResult.invalid;
      return UsernameResult.offline;
    } catch (_) {
      return UsernameResult.offline;
    }
  }
}

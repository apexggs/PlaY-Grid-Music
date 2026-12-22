import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/network/dio_factory.dart';
import '../innertube/innertube_api.dart';
import 'playlist_import.dart';
import 'playlists.dart';

const _key = 'pg.playlistLinks';

Map<String, String> _read(SharedPreferences prefs) =>
    Map<String, String>.from(jsonDecode(prefs.getString(_key) ?? '{}') as Map);

/// Remembers which link a playlist was imported from.
Future<void> rememberPlaylistLink(int id, String link) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_key, jsonEncode(_read(prefs)..['$id'] = link));
}

/// Adds songs that appeared at the source since the last check.
Future<void> syncImportedPlaylists(
    PlaylistRepository repo, InnerTubeMusicApi api) async {
  final links = _read(await SharedPreferences.getInstance());
  for (final entry in links.entries) {
    try {
      final latest = await previewPlaylistLink(
          api: api, dio: DioFactory.create(), rawLink: entry.value);
      for (final track in latest.matchedTracks) {
        await repo.addTrack(int.parse(entry.key), track);
      }
    } catch (_) {
      // Deleted or unreachable playlists are skipped until next time.
    }
  }
}

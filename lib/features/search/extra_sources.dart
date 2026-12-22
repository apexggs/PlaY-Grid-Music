import 'dart:convert';

import '../../core/network/dio_factory.dart';
import '../innertube/innertube_api.dart';

/// Songs from more places, without any login. Apple Music (iTunes search)
/// and Deezer only supply names, which are then matched on YouTube Music.
Future<List<YouTubeMusicTrack>> searchExtraSources(
    InnerTubeMusicApi tube, String query) async {
  final dio = DioFactory.create();
  final q = Uri.encodeQueryComponent(query);

  Future<List<String>> names(
      String url, String list, String Function(Map) name) async {
    try {
      final data = (await dio.get(url)).data;
      final body = (data is String ? jsonDecode(data) : data) as Map;
      return [for (final item in body[list] as List) name(item as Map)];
    } catch (_) {
      return const [];
    }
  }

  Future<List<YouTubeMusicTrack>> safe(
      Future<List<YouTubeMusicTrack>> search) async {
    try {
      return await search;
    } catch (_) {
      return const [];
    }
  }

  final videos = safe(tube.searchMixed(query, limit: 40));
  final found = await Future.wait([
    names('https://itunes.apple.com/search?term=$q&entity=song&limit=15',
        'results', (m) => '${m['trackName']} ${m['artistName']}'),
    names('https://api.deezer.com/search?q=$q&limit=15', 'data',
        (m) => '${m['title']} ${m['artist']?['name'] ?? ''}'),
  ]);
  final wanted = {for (final list in found) ...list}.toList();
  final matched = await Future.wait(
      wanted.map((n) => safe(tube.searchSongs(n, limit: 1))));
  return [...await videos, for (final m in matched) ...m];
}

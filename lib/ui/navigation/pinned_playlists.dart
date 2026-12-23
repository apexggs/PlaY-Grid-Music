import '../../app/track_actions.dart';
import '../../features/feed/feed_repository.dart';
import 'dart:io';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/library/playlists.dart';

/// Pinned playlists under Downloads in the sidebar.
class PinnedPlaylists extends ConsumerWidget {
  final bool expanded;
  final void Function(String) onGo;

  const PinnedPlaylists(
      {super.key, required this.expanded, required this.onGo});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pinned = ref
        .watch(playlistRepositoryProvider)
        .where((p) => p.isPinned)
        .toList();
    if (pinned.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Divider(),
        ),
        for (final p in pinned)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            child: Tooltip(
              message: p.title,
              child: HoverButton(
                onPressed: () {
                  onGo('/playlists/${p.id}');
                  final songs = [
                    for (final t in p.tracks)
                      GeneratedTrack(
                          name: t.name,
                          artist: t.artist,
                          artworkUrl: _coverOf(t),
                          videoId: t.videoId,
                          durationSeconds: t.durationSeconds),
                  ];
                  if (songs.isNotEmpty) {
                    playGenerated(ref, context, songs.first,
                        sourceLabel: p.title, queueAll: songs);
                  }
                },
                builder: (context, states) => Row(children: [
                  _cover(p),
                  if (expanded) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(p.title,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ],
                ]),
              ),
            ),
          ),
      ],
    );
  }

  Widget _cover(SavedPlaylist p) {
    var art = p.customCoverUri;
    for (final t in p.tracks) {
      if (art.isNotEmpty) break;
      art = _coverOf(t);
    }
    const blank = SizedBox(
        width: 36, height: 36, child: Icon(FluentIcons.music_note));
    if (art.isEmpty) return blank;
    Widget fail(BuildContext c, Object e, StackTrace? s) => blank;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: art.startsWith('http')
          ? Image.network(art,
              width: 36, height: 36, fit: BoxFit.cover, errorBuilder: fail)
          : Image.file(
              File(art.startsWith('file:')
                  ? Uri.parse(art).toFilePath()
                  : art),
              width: 36, height: 36, fit: BoxFit.cover, errorBuilder: fail),
    );
  }
}

/// Saved songs often have no picture link; YouTube has one for every id.
String _coverOf(StoredTrack t) => t.artworkUrl.isNotEmpty || t.videoId.isEmpty
    ? t.artworkUrl
    : 'https://i.ytimg.com/vi/${t.videoId}/mqdefault.jpg';

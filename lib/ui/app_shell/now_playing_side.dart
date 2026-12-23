import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/storage/prefs.dart';
import '../../features/library/playlists.dart';
import '../../features/player/playback_service.dart';
import '../components/artwork.dart';
import '../theme/tokens.dart';
import '../theme/wave_icons.dart';

/// Right-hand "Now Playing" bar: cover, like, progress and the queue.
class NowPlayingSide extends ConsumerWidget {
  const NowPlayingSide({super.key});

  static String _time(int s) =>
      '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Position changes only rebuild the progress bar below.
    ref.watch(playbackServiceProvider
        .select((s) => (s.current?.queueKey, s.currentIndex, s.queue)));
    final snap = ref.read(playbackServiceProvider);
    final track = snap.current;
    if (track == null) return const SizedBox.shrink();
    final player = ref.read(playbackServiceProvider.notifier);
    final dim = WaveType.label.copyWith(color: waveTextSecondary(context));
    final first = snap.currentIndex + 1;
    final liked = ref.watch(playlistRepositoryProvider).any((p) =>
        p.isLikedSongs && p.tracks.any((t) => t.videoId == track.videoId));
    final slowed = track.title.toLowerCase().contains('slowed');

    return Container(
      decoration: BoxDecoration(
        color: waveSurface(context),
        border: Border(left: BorderSide(color: waveDivider(context))),
      ),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Now playing', style: WaveType.sectionTitle),
          const SizedBox(height: 12),
          Stack(children: [
            Center(
              child: WaveArtwork(
                url: track.artworkUrl,
                size: 268,
                title: track.title,
                artist: track.artist,
              ),
            ),
            if (slowed)
              Positioned(
                left: 10,
                top: 10,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: waveSurface(context),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('SLOWED', style: dim),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(track.title,
                      style: WaveType.sectionTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  Text(track.artist,
                      style: dim,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            IconButton(
              icon: Icon(liked ? WaveIcons.likedFill : WaveIcons.liked,
                  size: 18),
              onPressed: () => ref
                  .read(playlistRepositoryProvider.notifier)
                  .toggleLiked(StoredTrack(
                    name: track.title,
                    artist: track.artist,
                    artworkUrl: track.artworkUrl,
                    videoId: track.videoId,
                    album: track.album,
                    durationSeconds: track.duration.inSeconds,
                  )),
            ),
          ]),
          Consumer(builder: (context, ref, _) {
            final at = ref.watch(playbackServiceProvider
                .select((s) => s.position.inSeconds));
            // The length is often unknown until the player has opened the
            // song, so take it from the player.
            final live = ref.watch(playbackServiceProvider
                .select((s) => s.duration.inSeconds));
            final total = live > 0 ? live : track.duration.inSeconds;
            return Column(children: [
              SizedBox(
                width: double.infinity,
                child: Slider(
                  max: total > 0 ? total.toDouble() : 1,
                  value: at.clamp(0, total > 0 ? total : 1).toDouble(),
                  label: _time(at),
                  onChanged: (v) => player.seek(Duration(seconds: v.round())),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(_time(at), style: dim),
                  Text(_time(total), style: dim),
                ],
              ),
            ]);
          }),
          const SizedBox(height: 16),
          Row(children: [
            const Expanded(
                child: Text('Next up', style: WaveType.sectionTitle)),
            StatefulBuilder(builder: (context, setState) {
              final prefs = ref.read(prefsProvider);
              return Checkbox(
                content: const Text('Autoplay'),
                checked: prefs.autoplaySimilar,
                onChanged: (v) async {
                  await prefs.setAutoplaySimilar(v ?? true);
                  setState(() {});
                },
              );
            }),
          ]),
          const SizedBox(height: 8),
          // Drag the handle onto another row to reorder.
          for (var i = first; i < snap.queue.length && i < first + 12; i++)
            DragTarget<int>(
              onAcceptWithDetails: (d) => player.moveInQueue(d.data, i),
              builder: (context, over, _) => HoverButton(
                onPressed: () => player.playQueue(snap.queue, i,
                    sourceLabel: snap.sourceLabel),
                builder: (context, states) => Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: states.isEmpty && over.isEmpty
                        ? null
                        : waveSurfaceRaised(context),
                  ),
                  child: Row(children: [
                    SizedBox(
                        width: 24,
                        child: Text('${i - first + 1}'.padLeft(2, '0'),
                            style: dim)),
                    WaveArtwork(url: snap.queue[i].artworkUrl, size: 36),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(snap.queue[i].title,
                          style: dim,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                    ),
                    Draggable<int>(
                      data: i,
                      feedback: const Icon(FluentIcons.music_note, size: 22),
                      child: const Padding(
                        padding: EdgeInsets.only(left: 8),
                        child: Icon(FluentIcons.gripper_bar_horizontal,
                            size: 12),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

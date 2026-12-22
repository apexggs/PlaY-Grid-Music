import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/player/playback_service.dart';
import '../components/artwork.dart';
import '../theme/tokens.dart';

/// Right-hand "Now Playing" bar: artwork, track details and what is next.
class NowPlayingSide extends ConsumerWidget {
  const NowPlayingSide({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Rebuild on track/queue changes only, not on every position tick.
    ref.watch(playbackServiceProvider
        .select((s) => (s.current?.queueKey, s.currentIndex, s.queue)));
    final snap = ref.read(playbackServiceProvider);
    final track = snap.current;
    if (track == null) return const SizedBox.shrink();
    final dim =
        WaveType.label.copyWith(color: waveTextSecondary(context));
    final first = snap.currentIndex + 1;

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
          Center(
            child: WaveArtwork(
              url: track.artworkUrl,
              size: 268,
              title: track.title,
              artist: track.artist,
            ),
          ),
          const SizedBox(height: 12),
          Text(track.title,
              style: WaveType.sectionTitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis),
          Text(track.artist,
              style: dim, maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 20),
          if (first < snap.queue.length) ...[
            const Text('Next up', style: WaveType.sectionTitle),
            const SizedBox(height: 8),
          ],
          for (var i = first; i < snap.queue.length && i < first + 8; i++)
            HoverButton(
              onPressed: () => ref
                  .read(playbackServiceProvider.notifier)
                  .playQueue(snap.queue, i, sourceLabel: snap.sourceLabel),
              builder: (context, states) => Container(
                padding: const EdgeInsets.all(6),
                color: states.isEmpty ? null : waveSurfaceRaised(context),
                child: Row(
                  children: [
                    WaveArtwork(url: snap.queue[i].artworkUrl, size: 36),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${snap.queue[i].title}\n${snap.queue[i].artist}',
                        style: dim,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

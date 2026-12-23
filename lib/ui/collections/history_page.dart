import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/track_actions.dart';
import '../../features/feed/feed_repository.dart';
import '../../features/search/shared_providers.dart';
import '../../features/innertube/innertube_api.dart';
import '../../features/player/playback_service.dart';
import '../components/buttons.dart';
import '../components/desktop_table.dart';
import '../components/hero.dart';
import '../components/states.dart';
import '../theme/tokens.dart';
import '../theme/wave_icons.dart';

/// Cover and length, looked up once: the play log only stores names.
final _songInfo = FutureProvider.family<YouTubeMusicTrack?,
    ({String title, String artist})>((ref, song) async {
  try {
    final found = await ref
        .read(innerTubeProvider)
        .searchSongs('${song.title} ${song.artist}', limit: 1);
    return found.isEmpty ? null : found.first;
  } catch (_) {
    return null;
  }
});

/// History: the same banner and table as Liked Songs.
class WaveHistoryPage extends ConsumerWidget {
  const WaveHistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Reload whenever another song starts.
    final playingKey = ref.watch(
        playbackServiceProvider.select((s) => s.current?.queueKey));
    final seen = <String>{};
    final tracks = [
      for (final p in ref.watch(databaseProvider).loadRecentPlays(limit: 100))
        if (seen.add('${p.title}|${p.artist}'))
          () {
            final info = ref
                .watch(_songInfo((title: p.title, artist: p.artist)))
                .value;
            return GeneratedTrack(
              name: p.title,
              artist: p.artist,
              artworkUrl: info?.artworkUrl ?? '',
              durationSeconds: info?.durationSeconds ?? 0,
            );
          }(),
    ];
    void play(int i, [List<GeneratedTrack>? list]) {
      final queue = list ?? tracks;
      playGenerated(ref, context, queue[i],
          sourceLabel: 'History', queueAll: queue, startIndex: i);
    }

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
          sliver: SliverToBoxAdapter(
            child: WaveCollectionHero(
              overline: 'Playlist',
              title: 'History',
              meta: '${tracks.length} tracks',
              artworkUrl: tracks.isEmpty ? '' : tracks.first.artworkUrl,
              fallbackIcon: WaveIcons.history,
              primaryActions: [
                if (tracks.isNotEmpty)
                  WavePrimaryButton(
                    label: 'Play all',
                    icon: FluentIcons.play,
                    onPressed: () => play(0),
                  ),
                WaveGhostButton(
                  label: 'Shuffle',
                  icon: WaveIcons.shuffle,
                  onPressed: tracks.isEmpty
                      ? null
                      : () => play(0, [...tracks]..shuffle()),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: waveDockPadding(
              context, const EdgeInsets.symmetric(horizontal: 16)),
          sliver: WaveDesktopTable<GeneratedTrack>(
            items: tracks,
            keyOf: (t) => t.key,
            titleOf: (t) => t.name,
            subtitleOf: (t) => t.artist,
            albumOf: (_) => '',
            artworkOf: (t) => t.artworkUrl,
            playableOf: playableFromGenerated,
            durationOf: (t) => t.durationSeconds > 0
                ? formatDuration(Duration(seconds: t.durationSeconds))
                : '',
            durationSortOf: (t) => t.durationSeconds,
            titleSortOf: (t) => t.name.toLowerCase(),
            artistSortOf: (t) => t.artist.toLowerCase(),
            isCurrent: (t) => playingKey == t.key,
            isPlaying: (t) =>
                playingKey == t.key &&
                ref.read(playbackServiceProvider).isPlaying,
            showArtistColumn: true,
            sliver: true,
            selectable: true,
            onPlay: play,
          ),
        ),
      ],
    );
  }
}

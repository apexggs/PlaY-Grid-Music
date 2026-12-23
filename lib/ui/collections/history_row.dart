import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/innertube/innertube_api.dart';

/// Cover and length for a played song. The play log only stores names,
/// so they are looked up once and kept while the app is open.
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

class HistoryRow extends ConsumerWidget {
  final String title;
  final String artist;

  const HistoryRow({super.key, required this.title, required this.artist});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(_songInfo((title: title, artist: artist))).value;
    final seconds = info?.durationSeconds ?? 0;
    const blank = SizedBox(
        width: 40, height: 40, child: Icon(FluentIcons.music_note));
    return Row(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: info == null || info.artworkUrl.isEmpty
            ? blank
            : Image.network(info.artworkUrl,
                width: 40,
                height: 40,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => blank),
      ),
      const SizedBox(width: 12),
      Expanded(
          flex: 3,
          child:
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis)),
      Expanded(
          flex: 2,
          child:
              Text(artist, maxLines: 1, overflow: TextOverflow.ellipsis)),
      Text(seconds > 0
          ? '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}'
          : '--:--'),
    ]);
  }
}

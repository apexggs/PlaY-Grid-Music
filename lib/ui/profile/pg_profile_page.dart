import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/storage/prefs.dart';
import '../../features/library/playlists.dart';
import '../../features/social/social_service.dart';
import '../components/artwork.dart';
import '../theme/tokens.dart';

/// PlaYGrid profile: banner header, avatar upload, followers / following,
/// friend requests and friends, public playlists.
class PgProfilePage extends ConsumerStatefulWidget {
  const PgProfilePage({super.key});

  @override
  ConsumerState<PgProfilePage> createState() => _PgProfilePageState();
}

class _PgProfilePageState extends ConsumerState<PgProfilePage> {
  final _friend = TextEditingController();
  String? _msg;
  bool _busy = false;

  @override
  void dispose() {
    _friend.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty) return;
    final path = files.first.path;
    if (path == null) return;
    final prefs = ref.read(prefsProvider);
    await prefs.setProfileAvatarPath(path);
    // Share a small copy with friends (server keeps it under ~250 KB).
    try {
      final bytes = await File(path).readAsBytes();
      if (bytes.length < 180000) {
        final ext = path.toLowerCase().endsWith('.png') ? 'png' : 'jpeg';
        await ref
            .read(socialServiceProvider)
            .setAvatar('data:image/$ext;base64,${base64Encode(bytes)}');
      }
    } catch (_) {}
    if (mounted) setState(() {});
  }

  Future<void> _sendRequest() async {
    final name = _friend.text.trim();
    if (name.isEmpty) return;
    setState(() {
      _busy = true;
      _msg = null;
    });
    final err = await ref.read(socialServiceProvider).request(name);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _msg = err ?? 'Friend request sent to $name.';
      if (err == null) _friend.clear();
    });
    ref.invalidate(socialStateProvider);
  }

  Widget _avatar(double size, String path, String name, String remote) {
    ImageProvider? img;
    if (path.isNotEmpty && File(path).existsSync()) {
      img = FileImage(File(path));
    } else if (remote.startsWith('data:image')) {
      try {
        img = MemoryImage(base64Decode(remote.split(',').last));
      } catch (_) {}
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.12),
        image: img == null ? null : DecorationImage(image: img, fit: BoxFit.cover),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: 30,
              offset: const Offset(0, 10)),
        ],
      ),
      alignment: Alignment.center,
      child: img == null
          ? Text(name.isEmpty ? '?' : name[0].toUpperCase(),
              style: TextStyle(fontSize: size * 0.4, fontWeight: FontWeight.w800))
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(prefsProvider);
    final name = prefs.appUsername;
    final social = ref.watch(socialStateProvider).valueOrNull ??
        const SocialState();
    final playlists = ref
        .watch(playlistRepositoryProvider)
        .where((p) => !p.isLikedSongs && !p.isLocal)
        .toList();
    final dark = waveIsDark(context);
    final accent = waveAccent(context);

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        // ── Banner ─────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.fromLTRB(32, 40, 32, 28),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                accent.withValues(alpha: dark ? 0.55 : 0.35),
                Colors.transparent,
              ],
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              GestureDetector(
                onTap: _pickAvatar,
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Stack(
                    children: [
                      _avatar(160, prefs.profileAvatarPath, name, social.avatar),
                      Positioned(
                        right: 4,
                        bottom: 4,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                              shape: BoxShape.circle, color: Colors.black),
                          child: const Icon(FluentIcons.camera,
                              size: 14, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Profile',
                        style: WaveType.label.copyWith(fontSize: 12)),
                    const SizedBox(height: 4),
                    Text(
                      name.isEmpty ? 'No username' : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WaveType.pageTitle.copyWith(
                          fontSize: 60, fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${playlists.length} Playlists · '
                      '${social.followers} Followers · '
                      '${social.following} Following · '
                      '${social.friends.length} Friends',
                      style: WaveType.meta
                          .copyWith(color: waveTextSecondary(context)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Add friend ──────────────────────────────────
              Text('Add a friend', style: WaveType.sectionTitle),
              const SizedBox(height: 8),
              Row(
                children: [
                  SizedBox(
                    width: 320,
                    child: TextBox(
                      controller: _friend,
                      placeholder: 'Enter their username',
                      onSubmitted: (_) => _busy ? null : _sendRequest(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: _busy ? null : _sendRequest,
                    child: const Text('Send request'),
                  ),
                ],
              ),
              if (_msg != null) ...[
                const SizedBox(height: 8),
                Text(_msg!, style: WaveType.meta),
              ],
              if (!social.online) ...[
                const SizedBox(height: 8),
                Text(
                  'Friends need the PlaYGrid server (USERNAME_SERVER_URL).',
                  style: WaveType.meta
                      .copyWith(color: waveTextTertiary(context)),
                ),
              ],
              // ── Requests ───────────────────────────────────
              if (social.incoming.isNotEmpty) ...[
                const SizedBox(height: 28),
                Text('Friend requests', style: WaveType.sectionTitle),
                const SizedBox(height: 8),
                for (final u in social.incoming)
                  _PersonRow(
                    user: u,
                    trailing: [
                      FilledButton(
                        child: const Text('Accept'),
                        onPressed: () async {
                          await ref
                              .read(socialServiceProvider)
                              .respond(u.username, accept: true);
                          ref.invalidate(socialStateProvider);
                        },
                      ),
                      const SizedBox(width: 8),
                      Button(
                        child: const Text('Decline'),
                        onPressed: () async {
                          await ref
                              .read(socialServiceProvider)
                              .respond(u.username, accept: false);
                          ref.invalidate(socialStateProvider);
                        },
                      ),
                    ],
                  ),
              ],
              // ── Friends ────────────────────────────────────
              const SizedBox(height: 28),
              Text('Friends', style: WaveType.sectionTitle),
              const SizedBox(height: 8),
              if (social.friends.isEmpty)
                Text('No friends yet.',
                    style: WaveType.meta
                        .copyWith(color: waveTextTertiary(context)))
              else
                for (final u in social.friends)
                  _PersonRow(
                    user: u,
                    trailing: [
                      Button(
                        child: const Text('Follow'),
                        onPressed: () async {
                          await ref
                              .read(socialServiceProvider)
                              .follow(u.username);
                          ref.invalidate(socialStateProvider);
                        },
                      ),
                      const SizedBox(width: 8),
                      Button(
                        child: const Text('Invite to PG ROOM'),
                        onPressed: () => context.go('/jam'),
                      ),
                    ],
                  ),
              // ── Playlists ──────────────────────────────────
              const SizedBox(height: 32),
              Text('Public Playlists', style: WaveType.sectionTitle),
              const SizedBox(height: 12),
              if (playlists.isEmpty)
                Text('No playlists yet.',
                    style: WaveType.meta
                        .copyWith(color: waveTextTertiary(context)))
              else
                SizedBox(
                  height: 190,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: playlists.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 14),
                    itemBuilder: (context, i) {
                      final p = playlists[i];
                      String cover = p.customCoverUri;
                      if (cover.isEmpty) {
                        for (final t in p.tracks) {
                          if (t.artworkUrl.isNotEmpty) {
                            cover = t.artworkUrl;
                            break;
                          }
                        }
                      }
                      return GestureDetector(
                        onTap: () => context.go('/playlists/${p.id}'),
                        child: SizedBox(
                          width: 140,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              WaveArtwork(
                                  url: cover,
                                  size: 140,
                                  radius: 10,
                                  label: p.title),
                              const SizedBox(height: 8),
                              Text(p.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: WaveType.trackTitle
                                      .copyWith(fontSize: 13)),
                              Text('By ${name.isEmpty ? 'you' : name}',
                                  style: WaveType.meta.copyWith(
                                      color: waveTextSecondary(context))),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 120),
            ],
          ),
        ),
      ],
    );
  }
}

class _PersonRow extends StatelessWidget {
  final SocialUser user;
  final List<Widget> trailing;
  const _PersonRow({required this.user, required this.trailing});

  @override
  Widget build(BuildContext context) {
    ImageProvider? img;
    if (user.avatar.startsWith('data:image')) {
      try {
        img = MemoryImage(base64Decode(user.avatar.split(',').last));
      } catch (_) {}
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.12),
              image: img == null
                  ? null
                  : DecorationImage(image: img, fit: BoxFit.cover),
            ),
            alignment: Alignment.center,
            child: img == null
                ? Text(user.username[0].toUpperCase(),
                    style: const TextStyle(fontWeight: FontWeight.w800))
                : null,
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(user.username, style: WaveType.trackTitle)),
          ...trailing,
        ],
      ),
    );
  }
}

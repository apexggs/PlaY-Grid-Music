import 'dart:async';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/network_monitor.dart';
import '../../features/downloads/download_manager.dart';
import '../../features/innertube/innertube_api.dart';
import '../../features/innertube/yt_session_keeper.dart';
import '../../features/lastfm/auth_repository.dart';
import '../theme/tokens.dart';
import 'buttons.dart';

/// Global Fluent InfoBar host — non-blocking feedback docked above content.
///
/// Shows (highest priority first):
/// - offline network
/// - Last.fm session expired
/// - latest download done/error
///
/// Dismissible per-bar, auto-collapses when clear. Rendered by [WaveShell]
/// directly under the title bar so it never blocks playback.
/// One-shot "running in the tray" hint, set on first hide-to-tray.
/// Session-scoped (resets on relaunch) — the pref itself lives in Prefs.
final trayHintProvider = StateProvider<bool>((_) => false);

class WaveInfoBarHost extends ConsumerStatefulWidget {
  const WaveInfoBarHost({super.key});
  @override
  ConsumerState<WaveInfoBarHost> createState() => _WaveInfoBarHostState();
}

class _WaveInfoBarHostState extends ConsumerState<WaveInfoBarHost> {
  bool _dismissedOffline = false;
  bool _dismissedAuth = false;
  bool _dismissedYt = false;
  String? _dismissedDownloadKey;
  bool _ytRecovering = false;
  Timer? _ytRecoverDelay;

  @override
  void initState() {
    super.initState();
    // The stale flag may already be set before this host mounts.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(ytAuthStaleProvider)) _scheduleRecoverYt();
    });
  }

  @override
  void dispose() {
    _ytRecoverDelay?.cancel();
    super.dispose();
  }

  /// Defers silent WebView2 session recovery briefly after launch so cold
  /// Edge WebView2 boot never stalls the UI thread or shows a busy cursor
  /// right when the user opens a newly downloaded build.
  void _scheduleRecoverYt() {
    if (_ytRecovering ||
        YtSessionKeeper.autoAttempted ||
        (_ytRecoverDelay?.isActive ?? false)) {
      return;
    }
    _ytRecoverDelay = Timer(const Duration(seconds: 4), () {
      _ytRecoverDelay = null;
      if (mounted && ref.read(ytAuthStaleProvider)) {
        unawaited(_recoverYt());
      }
    });
  }

  /// A restart (every setup/portable update is one) often brings back
  /// a stored YouTube jar Google has already rotated out. Before
  /// telling the user to sign in again, try once per run to re-mint it
  /// silently from the persisted WebView2 profile.
  Future<void> _recoverYt() async {
    if (_ytRecovering || YtSessionKeeper.autoAttempted) return;
    if (!ref.read(ytConnectionProvider).connected) return;
    setState(() => _ytRecovering = true);
    try {
      await YtSessionKeeper.autoRecover(ref);
    } finally {
      if (mounted) setState(() => _ytRecovering = false);
    }
  }

  final _portal = OverlayPortalController()..show();

  /// Notification card in the app's own theme.
  Widget _card(BuildContext context, Widget bar) {
    if (bar is! InfoBar) return bar;
    final color = switch (bar.severity) {
      InfoBarSeverity.success => const Color(0xFF3DBB6C),
      InfoBarSeverity.error => const Color(0xFFE0506A),
      InfoBarSeverity.warning => const Color(0xFFE0A030),
      _ => waveAccent(context),
    };
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: waveSurfaceRaised(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: waveDivider(context)),
        boxShadow: const [
          BoxShadow(
              color: Color(0x55000000), blurRadius: 18, offset: Offset(0, 6)),
        ],
      ),
      child: Row(children: [
        Container(
          width: 4,
          height: 40,
          decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(4)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DefaultTextStyle.merge(
                  style: const TextStyle(fontWeight: FontWeight.w700),
                  child: bar.title),
              if (bar.content != null)
                DefaultTextStyle.merge(
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 12, color: waveTextSecondary(context)),
                  child: bar.content!,
                ),
            ],
          ),
        ),
        if (bar.action != null) ...[const SizedBox(width: 8), bar.action!],
        if (bar.onClose != null)
          IconButton(
              icon: const Icon(FluentIcons.chrome_close, size: 10),
              onPressed: bar.onClose),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<bool>(ytAuthStaleProvider, (prev, stale) {
      if (stale && prev != true) _scheduleRecoverYt();
    });
    final online = ref.watch(networkMonitorProvider);
    final auth = ref.watch(authRepositoryProvider);
    final downloads = ref.watch(downloadManagerProvider);

    final bars = <Widget>[];
    if (ref.watch(trayHintProvider)) {
      bars.add(InfoBar(
        title: const Text('Playing in the tray'),
        content: const Text(
            'Closing hides PlaYGrid Music — Quit from the tray menu to exit.'),
        severity: InfoBarSeverity.info,
        isLong: false,
        onClose: () =>
            ref.read(trayHintProvider.notifier).state = false,
      ));
    }
    // Offline / Last.fm banners were removed: the app always behaves as online.
    // YouTube Music session refresh runs silently in the background on startup
    // without pushing the screen down. Only surface a banner if background
    // recovery has already finished and the session is still stale.
    if (ref.watch(ytConnectionProvider).connected &&
        ref.watch(ytAuthStaleProvider) &&
        !_ytRecovering &&
        YtSessionKeeper.autoAttempted &&
        !_dismissedYt) {
      bars.add(InfoBar(
        title: const Text('YouTube Music session expired'),
        content: const Text(
            'Reconnect to load your library, history and uploads again.'),
        severity: InfoBarSeverity.warning,
        isLong: false,
        action: WaveLink(
          onPressed: () => context.go('/settings?section=integrations'),
          child: const Text('Reconnect'),
        ),
        onClose: () => setState(() => _dismissedYt = true),
      ));
    }
    DownloadEntry? latest;
    for (final d in downloads) {
      if (d.status == DownloadStatus.done ||
          d.status == DownloadStatus.error) {
        latest = d;
      }
    }
    // Restored-at-boot rows are history (see DownloadManager._muted) —
    // only entries that finished this session may announce.
    final announcer = ref.read(downloadManagerProvider.notifier);
    if (latest != null &&
        _dismissedDownloadKey != latest.key &&
        announcer.shouldAnnounce(latest.key)) {
      final entry = latest;
      bars.add(InfoBar(
        title: Text(entry.status == DownloadStatus.done
            ? 'Download complete'
            : 'Download failed'),
        content: Text('${entry.title} — ${entry.artist}'),
        severity: entry.status == DownloadStatus.done
            ? InfoBarSeverity.success
            : InfoBarSeverity.error,
        isLong: false,
        action: WaveLink(
          onPressed: () => context.go('/library?tab=downloads'),
          child: const Text('Open'),
        ),
        onClose: () {
          announcer.muteAnnouncement(entry.key);
          setState(() => _dismissedDownloadKey = entry.key);
        },
      ));
    }
    // Drawn over the app, so nothing underneath gets pushed down.
    return OverlayPortal(
      controller: _portal,
      overlayChildBuilder: (context) => Positioned(
        right: 16,
        bottom: 110,
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [for (final bar in bars) _card(context, bar)],
        ),
      ),
      child: const SizedBox.shrink(),
    );
  }
}

import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:video_player/video_player.dart';

import '../../core/l10n/app_language.dart';
import '../../state/appearance.dart';
import '../../core/layout/adaptive.dart';
import '../../core/media/local_photo.dart';
import '../../core/theme/accent_scope.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';

/// Photo / video / voice-note bubble in a chat.
class MediaBubble extends StatelessWidget {
  const MediaBubble({super.key, required this.message, required this.ticks});
  final Message message;
  final Widget ticks;

  @override
  Widget build(BuildContext context) {
    final mine = message.fromMe;
    final body = switch (message.kind) {
      MessageKind.image => _ImageBody(message: message),
      MessageKind.video => _VideoBody(message: message),
      MessageKind.document => _DocBody(message: message, mine: mine),
      _ => VoiceNotePlayer(message: message, mine: mine),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Align(
        alignment: mine ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
        child: Container(
          width: message.kind == MessageKind.voice ? 250 : 240,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: mine ? Appearance.instance.bubbleFor(message.conversationId) : AppColors.bubbleIn,
            borderRadius: BorderRadiusDirectional.only(
              topStart: const Radius.circular(18),
              topEnd: const Radius.circular(18),
              bottomStart: Radius.circular(mine ? 18 : 6),
              bottomEnd: Radius.circular(mine ? 6 : 18),
            ),
            border: mine ? null : Border.all(color: AppColors.bubbleBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              body,
              if (message.text.isNotEmpty && message.kind != MessageKind.voice && message.kind != MessageKind.document)
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
                  child: Text(
                    message.text,
                    textDirection: directionOf(message.text),
                    style: AppText.bodyMd.copyWith(color: mine ? Colors.white : AppColors.ink, fontSize: 15),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(leftToRight(tr(message.time)), style: AppText.labelXs.copyWith(color: mine ? Colors.white70 : AppColors.ink3)),
                    if (mine) ...[const SizedBox(width: 4), ticks],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImageBody extends StatelessWidget {
  const _ImageBody({required this.message});
  final Message message;
  @override
  Widget build(BuildContext context) {
    final path = message.mediaPath;
    return GestureDetector(
      onTap: () {
        if (path != null && File(path).existsSync()) openFullScreen(context, FullScreenImage(path: path));
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: LocalPhoto(
          path: path,
          width: 232,
          height: 232,
          fallback: Container(
            width: 232,
            height: 160,
            color: AppColors.input,
            child: Icon(Icons.broken_image_outlined, color: AppColors.ink3),
          ),
        ),
      ),
    );
  }
}

class _VideoBody extends StatelessWidget {
  const _VideoBody({required this.message});
  final Message message;
  @override
  Widget build(BuildContext context) {
    final path = message.mediaPath;
    return GestureDetector(
      onTap: path == null ? null : () => openFullScreen(context, VideoPlayerScreen(path: path)),
      child: Container(
        width: 232,
        height: 150,
        decoration: BoxDecoration(color: const Color(0xFF0E161A), borderRadius: BorderRadius.circular(14)),
        child: Stack(
          children: [
            const Center(child: Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 54)),
            PositionedDirectional(
              start: 10,
              bottom: 8,
              child: Row(
                children: [
                  const Icon(Icons.videocam_rounded, color: Colors.white70, size: 16),
                  const SizedBox(width: 4),
                  Text(tr('Video · tap to play'), style: AppText.labelXs.copyWith(color: Colors.white70)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Plays a recorded voice note with a progress bar.
class VoiceNotePlayer extends StatefulWidget {
  const VoiceNotePlayer({super.key, required this.message, required this.mine});
  final Message message;
  final bool mine;
  @override
  State<VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<VoiceNotePlayer> {
  AudioPlayer? _player; // created on the first play, so scrolling past voice notes costs nothing
  Duration _pos = Duration.zero;
  bool _playing = false;
  final _subs = <StreamSubscription<dynamic>>[];

  AudioPlayer _open() {
    final player = AudioPlayer();
    _subs
      ..add(player.onPositionChanged.listen((p) => setState(() => _pos = p)))
      ..add(
        player.onPlayerComplete.listen(
          (_) => setState(() {
            _playing = false;
            _pos = Duration.zero;
          }),
        ),
      );
    return player;
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    _player?.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    final path = widget.message.mediaPath;
    if (path == null || !File(path).existsSync()) {
      showToast(context, 'Voice note file not found', icon: Icons.error_outline_rounded);
      return;
    }
    final player = _player ??= _open();
    if (_playing) {
      await player.pause();
    } else if (_pos > Duration.zero) {
      await player.resume();
    } else {
      await player.play(DeviceFileSource(path));
    }
    if (mounted) setState(() => _playing = !_playing);
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.message.durationSec.clamp(1, 3600);
    final progress = (_pos.inMilliseconds / (total * 1000)).clamp(0.0, 1.0);
    final fg = widget.mine ? Colors.white : AccentScope.of(context).primary;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(4, 6, 8, 0),
      child: Row(
        children: [
          IconButton(
            tooltip: _playing ? tr('Pause voice note') : tr('Play voice note'),
            onPressed: _toggle,
            icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded, color: fg, size: 30),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(value: progress, minHeight: 4, color: fg, backgroundColor: fg.withValues(alpha: 0.25)),
                ),
                const SizedBox(height: 6),
                Text(
                  _playing || _pos > Duration.zero ? formatDuration(_pos.inSeconds) : formatDuration(widget.message.durationSec),
                  style: AppText.labelXs.copyWith(color: widget.mine ? Colors.white70 : AppColors.ink3),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.mic_rounded, color: widget.mine ? Colors.white70 : AppColors.ink3, size: 20),
        ],
      ),
    );
  }
}

/// Records a voice note from the microphone.
class VoiceRecorder {
  final _rec = AudioRecorder();
  DateTime? _startedAt;

  int get elapsedSec => _startedAt == null ? 0 : DateTime.now().difference(_startedAt!).inSeconds;

  /// Returns false if the user denied the microphone.
  Future<bool> start() async {
    if (!await _rec.hasPermission()) return false;
    final dir = await getTemporaryDirectory();
    final path = '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _rec.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
    _startedAt = DateTime.now();
    return true;
  }

  /// Stops and returns (path, seconds), or null if nothing usable was recorded.
  Future<(String, int)?> stop() async {
    final path = await _rec.stop();
    final started = _startedAt;
    _startedAt = null;
    if (path == null || started == null) return null;
    final secs = DateTime.now().difference(started).inMilliseconds / 1000;
    if (secs < 1) return null; // too short — treat as a tap
    return (path, secs.round());
  }

  Future<void> cancel() async {
    await _rec.cancel();
    _startedAt = null;
  }

  void dispose() => _rec.dispose();
}

class FullScreenImage extends StatelessWidget {
  const FullScreenImage({super.key, required this.path});
  final String path;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      titleTextStyle: AppText.titleLg.copyWith(color: Colors.white),
    ),
    body: Center(child: InteractiveViewer(child: Image.file(File(path)))),
  );
}

class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({super.key, required this.path});
  final String path;
  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late final VideoPlayerController _c = VideoPlayerController.file(File(widget.path));
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _c.initialize().then((_) {
      if (!mounted) return;
      setState(() => _ready = true);
      _c.play();
    });
    _c.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      titleTextStyle: AppText.titleLg.copyWith(color: Colors.white),
    ),
    body: Center(
      child: !_ready
          ? const CircularProgressIndicator(color: Colors.white)
          : GestureDetector(
              onTap: () => _c.value.isPlaying ? _c.pause() : _c.play(),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  AspectRatio(aspectRatio: _c.value.aspectRatio, child: VideoPlayer(_c)),
                  if (!_c.value.isPlaying) const Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 72),
                ],
              ),
            ),
    ),
  );
}

class _DocBody extends StatelessWidget {
  const _DocBody({required this.message, required this.mine});
  final Message message;
  final bool mine;
  @override
  Widget build(BuildContext context) {
    final lines = message.text.split('\n');
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: mine ? Colors.white.withValues(alpha: 0.15) : AppColors.input, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: AppColors.soft(const Color(0xFFEDE7F6)), borderRadius: BorderRadius.circular(10)),
            child: Icon(Icons.insert_drive_file_rounded, color: AppColors.vivid(const Color(0xFF5E35B1))),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lines.first,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.labelLg.copyWith(fontSize: 14, color: mine ? Colors.white : AppColors.ink),
                ),
                if (lines.length > 1) Text(lines[1], style: AppText.labelXs.copyWith(color: mine ? Colors.white70 : AppColors.ink3)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../generated/l10n/zulip_localizations.dart';
import '../log.dart';
import '../model/content.dart';
import 'content.dart';
import 'dialog.dart';
import 'lightbox.dart';
import 'store.dart';

/// A compact player for an inline audio file in message content.
///
/// The audio is not fetched until the user first taps play.
class MessageAudioPlayer extends StatefulWidget {
  const MessageAudioPlayer({super.key, required this.node});

  final AudioNode node;

  /// The widest the player will be, in logical pixels.
  static const maxWidth = 320.0;

  @override
  State<MessageAudioPlayer> createState() => _MessageAudioPlayerState();
}

class _MessageAudioPlayerState extends State<MessageAudioPlayer> {
  /// The player that is currently playing, if any.
  ///
  /// Playing one audio file pauses any other, rather than layering them.
  static _MessageAudioPlayerState? _current;

  VideoPlayerController? _controller;

  /// Whether we're waiting for the controller to initialize.
  bool _loading = false;

  /// Whether the controller failed to initialize.
  bool _failed = false;

  /// The position being dragged to on the slider, if it's being dragged.
  Duration? _sliderPosition;

  @override
  void dispose() {
    if (identical(_current, this)) _current = null;
    _controller?.removeListener(_handleControllerUpdate);
    _controller?.dispose();
    _controller = null;
    super.dispose();
  }

  void _handleControllerUpdate() {
    setState(() {});
  }

  Uri? _resolveSrc() {
    final store = PerAccountStoreWidget.of(context);
    return store.tryResolveUrl(widget.node.srcUrl);
  }

  Future<void> _initialize() async {
    final src = _resolveSrc();
    if (src == null) { // TODO(log)
      _fail();
      return;
    }
    final store = PerAccountStoreWidget.of(context);

    assert(debugLog('VideoPlayerController.networkUrl($src)'));
    final controller = VideoPlayerController.networkUrl(src,
      httpHeaders: mediaPlayerHttpHeaders(store, src));
    _controller = controller;
    setState(() {
      _loading = true;
      _failed = false;
    });

    try {
      await controller.initialize();
    } catch (error) { // TODO(log)
      assert(debugLog('VideoPlayerController.initialize failed: $error'));
      if (!mounted) return;
      _fail();
      return;
    }
    if (!mounted) return; // the controller was disposed with us
    controller.addListener(_handleControllerUpdate);
    setState(() {
      _loading = false;
    });
  }

  void _fail() {
    _controller?.dispose();
    setState(() {
      _controller = null;
      _loading = false;
      _failed = true;
    });
    _offerOpenInBrowser();
  }

  Future<void> _offerOpenInBrowser() async {
    final zulipLocalizations = ZulipLocalizations.of(context);
    final dialogStatus = showSuggestedActionDialog(
      context: context,
      title: zulipLocalizations.errorAudioPlayerFailed,
      message: zulipLocalizations.errorAudioPlayerFailedTryBrowser,
      actionButtonText: zulipLocalizations.dialogOpenInBrowser);
    final shouldOpen = await dialogStatus.result;
    if (!mounted) return;
    if (shouldOpen != true) return;
    await _openInBrowser();
  }

  Future<void> _openInBrowser() async {
    final src = _resolveSrc();
    if (src == null) return; // TODO(log)
    await openMediaInBrowser(context, src);
  }

  Future<void> _handlePlayPause() async {
    if (_loading) return;
    if (_failed) {
      await _openInBrowser();
      return;
    }

    if (_controller == null) {
      await _initialize();
      if (!mounted || _controller == null) return;
      await _play();
      return;
    }

    if (_controller!.value.isPlaying) {
      await _controller!.pause();
    } else {
      await _play();
    }
  }

  Future<void> _play() async {
    final controller = _controller!;
    if (!identical(_current, this)) {
      await _current?._controller?.pause();
      _current = this;
    }
    final value = controller.value;
    if (value.duration > Duration.zero && value.position >= value.duration) {
      await controller.seekTo(Duration.zero);
    }
    await controller.play();
  }

  @override
  Widget build(BuildContext context) {
    final zulipLocalizations = ZulipLocalizations.of(context);
    final theme = Theme.of(context);
    final controller = _controller;
    final value = controller?.value;
    final isInitialized = value != null && value.isInitialized;
    final duration = isInitialized ? value.duration : Duration.zero;
    final position = _sliderPosition
      ?? (isInitialized ? value.position : Duration.zero);

    final labelStyle = theme.textTheme.bodySmall!.copyWith(
      color: theme.colorScheme.onSurfaceVariant);

    final Widget playButton;
    if (_loading) {
      playButton = const Padding(
        padding: EdgeInsets.all(12),
        child: SizedBox(width: 24, height: 24,
          child: CircularProgressIndicator(strokeWidth: 2)));
    } else if (_failed) {
      playButton = IconButton(
        tooltip: zulipLocalizations.audioPlayerOpenInBrowserTooltip,
        onPressed: _handlePlayPause,
        icon: const Icon(Icons.open_in_new));
    } else {
      final isPlaying = value?.isPlaying ?? false;
      playButton = IconButton(
        tooltip: isPlaying
          ? zulipLocalizations.audioPlayerPauseTooltip
          : zulipLocalizations.audioPlayerPlayTooltip,
        onPressed: _handlePlayPause,
        icon: Icon(isPlaying
          ? Icons.pause_circle_rounded
          : Icons.play_circle_rounded),
        iconSize: 36);
    }

    return Padding(
      // Separate players vertically when they flow onto separate lines.
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: MessageAudioPlayer.maxWidth),
        child: Material(
          color: ContentTheme.of(context).colorMessageMediaContainerBackground,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: Row(mainAxisSize: MainAxisSize.max, children: [
              playButton,
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(widget.node.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium),
                  Row(children: [
                    VideoDurationLabel(position,
                      style: labelStyle,
                      semanticsLabel: zulipLocalizations.audioPlayerCurrentPosition),
                    Expanded(child: _buildSlider(position, duration)),
                    VideoDurationLabel(duration,
                      style: labelStyle,
                      semanticsLabel: zulipLocalizations.audioPlayerDuration),
                  ]),
                ])),
            ])))));
  }

  Widget _buildSlider(Duration position, Duration duration) {
    final controller = _controller;
    final enabled = controller != null && controller.value.isInitialized
      && duration > Duration.zero;
    final max = duration.inMilliseconds.toDouble();
    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 3,
        overlayShape: SliderComponentShape.noOverlay),
      child: Slider(
        value: enabled
          ? position.inMilliseconds.clamp(0, duration.inMilliseconds).toDouble()
          : 0,
        max: enabled ? max : 1,
        onChanged: enabled
          ? (value) => setState(() {
              _sliderPosition = Duration(milliseconds: value.toInt());
            })
          : null,
        onChangeEnd: enabled
          ? (value) async {
              final target = Duration(milliseconds: value.toInt());
              await controller.seekTo(target);
              if (!mounted) return;
              setState(() {
                _sliderPosition = null;
              });
            }
          : null));
  }
}

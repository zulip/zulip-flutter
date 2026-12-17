import 'dart:async';

import 'package:flutter/foundation.dart';

import 'binding.dart';

/// Where in the process of making a voice message a [VoiceMessageRecorder] is.
enum VoiceMessageStatus {
  /// Nothing is happening.
  idle,

  /// A recording has been requested, but hasn't actually started yet.
  ///
  /// This includes the time the user may spend answering
  /// a prompt to give the app permission to use the microphone.
  starting,

  /// Audio is being recorded.
  recording,

  /// The recording has ended and its file is available,
  /// until [VoiceMessageRecorder.release] is called.
  processing,
}

/// What came of [VoiceMessageRecorder.start].
enum VoiceMessageStart {
  /// Recording began.
  started,

  /// The app isn't allowed to use the microphone.
  permissionDenied,

  /// [VoiceMessageRecorder.finish] or [VoiceMessageRecorder.cancel] was called
  /// before recording could begin, so it never did.
  abandoned,
}

/// What came of [VoiceMessageRecorder.finish].
sealed class VoiceMessageResult {
  const VoiceMessageResult();
}

/// The recording was kept, and is ready to send.
///
/// The recorder is in [VoiceMessageStatus.processing],
/// and [file] remains available until [VoiceMessageRecorder.release] is called.
class VoiceMessageRecorded extends VoiceMessageResult {
  const VoiceMessageRecorded(this.file);

  final XFile file;
}

/// The recording was too short to be deliberate, and has been discarded.
class VoiceMessageTooShort extends VoiceMessageResult {
  const VoiceMessageTooShort();
}

/// There was no recording to finish.
class VoiceMessageNothingRecorded extends VoiceMessageResult {
  const VoiceMessageNothingRecorded();
}

/// Records a voice message from the microphone.
///
/// The usual sequence is [start], then [finish] to get the audio file
/// (or [cancel] to discard it), then [release] when done with the file.
/// Listeners are notified of changes to [status], [elapsed],
/// and [willCancelOnRelease].
class VoiceMessageRecorder extends ChangeNotifier {
  /// A recording shorter than this is taken to be an accidental press.
  static const minDuration = Duration(seconds: 1);

  /// The recording is ended automatically when it reaches this length.
  ///
  /// At the bit rate we record at, this is about 5 MiB,
  /// well below the default limit on the size of an upload.
  static const maxDuration = Duration(minutes: 10);

  static const _tickInterval = Duration(milliseconds: 100);

  VoiceMessageStatus get status => _status;
  VoiceMessageStatus _status = VoiceMessageStatus.idle;

  /// How long the recording has been going, while [status] is
  /// [VoiceMessageStatus.recording].
  Duration get elapsed => _elapsed;
  Duration _elapsed = Duration.zero;

  /// Whether the user has indicated that the recording should be thrown away
  /// when they let go, by sliding away from the button.
  bool get willCancelOnRelease => _willCancelOnRelease;
  bool _willCancelOnRelease = false;
  set willCancelOnRelease(bool value) {
    if (_willCancelOnRelease == value) return;
    _willCancelOnRelease = value;
    notifyListeners();
  }

  /// Called when the recording reaches [maxDuration].
  ///
  /// The callback should call [finish] (or [cancel]).
  VoidCallback? onMaxDuration;

  AudioRecorder? _recorder;
  Timer? _timer;

  /// Set when [finish] or [cancel] is called while [status] is
  /// [VoiceMessageStatus.starting].
  bool _endRequested = false;
  Completer<void>? _startCompleter;
  bool _startSucceeded = false;

  bool _isDisposed = false;

  void _setStatus(VoiceMessageStatus status) {
    _status = status;
    if (!_isDisposed) notifyListeners();
  }

  /// Starts recording, asking for permission to use the microphone if needed.
  ///
  /// Throws if the recorder fails to start; the status is then [idle].
  Future<VoiceMessageStart> start() async {
    assert(_status == VoiceMessageStatus.idle);
    _endRequested = false;
    _startSucceeded = false;
    _willCancelOnRelease = false;
    _elapsed = Duration.zero;
    _setStatus(VoiceMessageStatus.starting);

    final startCompleter = _startCompleter = Completer<void>();
    final recorder = ZulipBinding.instance.createAudioRecorder();
    try {
      final permitted = await recorder.hasPermission();
      if (!permitted) {
        await recorder.dispose();
        _setStatus(VoiceMessageStatus.idle);
        return VoiceMessageStart.permissionDenied;
      }
      if (_endRequested || _isDisposed) {
        await recorder.dispose();
        _setStatus(VoiceMessageStatus.idle);
        return VoiceMessageStart.abandoned;
      }
      await recorder.start();
      if (_isDisposed) {
        // Don't leave the microphone on, with nothing to stop it.
        await recorder.dispose();
        return VoiceMessageStart.abandoned;
      }
    } catch (_) {
      await recorder.dispose();
      _setStatus(VoiceMessageStatus.idle);
      rethrow;
    } finally {
      startCompleter.complete();
    }

    _recorder = recorder;
    _startSucceeded = true;
    _timer = Timer.periodic(_tickInterval, _handleTick);
    _setStatus(VoiceMessageStatus.recording);
    return VoiceMessageStart.started;
  }

  void _handleTick(Timer timer) {
    _elapsed += _tickInterval;
    notifyListeners();
    if (_elapsed >= maxDuration) {
      timer.cancel();
      _timer = null;
      onMaxDuration?.call();
    }
  }

  /// Waits for an in-progress [start] to finish, after saying to stop it.
  ///
  /// Returns whether recording did begin.
  Future<bool> _awaitStartEnd() async {
    _endRequested = true;
    await _startCompleter?.future;
    return _startSucceeded;
  }

  /// Ends the recording, to be kept unless it's too short.
  ///
  /// Throws if the recorder fails to stop; the recording is then discarded,
  /// and the status is [idle].
  Future<VoiceMessageResult> finish() async {
    if (_status == VoiceMessageStatus.starting) {
      if (!await _awaitStartEnd()) {
        return const VoiceMessageNothingRecorded();
      }
    }
    if (_status != VoiceMessageStatus.recording) {
      return const VoiceMessageNothingRecorded();
    }

    _timer?.cancel();
    _timer = null;
    final recorder = _recorder!;
    final tooShort = _elapsed < minDuration;
    // Leave the recording status first, so that a second call to [finish]
    // or [cancel] while we're awaiting the recorder does nothing.
    _status = VoiceMessageStatus.processing;

    XFile? file;
    try {
      if (tooShort) {
        await recorder.cancel();
      } else {
        file = await recorder.stop();
      }
    } catch (_) {
      await _disposeRecorder();
      _setStatus(VoiceMessageStatus.idle);
      rethrow;
    }

    if (file == null) {
      await _disposeRecorder();
      _setStatus(VoiceMessageStatus.idle);
      return tooShort
        ? const VoiceMessageTooShort()
        : const VoiceMessageNothingRecorded();
    }
    _setStatus(VoiceMessageStatus.processing);
    return VoiceMessageRecorded(file);
  }

  /// Ends the recording and throws it away.
  Future<void> cancel() async {
    if (_status == VoiceMessageStatus.starting) {
      if (!await _awaitStartEnd()) return;
    }
    if (_status != VoiceMessageStatus.recording) return;

    _timer?.cancel();
    _timer = null;
    final recorder = _recorder!;
    // Mark this as no longer recording, so a second call does nothing.
    _status = VoiceMessageStatus.processing;
    try {
      await recorder.cancel();
    } catch (_) {
      // TODO(log)
      // The recording is being thrown away anyway, and disposing the
      // recorder below ends it and deletes its file.
    } finally {
      await _disposeRecorder();
      _setStatus(VoiceMessageStatus.idle);
    }
  }

  /// Declares that the file from [finish] is no longer needed, and deletes it.
  Future<void> release() async {
    if (_status != VoiceMessageStatus.processing) return;
    await _disposeRecorder();
    _setStatus(VoiceMessageStatus.idle);
  }

  Future<void> _disposeRecorder() async {
    final recorder = _recorder;
    _recorder = null;
    await recorder?.dispose();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _timer?.cancel();
    unawaited(_recorder?.dispose());
    _recorder = null;
    super.dispose();
  }
}

/// The filename to give an uploaded voice message recorded at [time].
String voiceMessageFilename(DateTime time) {
  String two(int n) => n.toString().padLeft(2, '0');
  return 'voice-message-${time.year}-${two(time.month)}-${two(time.day)}'
    '-${two(time.hour)}-${two(time.minute)}-${two(time.second)}.m4a';
}

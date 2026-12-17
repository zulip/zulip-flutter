import 'dart:async';

import 'package:checks/checks.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zulip/model/voice_message.dart';

import 'binding.dart';

void main() {
  TestZulipBinding.ensureInitialized();

  late VoiceMessageRecorder recorder;
  late int notifyCount;

  /// Run [body] with a fresh [recorder], in a [FakeAsync] zone.
  void doTest(String description, void Function(FakeAsync async) body) {
    test(description, () {
      addTearDown(testBinding.reset);
      fakeAsync((async) {
        recorder = VoiceMessageRecorder();
        notifyCount = 0;
        recorder.addListener(() => notifyCount++);
        body(async);
        recorder.dispose();
      });
    });
  }

  /// Run [future] to completion, and return its result.
  T await_<T>(FakeAsync async, Future<T> future) {
    late T result;
    future.then((v) => result = v);
    async.flushMicrotasks();
    return result;
  }

  FakeAudioRecorder fakeRecorder() => testBinding.audioRecorders.single;

  doTest('start, then finish with a long enough recording', (async) {
    check(recorder.status).equals(VoiceMessageStatus.idle);
    check(await_(async, recorder.start())).equals(VoiceMessageStart.started);
    check(recorder.status).equals(VoiceMessageStatus.recording);
    check(fakeRecorder().isRecording).isTrue();

    async.elapse(const Duration(seconds: 3));
    check(recorder.elapsed).equals(const Duration(seconds: 3));

    final result = await_(async, recorder.finish());
    check(result).isA<VoiceMessageRecorded>()
      .has((r) => r.file, 'file').identicalTo(fakeRecorder().recording);
    check(recorder.status).equals(VoiceMessageStatus.processing);
    check(fakeRecorder().wasStopped).isTrue();
    check(fakeRecorder().isDisposed).isFalse();

    // The ticking has stopped.
    async.elapse(const Duration(seconds: 3));
    check(recorder.elapsed).equals(const Duration(seconds: 3));

    await_(async, recorder.release());
    check(recorder.status).equals(VoiceMessageStatus.idle);
    check(fakeRecorder().isDisposed).isTrue();
  });

  doTest('finish too soon', (async) {
    await_(async, recorder.start());
    async.elapse(const Duration(milliseconds: 500));

    check(await_(async, recorder.finish())).isA<VoiceMessageTooShort>();
    check(recorder.status).equals(VoiceMessageStatus.idle);
    check(fakeRecorder().wasStopped).isFalse();
    check(fakeRecorder().wasCanceled).isTrue();
    check(fakeRecorder().isDisposed).isTrue();
  });

  doTest('cancel', (async) {
    await_(async, recorder.start());
    async.elapse(const Duration(seconds: 5));

    await_(async, recorder.cancel());
    check(recorder.status).equals(VoiceMessageStatus.idle);
    check(fakeRecorder().wasCanceled).isTrue();
    check(fakeRecorder().isDisposed).isTrue();

    // Nothing more is recorded.
    async.elapse(const Duration(seconds: 5));
    check(recorder.elapsed).equals(const Duration(seconds: 5));
  });

  doTest('finish or cancel when not recording', (async) {
    check(await_(async, recorder.finish())).isA<VoiceMessageNothingRecorded>();
    await_(async, recorder.cancel());
    await_(async, recorder.release());
    check(recorder.status).equals(VoiceMessageStatus.idle);
    check(testBinding.audioRecorders).isEmpty();
  });

  doTest('permission denied', (async) {
    testBinding.audioRecordingPermissionGranted = false;
    check(await_(async, recorder.start())).equals(VoiceMessageStart.permissionDenied);
    check(recorder.status).equals(VoiceMessageStatus.idle);
    check(fakeRecorder().isRecording).isFalse();
    check(fakeRecorder().isDisposed).isTrue();
  });

  doTest('recorder fails to start', (async) {
    testBinding.audioRecordingStartException = Exception('failed');
    Object? error;
    recorder.start().then<void>((_) {}, onError: (Object e) => error = e);
    async.flushMicrotasks();
    check(error).isA<Exception>();
    check(recorder.status).equals(VoiceMessageStatus.idle);
    check(fakeRecorder().isDisposed).isTrue();
  });

  // The first time, the user's finger is likely to be lifted
  // while the system's permission prompt is showing.
  for (final (description, end) in [
    ('finish', (VoiceMessageRecorder r) => r.finish()),
    ('cancel', (VoiceMessageRecorder r) => r.cancel()),
  ]) {
    doTest('$description while waiting for permission', (async) {
      final permission = Completer<bool>();
      testBinding.audioRecordingPermissionFuture = permission.future;

      VoiceMessageStart? startResult;
      recorder.start().then((r) => startResult = r);
      async.flushMicrotasks();
      check(recorder.status).equals(VoiceMessageStatus.starting);

      bool ended = false;
      end(recorder).then((_) => ended = true);
      async.flushMicrotasks();
      check(ended).isFalse();

      permission.complete(true);
      async.flushMicrotasks();
      check(startResult).equals(VoiceMessageStart.abandoned);
      check(ended).isTrue();
      check(recorder.status).equals(VoiceMessageStatus.idle);
      check(fakeRecorder().isRecording).isFalse();
      check(fakeRecorder().isDisposed).isTrue();
    });
  }

  doTest('stops itself at the maximum duration', (async) {
    int maxDurationCalls = 0;
    recorder.onMaxDuration = () => maxDurationCalls++;
    await_(async, recorder.start());

    async.elapse(VoiceMessageRecorder.maxDuration - const Duration(seconds: 1));
    check(maxDurationCalls).equals(0);
    async.elapse(const Duration(seconds: 2));
    check(maxDurationCalls).equals(1);

    // The caller is expected to finish the recording.
    final result = await_(async, recorder.finish());
    check(result).isA<VoiceMessageRecorded>();
    async.elapse(const Duration(seconds: 5));
    check(maxDurationCalls).equals(1);
  });

  doTest('willCancelOnRelease notifies, and resets on a new recording', (async) {
    await_(async, recorder.start());
    final before = notifyCount;
    recorder.willCancelOnRelease = true;
    check(notifyCount).equals(before + 1);
    recorder.willCancelOnRelease = true;
    check(notifyCount).equals(before + 1);

    await_(async, recorder.cancel());
    await_(async, recorder.start());
    check(recorder.willCancelOnRelease).isFalse();
  });

  doTest('a second recording after the first', (async) {
    await_(async, recorder.start());
    async.elapse(const Duration(seconds: 2));
    await_(async, recorder.cancel());

    await_(async, recorder.start());
    check(recorder.elapsed).equals(Duration.zero);
    async.elapse(const Duration(seconds: 2));
    check(await_(async, recorder.finish())).isA<VoiceMessageRecorded>();
    check(testBinding.audioRecorders).length.equals(2);
  });

  doTest('recorder fails to stop', (async) {
    await_(async, recorder.start());
    async.elapse(const Duration(seconds: 2));
    testBinding.audioRecordingStopException = Exception('oops');
    Object? error;
    recorder.finish().catchError((Object e) {
      error = e;
      return const VoiceMessageNothingRecorded();
    });
    async.flushMicrotasks();
    check(error).isA<Exception>();
    check(recorder.status).equals(VoiceMessageStatus.idle);
    check(fakeRecorder().isDisposed).isTrue();
  });

  doTest('recorder fails to cancel', (async) {
    await_(async, recorder.start());
    testBinding.audioRecordingStopException = Exception('oops');
    await_(async, recorder.cancel());
    check(recorder.status).equals(VoiceMessageStatus.idle);
    check(fakeRecorder().isDisposed).isTrue();
  });

  test('disposed while waiting for permission', () {
    addTearDown(testBinding.reset);
    fakeAsync((async) {
      final permission = Completer<bool>();
      testBinding.audioRecordingPermissionFuture = permission.future;
      final recorder = VoiceMessageRecorder();
      VoiceMessageStart? outcome;
      recorder.start().then((v) => outcome = v);
      async.flushMicrotasks();
      recorder.dispose();

      permission.complete(true);
      async.flushMicrotasks();
      check(outcome).equals(VoiceMessageStart.abandoned);
      final fake = testBinding.audioRecorders.single;
      check(fake.isRecording).isFalse();
      check(fake.isDisposed).isTrue();
    });
  });

  test('voiceMessageFilename', () {
    check(voiceMessageFilename(DateTime(2026, 3, 7, 9, 5, 2)))
      .equals('voice-message-2026-03-07-09-05-02.m4a');
  });
}

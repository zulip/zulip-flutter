import 'dart:async';

import 'package:checks/checks.dart';
import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_checks/flutter_checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:zulip/api/route/messages.dart';
import 'package:zulip/model/localizations.dart';
import 'package:zulip/widgets/audio.dart';
import 'package:zulip/widgets/lightbox.dart';

import '../api/fake_api.dart';
import '../example_data.dart' as eg;
import '../model/binding.dart';
import '../stdlib_checks.dart';
import 'content_test.dart';
import 'dialog_checks.dart';

const kTestAudioDuration = Duration(seconds: 20);

/// A [VideoPlayerPlatform] that supports several players at once.
///
/// Any URL containing "unsupported" fails to load.
class FakeAudioPlatform extends VideoPlayerPlatform {
  static final FakeAudioPlatform instance = FakeAudioPlatform();

  static void registerWith() {
    VideoPlayerPlatform.instance = instance;
  }

  final Map<int, FakeAudioPlayer> players = {};
  int _nextPlayerId = 1;

  /// The data source of each attempt to create a player, in order.
  final List<DataSource> createdSources = [];

  void reset() {
    for (final player in players.values) {
      unawaited(player.events.close());
    }
    players.clear();
    createdSources.clear();
    _nextPlayerId = 1;
  }

  @override
  Future<void> init() async {}

  @override
  Future<void> dispose(int playerId) async {
    unawaited(players.remove(playerId)?.events.close());
  }

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    createdSources.add(options.dataSource);
    final uri = options.dataSource.uri!;
    final player = FakeAudioPlayer(uri);
    if (uri.contains('unsupported')) {
      player.events.addError(PlatformException(
        code: 'VideoError', message: 'Failed to load video: Cannot Open'));
      return null;
    }
    final playerId = _nextPlayerId++;
    players[playerId] = player;
    player.events.add(VideoEvent(
      eventType: VideoEventType.initialized,
      duration: kTestAudioDuration,
      size: Size.zero,
      rotationCorrection: 0));
    return playerId;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) => players[playerId]!.events.stream;

  @override
  Future<void> setLooping(int playerId, bool looping) async {}

  @override
  Future<void> play(int playerId) async {
    players[playerId]!.play();
  }

  @override
  Future<void> pause(int playerId) async {
    players[playerId]!.pause();
  }

  @override
  Future<void> setVolume(int playerId, double volume) async {}

  @override
  Future<void> seekTo(int playerId, Duration position) async {
    players[playerId]!.seekTo(position);
  }

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}

  @override
  Future<Duration> getPosition(int playerId) async => players[playerId]!.position;

  @override
  Widget buildViewWithOptions(VideoViewOptions options) => const SizedBox.shrink();
}

class FakeAudioPlayer {
  FakeAudioPlayer(this.uri);

  final String uri;
  final events = StreamController<VideoEvent>();

  final Stopwatch _stopwatch = clock.stopwatch();
  Duration _lastSetPosition = Duration.zero;

  bool get isPlaying => _stopwatch.isRunning;

  Duration get position {
    final result = _lastSetPosition + _stopwatch.elapsed;
    return result >= kTestAudioDuration ? kTestAudioDuration : result;
  }

  void play() {
    _stopwatch.start();
    events.add(VideoEvent(
      eventType: VideoEventType.isPlayingStateUpdate, isPlaying: true));
  }

  void pause() {
    _stopwatch.stop();
    events.add(VideoEvent(
      eventType: VideoEventType.isPlayingStateUpdate, isPlaying: false));
  }

  void seekTo(Duration position) {
    _lastSetPosition = position >= kTestAudioDuration ? kTestAudioDuration : position;
    _stopwatch.reset();
  }

  /// Dispatch the events that a platform player would, upon playback ending.
  void pumpEvents() {
    if (position >= kTestAudioDuration && isPlaying) {
      _stopwatch.stop();
      events.add(VideoEvent(eventType: VideoEventType.completed));
      events.add(VideoEvent(
        eventType: VideoEventType.isPlayingStateUpdate, isPlaying: false));
    }
  }
}

void main() {
  TestZulipBinding.ensureInitialized();

  FakeAudioPlatform.registerWith();
  final platform = FakeAudioPlatform.instance;

  const audioUrl = '/user_uploads/2/f2/a_WnijOXIeRnI6OSxo9F6gZM/crab-rave.mp3';
  const otherAudioUrl = '/user_uploads/2/f2/b_WnijOXIeRnI6OSxo9F6gZM/other.mp3';
  const unsupportedAudioUrl = '/user_uploads/2/f2/c_WnijOXIeRnI6OSxo9F6gZM/unsupported.mp3';

  String audioHtml(String url) =>
    '<audio controls preload="metadata" src="$url" title="${url.split('/').last}"></audio>';

  Future<void> prepare(WidgetTester tester, List<String> urls) async {
    addTearDown(platform.reset);
    await prepareContent(tester,
      plainContent('<p>${urls.map(audioHtml).join('<br>')}</p>'),
      wrapWithPerAccountStoreWidget: true);
  }

  Finder playButtonAt(int index) =>
    find.byIcon(Icons.play_circle_rounded).at(index);
  final pauseButton = find.byIcon(Icons.pause_circle_rounded);

  Future<void> tapPlay(WidgetTester tester, {int index = 0}) async {
    await tester.tap(playButtonAt(index));
    await tester.pump(); // controller initialization
    await tester.pump(); // play
  }

  testWidgets('shows the title, and fetches nothing until played', (tester) async {
    await prepare(tester, [audioUrl]);
    check(find.text('crab-rave.mp3')).findsOne();
    check(find.byType(MessageAudioPlayer)).findsOne();
    check(platform.createdSources).isEmpty();
  });

  testWidgets('play and pause', (tester) async {
    await prepare(tester, [audioUrl]);

    await tapPlay(tester);
    check(platform.players.values.single.isPlaying).isTrue();
    check(pauseButton).findsOne();

    await tester.tap(pauseButton);
    await tester.pump();
    check(platform.players.values.single.isPlaying).isFalse();

    await tester.tap(playButtonAt(0));
    await tester.pump();
    check(platform.players.values.single.isPlaying).isTrue();
  });

  testWidgets('request is authenticated, since the file is on the realm', (tester) async {
    await prepare(tester, [audioUrl]);
    await tapPlay(tester);

    final source = platform.createdSources.single;
    check(source.uri).equals(eg.realmUrl.resolve(audioUrl).toString());
    check(source.httpHeaders).containsKey('Authorization');
  });

  testWidgets('shows position and duration', (tester) async {
    await prepare(tester, [audioUrl]);
    await tapPlay(tester);

    check(VideoDurationLabel.formatDuration(kTestAudioDuration)).equals('00:20');
    tester.widget(find.text('00:20'));
    tester.widget(find.text('00:00'));

    await tester.pump(const Duration(seconds: 5));
    tester.widget(find.text('00:05'));
    check(tester.widget<Slider>(find.byType(Slider)).value)
      .equals(const Duration(seconds: 5).inMilliseconds.toDouble());
  });

  testWidgets('seek with the slider', (tester) async {
    await prepare(tester, [audioUrl]);
    await tapPlay(tester);

    final rect = tester.getRect(find.byType(Slider));
    const padding = 24.0;
    final trackStart = rect.centerLeft + const Offset(padding, 0);
    final trackLength = rect.width - 2 * padding;
    await tester.tapAt(trackStart + Offset(trackLength / 2, 0));
    await tester.pump();

    check(platform.players.values.single.position)
      .isGreaterOrEqual(kTestAudioDuration * 0.45);
    check(platform.players.values.single.position)
      .isLessOrEqual(kTestAudioDuration * 0.55);
  });

  testWidgets('play again after reaching the end', (tester) async {
    await prepare(tester, [audioUrl]);
    await tapPlay(tester);
    final player = platform.players.values.single;

    await tester.pump(kTestAudioDuration + const Duration(seconds: 1));
    player.pumpEvents();
    await tester.pump();
    check(player.isPlaying).isFalse();
    check(player.position).equals(kTestAudioDuration);

    await tester.tap(playButtonAt(0));
    await tester.pump();
    check(player.isPlaying).isTrue();
    check(player.position).isLessThan(kTestAudioDuration);
  });

  testWidgets('only one player plays at a time', (tester) async {
    await prepare(tester, [audioUrl, otherAudioUrl]);

    await tapPlay(tester, index: 0);
    check(platform.players.values.map((p) => p.isPlaying)).deepEquals([true]);

    await tapPlay(tester, index: 0); // the first one's icon is now "pause",
    // so the first "play" button is the second player's
    final players = platform.players.values.toList();
    check(players).length.equals(2);
    check(players[0].isPlaying).isFalse();
    check(players[1].isPlaying).isTrue();

    // Resume the first.
    await tester.tap(playButtonAt(0));
    await tester.pump();
    check(players[0].isPlaying).isTrue();
    check(players[1].isPlaying).isFalse();
  });

  group('unsupported audio offers to open in browser', () {
    testWidgets('cancel: no launch, no API request', (tester) async {
      await prepare(tester, [unsupportedAudioUrl]);
      final store = await testBinding.globalStore.perAccount(eg.selfAccount.id);
      final connection = store.connection as FakeApiConnection;

      await tapPlay(tester);
      final zulipLocalizations = GlobalLocalizations.zulipLocalizations;
      final (_, cancelButton) = checkSuggestedActionDialog(tester,
        expectedTitle: zulipLocalizations.errorAudioPlayerFailed,
        expectedMessage: zulipLocalizations.errorAudioPlayerFailedTryBrowser,
        expectedActionButtonText: zulipLocalizations.dialogOpenInBrowser);
      await tester.tap(find.byWidget(cancelButton));
      await tester.pump(); // close dialog

      check(connection.takeRequests()).isEmpty();
      check(testBinding.takeLaunchUrlCalls()).isEmpty();
    });

    testWidgets('on-realm upload: fetch temp URL then launch', (tester) async {
      await prepare(tester, [unsupportedAudioUrl]);
      final store = await testBinding.globalStore.perAccount(eg.selfAccount.id);
      final connection = store.connection as FakeApiConnection;

      await tapPlay(tester);
      final zulipLocalizations = GlobalLocalizations.zulipLocalizations;
      final (actionButton, _) = checkSuggestedActionDialog(tester,
        expectedTitle: zulipLocalizations.errorAudioPlayerFailed,
        expectedMessage: zulipLocalizations.errorAudioPlayerFailedTryBrowser,
        expectedActionButtonText: zulipLocalizations.dialogOpenInBrowser);

      connection.prepare(json: GetFileTemporaryUrlResult(
        url: '/temp/s3kr1t-auth-token/unsupported.mp3').toJson());
      await tester.tap(find.byWidget(actionButton));
      await tester.pump(Duration.zero); // await API request
      check(connection.lastRequest).isA<http.Request>()
        ..method.equals('GET')
        ..url.path.equals('/api/v1/user_uploads/2/f2/c_WnijOXIeRnI6OSxo9F6gZM/unsupported.mp3');
      await tester.pump(); // launch

      final expectedLaunchMode = defaultTargetPlatform == TargetPlatform.iOS ?
        LaunchMode.externalApplication : LaunchMode.inAppBrowserView;
      check(testBinding.takeLaunchUrlCalls()).single.equals((
        url: eg.realmUrl.resolve('/temp/s3kr1t-auth-token/unsupported.mp3'),
        mode: expectedLaunchMode));
    }, variant: const TargetPlatformVariant({TargetPlatform.android, TargetPlatform.iOS}));

    testWidgets('after failing, the button opens the file in the browser', (tester) async {
      await prepare(tester, [unsupportedAudioUrl]);
      final store = await testBinding.globalStore.perAccount(eg.selfAccount.id);
      final connection = store.connection as FakeApiConnection;

      await tapPlay(tester);
      final (_, cancelButton) = checkSuggestedActionDialog(tester,
        expectedTitle: GlobalLocalizations.zulipLocalizations.errorAudioPlayerFailed,
        expectedMessage: GlobalLocalizations.zulipLocalizations.errorAudioPlayerFailedTryBrowser,
        expectedActionButtonText: GlobalLocalizations.zulipLocalizations.dialogOpenInBrowser);
      await tester.tap(find.byWidget(cancelButton));
      await tester.pump();

      connection.prepare(json: GetFileTemporaryUrlResult(
        url: '/temp/s3kr1t-auth-token/unsupported.mp3').toJson());
      await tester.tap(find.byIcon(Icons.open_in_new));
      await tester.pump(Duration.zero);
      check(connection.lastRequest).isA<http.Request>()
        .url.path.contains('unsupported.mp3');
      await tester.pump();
      check(testBinding.takeLaunchUrlCalls()).length.equals(1);
    }, variant: const TargetPlatformVariant({TargetPlatform.android, TargetPlatform.iOS}));
  });
}

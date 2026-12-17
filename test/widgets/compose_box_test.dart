import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:checks/checks.dart';
import 'package:collection/collection.dart';
import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_checks/flutter_checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zulip/api/model/events.dart';
import 'package:zulip/api/model/initial_snapshot.dart';
import 'package:zulip/api/model/model.dart';
import 'package:zulip/api/model/narrow.dart';
import 'package:zulip/api/route/channels.dart';
import 'package:zulip/api/route/messages.dart';
import 'package:zulip/log.dart';
import 'package:zulip/model/localizations.dart';
import 'package:zulip/model/message.dart';
import 'package:zulip/model/narrow.dart';
import 'package:zulip/model/store.dart';
import 'package:zulip/model/typing_status.dart';
import 'package:zulip/model/voice_message.dart';
import 'package:zulip/widgets/app.dart';
import 'package:zulip/widgets/button.dart';
import 'package:zulip/widgets/color.dart';
import 'package:zulip/widgets/compose_box.dart';
import 'package:zulip/widgets/message_list.dart';
import 'package:zulip/widgets/page.dart';
import 'package:zulip/widgets/icons.dart';
import 'package:zulip/widgets/theme.dart';

import '../api/fake_api.dart';
import '../example_data.dart' as eg;
import '../flutter_checks.dart';
import '../model/binding.dart';
import '../model/binding_checks.dart';
import '../model/content_test.dart';
import '../model/message_list_test.dart';
import '../model/store_checks.dart';
import '../model/test_store.dart';
import '../model/typing_status_test.dart';
import '../stdlib_checks.dart';
import 'checks.dart';
import 'dialog_checks.dart';
import 'test_app.dart';

void main() {
  TestZulipBinding.ensureInitialized();
  MessageListPage.debugEnableMarkReadOnScroll = false;

  late PerAccountStore store;
  late FakeApiConnection connection;
  late ComposeBoxState state;

  // Caution: when testing edit-message UI, this will often be stale;
  // read state.controller instead.
  late ComposeBoxController? controller;

  Future<void> prepareComposeBox(WidgetTester tester, {
    required Narrow narrow,
    User? selfUser,
    List<User> otherUsers = const [],
    List<ZulipStream>? streams,
    List<Subscription> subscriptions = const [],
    List<UserTopicItem>? userTopics,
    List<Message>? messages,
    bool foundOldest = true,
    bool? mandatoryTopics,
    RealmTopicsPolicy? realmTopicsPolicy,
    int? zulipFeatureLevel,
    int? maxTopicLength,
    bool skipPumpAndSettle = false,
  }) async {
    streams ??= subscriptions;

    if (narrow case ChannelNarrow(:var channelId) || TopicNarrow(:var channelId)) {
      final channel = streams.firstWhereOrNull((s) => s.streamId == channelId);
      assert(channel != null,
        'Add a channel with "streamId" the same as of $narrow.channelId to the store.');
      if (narrow is ChannelNarrow) {
        // By default, bypass the complexity where the topic input is autofocused
        // on an empty fetch, by making the fetch not empty. (In particular that
        // complexity includes a getChannelTopics fetch for topic autocomplete.)
        messages ??= [eg.streamMessage(stream: channel)];
      }
    }
    addTearDown(testBinding.reset);
    messages ??= [];
    selfUser ??= eg.selfUser;
    zulipFeatureLevel ??= eg.futureZulipFeatureLevel;
    final selfAccount = eg.account(user: selfUser);
    await testBinding.globalStore.add(selfAccount, eg.initialSnapshot(
      realmUsers: [selfUser, ...otherUsers],
      streams: streams,
      subscriptions: subscriptions,
      userTopics: userTopics,
      zulipFeatureLevel: zulipFeatureLevel,
      realmTopicsPolicy: realmTopicsPolicy,
      realmMandatoryTopics: mandatoryTopics,
      realmAllowMessageEditing: true,
      realmMessageContentEditLimitSeconds: null,
      maxTopicLength: maxTopicLength,
    ));

    store = await testBinding.globalStore.perAccount(selfAccount.id);

    connection = store.connection as FakeApiConnection;

    connection.prepare(json:
      eg.newestGetMessagesResult(foundOldest: foundOldest, messages: messages).toJson());
    if (narrow is ChannelNarrow && messages.isEmpty) {
      // The topic input will autofocus, triggering a getChannelTopics request.
      connection.prepare(json: GetChannelTopicsResult(topics: []).toJson());
    }
    await tester.pumpWidget(TestZulipApp(accountId: selfAccount.id,
      child: MessageListPage(initNarrow: narrow)));
    if (skipPumpAndSettle) {
      await tester.pump(); // global store loaded
      await tester.pump(); // per-account store loaded
    } else {
      await tester.pumpAndSettle();
      connection.takeRequests();
    }

    state = tester.state<ComposeBoxState>(find.byType(ComposeBox));
    controller = state.controller;
  }

  /// A [Finder] for the topic input.
  ///
  /// To enter some text, use [enterTopic].
  final topicInputFinder = find.byWidgetPredicate(
    (widget) => widget is TextField && widget.controller is ComposeTopicController);

  /// Set the topic input's text to [topic], using [WidgetTester.enterText].
  Future<void> enterTopic(WidgetTester tester, {
    required ChannelNarrow narrow,
    required String topic,
  }) async {
    connection.prepare(body:
      jsonEncode(GetChannelTopicsResult(topics: [eg.getChannelTopicsEntry()]).toJson()));
    await tester.enterText(topicInputFinder, topic);
    check(connection.takeRequests()).single
      ..method.equals('GET')
      ..url.path.equals('/api/v1/users/me/${narrow.channelId}/topics');
  }

  /// A [Finder] for the content input.
  ///
  /// To enter some text, use [enterContent].
  final contentInputFinder = find.byWidgetPredicate(
    (widget) => widget is TextField && widget.controller is ComposeContentController);

  /// Set the content input's text to [content], using [WidgetTester.enterText].
  ///
  /// This also pumps a frame, so that the button for sending the message
  /// (which the voice-message button replaces when there's no content)
  /// is there to be tapped.
  Future<void> enterContent(WidgetTester tester, String content) async {
    await tester.enterText(contentInputFinder, content);
    await tester.pump();
  }

  void checkContentInputValue(WidgetTester tester, String expected) {
    check(tester.widget<TextField>(contentInputFinder))
      .controller.isNotNull().value.text.equals(expected);
  }

  final sendButtonFinder = find.byIcon(ZulipIcons.send);

  Future<void> tapSendButton(WidgetTester tester) async {
    connection.prepare(json: SendMessageResult(id: 123).toJson());
    await tester.tap(sendButtonFinder);
    await tester.pump(Duration.zero);
  }

  group('auto focus', () {
    testWidgets('ChannelNarrow, non-empty fetch', (tester) async {
      final channel = eg.stream();
      await prepareComposeBox(tester,
        narrow: ChannelNarrow(channel.streamId),
        subscriptions: [eg.subscription(channel)],
        messages: [eg.streamMessage(stream: channel)]);
      check(controller).isA<StreamComposeBoxController>()
        ..topicFocusNode.hasFocus.isFalse()
        ..contentFocusNode.hasFocus.isFalse();
    });

    testWidgets('ChannelNarrow, empty fetch', (tester) async {
      final channel = eg.stream();
      await prepareComposeBox(tester,
        narrow: ChannelNarrow(channel.streamId),
        subscriptions: [eg.subscription(channel)],
        messages: []);
      check(controller).isA<StreamComposeBoxController>()
        .topicFocusNode.hasFocus.isTrue();
    });

    testWidgets('ChannelNarrow with emptyTopicOnly, empty fetch', (tester) async {
      // Regression test for: https://github.com/zulip/zulip-flutter/pull/1984#discussion_r2614979580
      final channel = eg.stream(topicsPolicy: .emptyTopicOnly);
      await prepareComposeBox(tester,
        narrow: ChannelNarrow(channel.streamId),
        subscriptions: [eg.subscription(channel)],
        messages: []);
      check(controller).isA<StreamComposeBoxController>()
        ..topicFocusNode.hasFocus.isFalse()
        ..contentFocusNode.hasFocus.isTrue();
    });

    testWidgets('ChannelNarrow, non-empty fetch, all muted, more unmuted history', (tester) async {
      final channel = eg.stream();
      await prepareComposeBox(tester,
        narrow: ChannelNarrow(channel.streamId),
        subscriptions: [eg.subscription(channel)],
        userTopics: [eg.userTopicItem(channel, 'topic', .muted)],
        messages: [eg.streamMessage(id: 100, stream: channel, topic: 'topic')],
        foundOldest: false,
        skipPumpAndSettle: true);

      check(controller).isA<StreamComposeBoxController>()
        ..topicFocusNode.hasFocus.isFalse()
        ..contentFocusNode.hasFocus.isFalse();

      connection.prepare(delay: Duration(milliseconds: 1),
        json: eg.olderGetMessagesResult(
          anchor: 100, foundOldest: true,
          messages: [eg.streamMessage(id: 99, stream: channel, topic: 'another')],
        ).toJson());
      await tester.pump(Duration.zero); // initial message fetch request
      check(controller).isA<StreamComposeBoxController>()
        ..topicFocusNode.hasFocus.isFalse()
        ..contentFocusNode.hasFocus.isFalse();

      await tester.pump(Duration(milliseconds: 1)); // older message fetch request
      check(controller).isA<StreamComposeBoxController>()
        ..topicFocusNode.hasFocus.isFalse()
        ..contentFocusNode.hasFocus.isFalse();
    });

    testWidgets('ChannelNarrow, non-empty fetch, all muted, remaining history muted', (tester) async {
      final channel = eg.stream();
      await prepareComposeBox(tester,
        narrow: ChannelNarrow(channel.streamId),
        subscriptions: [eg.subscription(channel)],
        userTopics: [eg.userTopicItem(channel, 'topic', .muted)],
        messages: [eg.streamMessage(id: 100, stream: channel, topic: 'topic')],
        foundOldest: false,
        skipPumpAndSettle: true);

      check(controller).isA<StreamComposeBoxController>()
        ..topicFocusNode.hasFocus.isFalse()
        ..contentFocusNode.hasFocus.isFalse();

      connection.prepare(delay: Duration(milliseconds: 1),
        json: eg.olderGetMessagesResult(
          anchor: 100, foundOldest: true,
          messages: [eg.streamMessage(id: 99, stream: channel, topic: 'topic')],
        ).toJson());
      await tester.pump(Duration.zero); // initial message fetch request
      check(controller).isA<StreamComposeBoxController>()
        ..topicFocusNode.hasFocus.isFalse()
        ..contentFocusNode.hasFocus.isFalse();

      // The topic input will autofocus, triggering a getChannelTopics request.
      connection.prepare(json: GetChannelTopicsResult(topics: []).toJson());
      await tester.pump(Duration(milliseconds: 1)); // older message fetch request
      check(controller).isA<StreamComposeBoxController>()
        ..topicFocusNode.hasFocus.isTrue()
        ..contentFocusNode.hasFocus.isFalse();
    });

    testWidgets('ChannelNarrow, non-empty fetch, then messages deleted', (tester) async {
      final channel = eg.stream();
      final message = eg.streamMessage(stream: channel);
      await prepareComposeBox(tester,
        narrow: ChannelNarrow(channel.streamId),
        subscriptions: [eg.subscription(channel)],
        messages: [message]);
      check(controller).isA<StreamComposeBoxController>()
        ..topicFocusNode.hasFocus.isFalse()
        ..contentFocusNode.hasFocus.isFalse();

      await store.handleEvent(eg.deleteMessageEvent([message]));
      await tester.pump();
      check(controller).isA<StreamComposeBoxController>()
        ..topicFocusNode.hasFocus.isFalse()
        ..contentFocusNode.hasFocus.isFalse();
    });

    testWidgets('TopicNarrow, non-empty fetch', (tester) async {
      final channel = eg.stream();
      await prepareComposeBox(tester,
        narrow: TopicNarrow(channel.streamId, eg.t('topic')),
        subscriptions: [eg.subscription(channel)],
        messages: [eg.streamMessage(stream: channel, topic: 'topic')]);
      check(controller).isNotNull().contentFocusNode.hasFocus.isFalse();
    });

    testWidgets('TopicNarrow, empty fetch', (tester) async {
      final channel = eg.stream();
      await prepareComposeBox(tester,
        narrow: TopicNarrow(channel.streamId, eg.t('topic')),
        subscriptions: [eg.subscription(channel)],
        messages: []);
      check(controller).isNotNull().contentFocusNode.hasFocus.isTrue();
    });

    testWidgets('DmNarrow, non-empty fetch', (tester) async {
      final user = eg.user();
      await prepareComposeBox(tester,
        selfUser: eg.selfUser,
        narrow: DmNarrow.withUser(user.userId, selfUserId: eg.selfUser.userId),
        messages: [eg.dmMessage(from: user, to: [eg.selfUser])]);
      check(controller).isNotNull().contentFocusNode.hasFocus.isFalse();
    });

    testWidgets('DmNarrow, empty fetch', (tester) async {
      final user = eg.user();
      await prepareComposeBox(tester,
        selfUser: eg.selfUser,
        otherUsers: [user],
        narrow: DmNarrow.withUser(user.userId, selfUserId: eg.selfUser.userId),
        messages: []);
      check(controller).isNotNull().contentFocusNode.hasFocus.isTrue();
    });
  });

  group('ComposeBoxTheme', () {
    test('lerp light to dark, no crash', () {
      final a = ComposeBoxTheme.light;
      final b = ComposeBoxTheme.dark;

      check(() => a.lerp(b, 0.5)).returnsNormally();
    });
  });

  group('ComposeContentController', () {
    group('insertPadded', () {
      // Like `parseMarkedText` in test/model/autocomplete_test.dart,
      //   but a bit different -- could maybe deduplicate some.
      TextEditingValue parseMarkedText(String markedText) {
        final textBuffer = StringBuffer();
        int? insertionPoint;
        int i = 0;
        for (final char in markedText.codeUnits) {
          if (char == 94 /* ^ */) {
            if (insertionPoint != null) {
              throw Exception('Test error: too many ^ in input');
            }
            insertionPoint = i;
            continue;
          }
          textBuffer.writeCharCode(char);
          i++;
        }
        if (insertionPoint == null) {
          throw Exception('Test error: expected ^ in input');
        }
        return TextEditingValue(text: textBuffer.toString(), selection: TextSelection.collapsed(offset: insertionPoint));
      }

      /// Test the given `insertPadded` call, in a convenient format.
      ///
      /// In valueBefore, represent the insertion point as "^".
      /// In expectedValue, represent the collapsed selection as "^".
      void testInsertPadded(String description, String valueBefore, String textToInsert, String expectedValue) {
        test(description, () {
          store = eg.store();
          final controller = ComposeContentController(store: store);
          controller.value = parseMarkedText(valueBefore);
          controller.insertPadded(textToInsert);
          check(controller.value).equals(parseMarkedText(expectedValue));
        });
      }

      // TODO(?) exercise the part of insertPadded that chooses the insertion
      //   point based on [TextEditingValue.selection], which may be collapsed,
      //   expanded, or null (what they call !TextSelection.isValid).

      testInsertPadded('empty; insert one line',
        '^', 'a\n',    'a\n\n^');
      testInsertPadded('empty; insert two lines',
        '^', 'a\nb\n', 'a\nb\n\n^');

      group('insert at end', () {
        testInsertPadded('one empty line; insert one line',
          '\n^',     'a\n',    '\na\n\n^');
        testInsertPadded('two empty lines; insert one line',
          '\n\n^',   'a\n',    '\n\na\n\n^');
        testInsertPadded('one line, incomplete; insert one line',
          'a^',      'b\n',    'a\n\nb\n\n^');
        testInsertPadded('one line, complete; insert one line',
          'a\n^',    'b\n',    'a\n\nb\n\n^');
        testInsertPadded('multiple lines, last is incomplete; insert one line',
          'a\nb^',   'c\n',    'a\nb\n\nc\n\n^');
        testInsertPadded('multiple lines, last is complete; insert one line',
          'a\nb\n^', 'c\n',    'a\nb\n\nc\n\n^');
        testInsertPadded('multiple lines, last is complete; insert two lines',
          'a\nb\n^', 'c\nd\n', 'a\nb\n\nc\nd\n\n^');
      });

      group('insert at start', () {
        testInsertPadded('one empty line; insert one line',
          '^\n',     'a\n',    'a\n\n^');
        testInsertPadded('two empty lines; insert one line',
          '^\n\n',   'a\n',    'a\n\n^\n');
        testInsertPadded('one line, incomplete; insert one line',
          '^a',      'b\n',    'b\n\n^a');
        testInsertPadded('one line, complete; insert one line',
          '^a\n',    'b\n',    'b\n\n^a\n');
        testInsertPadded('multiple lines, last is incomplete; insert one line',
          '^a\nb',   'c\n',    'c\n\n^a\nb');
        testInsertPadded('multiple lines, last is complete; insert one line',
          '^a\nb\n', 'c\n',    'c\n\n^a\nb\n');
        testInsertPadded('multiple lines, last is complete; insert two lines',
          '^a\nb\n', 'c\nd\n', 'c\nd\n\n^a\nb\n');
      });

      group('insert in middle', () {
        testInsertPadded('middle of line',
          'a^a\n',       'b\n', 'a\n\nb\n\n^a\n');
        testInsertPadded('start of non-empty line, after empty line',
          'b\n\n^a\n',   'c\n', 'b\n\nc\n\n^a\n');
        testInsertPadded('end of non-empty line, before non-empty line',
          'a^\nb\n',     'c\n', 'a\n\nc\n\n^b\n');
        testInsertPadded('start of non-empty line, after non-empty line',
          'a\n^b\n',     'c\n', 'a\n\nc\n\n^b\n');
        testInsertPadded('text start; one empty line; insertion point; one empty line',
          '\n^\n',       'a\n', '\na\n\n^');
        testInsertPadded('text start; one empty line; insertion point; two empty lines',
          '\n^\n\n',     'a\n', '\na\n\n^\n');
        testInsertPadded('text start; two empty lines; insertion point; one empty line',
          '\n\n^\n',     'a\n', '\n\na\n\n^');
        testInsertPadded('text start; two empty lines; insertion point; two empty lines',
          '\n\n^\n\n',   'a\n', '\n\na\n\n^\n');
      });
    });

    group('ContentValidationError.empty', () {
      late ComposeContentController controller;

      void checkCountsAsEmpty(String text, bool expected) {
        controller.value = TextEditingValue(text: text);
        expected
          ? check(controller).validationErrors.contains(ContentValidationError.empty)
          : check(controller).validationErrors.not((it) => it.contains(ContentValidationError.empty));
      }

      testWidgets('requireNotEmpty: true (default)', (tester) async {
        store = eg.store();
        controller = ComposeContentController(store: store);
        addTearDown(controller.dispose);
        checkCountsAsEmpty('', true);
        checkCountsAsEmpty(' ', true);
        checkCountsAsEmpty('a', false);
      });

      testWidgets('requireNotEmpty: false', (tester) async {
        store = eg.store();
        controller = ComposeContentController(store: store, requireNotEmpty: false);
        addTearDown(controller.dispose);
        checkCountsAsEmpty('', false);
        checkCountsAsEmpty(' ', false);
        checkCountsAsEmpty('a', false);
      });
    });
  });

  group('length validation', () {
    final channel = eg.stream();

    /// String where there are [n] Unicode code points,
    /// >[n] UTF-16 code units, and <[n] "characters" a.k.a. grapheme clusters.
    String makeStringWithCodePoints(int n) {
      assert(n >= 5);
      const graphemeCluster = '👨‍👩‍👦';
      assert(graphemeCluster.runes.length == 5);
      assert(graphemeCluster.length == 8);
      assert(graphemeCluster.characters.length == 1);

      final result =
        graphemeCluster * (n ~/ 5)
        + 'a' * (n % 5);
      assert(result.runes.length == n);

      return result;
    }

    group('content', () {
      Future<void> prepareWithContent(WidgetTester tester, String content) async {
        TypingNotifier.debugEnable = false;
        addTearDown(TypingNotifier.debugReset);
        MessageStoreImpl.debugOutboxEnable = false;
        addTearDown(MessageStoreImpl.debugReset);

        final narrow = ChannelNarrow(channel.streamId);
        await prepareComposeBox(tester, narrow: narrow, subscriptions: [eg.subscription(channel)]);
        await enterTopic(tester, narrow: narrow, topic: 'some topic');
        await enterContent(tester, content);
      }

      Future<void> checkErrorResponse(WidgetTester tester) async {
        await tester.tap(find.byWidget(checkErrorDialog(tester,
          expectedTitle: 'Message not sent',
          expectedMessage: 'Message length shouldn\'t be greater than 10000 characters.')));
      }

      testWidgets('too-long content is rejected', (tester) async {
        await prepareWithContent(tester,
          makeStringWithCodePoints(kMaxMessageLengthCodePoints + 1));
        await tapSendButton(tester);
        await checkErrorResponse(tester);
      });

      testWidgets('max-length content not rejected', (tester) async {
        await prepareWithContent(tester,
          makeStringWithCodePoints(kMaxMessageLengthCodePoints));
        await tapSendButton(tester);
        checkNoDialog(tester);
      });

      testWidgets('code points not counted unnecessarily', (tester) async {
        await prepareWithContent(tester, 'a' * kMaxMessageLengthCodePoints);
        check(controller!.content.debugLengthUnicodeCodePointsIfLong).isNull();
      });
    });

    group('topic', () {
      Future<void> prepareWithTopic(WidgetTester tester, String topic, {
        required int maxTopicLength,
      }) async {
        TypingNotifier.debugEnable = false;
        addTearDown(TypingNotifier.debugReset);
        MessageStoreImpl.debugOutboxEnable = false;
        addTearDown(MessageStoreImpl.debugReset);

        final narrow = ChannelNarrow(channel.streamId);
        await prepareComposeBox(tester, narrow: narrow, subscriptions: [eg.subscription(channel)],
          maxTopicLength: maxTopicLength);
        await enterTopic(tester, narrow: narrow, topic: topic);
        await enterContent(tester, 'some content');
      }

      Future<void> checkErrorResponse(WidgetTester tester, {required int maxTopicLength}) async {
        await tester.tap(find.byWidget(checkErrorDialog(tester,
          expectedTitle: 'Message not sent',
          expectedMessage: 'Topic length shouldn\'t be greater than $maxTopicLength ${maxTopicLength == 1 ? 'character' : 'characters'}.')));
      }

      testWidgets('too-long topic is rejected', (tester) async {
        await prepareWithTopic(tester, makeStringWithCodePoints(37 + 1),
          maxTopicLength: 37);
        await tapSendButton(tester);
        await checkErrorResponse(tester, maxTopicLength: 37);
      });

      testWidgets('max-length topic not rejected', (tester) async {
        await prepareWithTopic(tester, makeStringWithCodePoints(37),
          maxTopicLength: 37);
        await tapSendButton(tester);
        checkNoDialog(tester);
      });

      testWidgets('code points not counted unnecessarily', (tester) async {
        await prepareWithTopic(tester, 'a' * 37, maxTopicLength: 37);
        check((controller as StreamComposeBoxController)
          .topic.debugLengthUnicodeCodePointsIfLong).isNull();
      });
    });
  });

  group('ComposeBox hintText', () {
    final channel = eg.stream();

    Future<void> prepare(WidgetTester tester, {
      required Narrow narrow,
      RealmTopicsPolicy? realmTopicsPolicy,
      bool? mandatoryTopics,
      int? zulipFeatureLevel,
    }) async {
      await prepareComposeBox(tester,
        narrow: narrow,
        otherUsers: [eg.otherUser, eg.thirdUser],
        subscriptions: [eg.subscription(channel)],
        realmTopicsPolicy: realmTopicsPolicy,
        mandatoryTopics: mandatoryTopics,
        zulipFeatureLevel: zulipFeatureLevel);
    }

    /// This checks the input's configured hint text without regard to whether
    /// it's currently visible, as it won't be if the user has entered some text.
    ///
    /// If `topicHintText` is `null`, check that the topic input is not present.
    void checkComposeBoxHintTexts(WidgetTester tester, {
      String? topicHintText,
      required String contentHintText,
    }) {
      if (topicHintText != null) {
        check(tester.widget<TextField>(topicInputFinder))
          .decoration.isNotNull().hintText.equals(topicHintText);
      } else {
        check(topicInputFinder).findsNothing();
      }
      check(tester.widget<TextField>(contentInputFinder))
        .decoration.isNotNull().hintText.equals(contentHintText);
    }

    group('to ChannelNarrow, topics not mandatory', () {
      final narrow = ChannelNarrow(channel.streamId);

      testWidgets('with empty topic, topic input has focus', (tester) async {
        await prepare(tester, narrow: narrow, realmTopicsPolicy: .allowEmptyTopic);
        await enterTopic(tester, narrow: narrow, topic: '');
        await tester.pump();
        checkComposeBoxHintTexts(tester,
          topicHintText: 'Enter a topic '
                         '(skip for “${eg.defaultRealmEmptyTopicDisplayName}”)',
          contentHintText: 'Message #${channel.name}');
      });

      testWidgets('legacy: with empty topic, topic input has focus', (tester) async {
        await prepare(tester, narrow: narrow, mandatoryTopics: false,
          zulipFeatureLevel: 333); // TODO(server-10)
        await enterTopic(tester, narrow: narrow, topic: '');
        await tester.pump();
        checkComposeBoxHintTexts(tester,
          topicHintText: 'Enter a topic (skip for “(no topic)”)',
          contentHintText: 'Message #${channel.name}');
      });

      testWidgets('with non-empty but vacuous topic, topic input has focus', (tester) async {
        await prepare(tester, narrow: narrow, realmTopicsPolicy: .allowEmptyTopic);
        await enterTopic(tester, narrow: narrow,
          topic: eg.defaultRealmEmptyTopicDisplayName);
        await tester.pump();
        checkComposeBoxHintTexts(tester,
          topicHintText: 'Enter a topic '
                         '(skip for “${eg.defaultRealmEmptyTopicDisplayName}”)',
          contentHintText: 'Message #${channel.name}');
      });

      testWidgets('with empty topic, topic input has focus, then content input gains focus', (tester) async {
        await prepare(tester, narrow: narrow, realmTopicsPolicy: .allowEmptyTopic);
        await enterTopic(tester, narrow: narrow, topic: '');
        await tester.pump();
        checkComposeBoxHintTexts(tester,
          topicHintText: 'Enter a topic '
                         '(skip for “${eg.defaultRealmEmptyTopicDisplayName}”)',
          contentHintText: 'Message #${channel.name}');

        await enterContent(tester, '');
        await tester.pump();
        checkComposeBoxHintTexts(tester,
          topicHintText: eg.defaultRealmEmptyTopicDisplayName,
          contentHintText: 'Message #${channel.name} > '
                           '${eg.defaultRealmEmptyTopicDisplayName}');
      });

      testWidgets('with empty topic, topic input has focus, then loses it', (tester) async {
        await prepare(tester, narrow: narrow, realmTopicsPolicy: .allowEmptyTopic);
        await enterTopic(tester, narrow: narrow, topic: '');
        await tester.pump();
        checkComposeBoxHintTexts(tester,
          topicHintText: 'Enter a topic '
                         '(skip for “${eg.defaultRealmEmptyTopicDisplayName}”)',
          contentHintText: 'Message #${channel.name}');

        FocusManager.instance.primaryFocus!.unfocus();
        await tester.pump();
        checkComposeBoxHintTexts(tester,
          topicHintText: 'Topic',
          contentHintText: 'Message #${channel.name}');
      });

      testWidgets('with empty topic, content input has focus', (tester) async {
        await prepare(tester, narrow: narrow, realmTopicsPolicy: .allowEmptyTopic);
        await enterContent(tester, '');
        await tester.pump();
        checkComposeBoxHintTexts(tester,
          topicHintText: eg.defaultRealmEmptyTopicDisplayName,
          contentHintText: 'Message #${channel.name} > '
                           '${eg.defaultRealmEmptyTopicDisplayName}');
        check(tester.widget<TextField>(topicInputFinder)).decoration.isNotNull()
          .hintStyle.isNotNull().fontStyle.equals(FontStyle.italic);
      });

      testWidgets('legacy: with empty topic, content input has focus', (tester) async {
        await prepare(tester, narrow: narrow, mandatoryTopics: false,
          zulipFeatureLevel: 333);
        await enterContent(tester, '');
        await tester.pump();
        checkComposeBoxHintTexts(tester,
          topicHintText: '(no topic)',
          contentHintText: 'Message #${channel.name} > (no topic)');
        check(tester.widget<TextField>(topicInputFinder)).decoration.isNotNull()
          .hintStyle.isNotNull().fontStyle.isNull();
      });

      testWidgets('with empty topic, content input has focus, then topic input gains focus', (tester) async {
        await prepare(tester, narrow: narrow, realmTopicsPolicy: .allowEmptyTopic);
        await enterContent(tester, '');
        await tester.pump();
        checkComposeBoxHintTexts(tester,
          topicHintText: eg.defaultRealmEmptyTopicDisplayName,
          contentHintText: 'Message #${channel.name} > '
                           '${eg.defaultRealmEmptyTopicDisplayName}');

        await enterTopic(tester, narrow: narrow, topic: '');
        await tester.pump();
        checkComposeBoxHintTexts(tester,
          topicHintText: 'Enter a topic '
                         '(skip for “${eg.defaultRealmEmptyTopicDisplayName}”)',
          contentHintText: 'Message #${channel.name}');
      });

      testWidgets('with empty topic, content input has focus, then loses it', (tester) async {
        await prepare(tester, narrow: narrow, realmTopicsPolicy: .allowEmptyTopic);
        await enterContent(tester, '');
        await tester.pump();
        checkComposeBoxHintTexts(tester,
          topicHintText: eg.defaultRealmEmptyTopicDisplayName,
          contentHintText: 'Message #${channel.name} > '
                           '${eg.defaultRealmEmptyTopicDisplayName}');

        FocusManager.instance.primaryFocus!.unfocus();
        await tester.pump();
        checkComposeBoxHintTexts(tester,
          topicHintText: eg.defaultRealmEmptyTopicDisplayName,
          contentHintText: 'Message #${channel.name} > '
                           '${eg.defaultRealmEmptyTopicDisplayName}');
      });

      testWidgets('with non-empty topic', (tester) async {
        await prepare(tester, narrow: narrow, realmTopicsPolicy: .allowEmptyTopic);
        await enterTopic(tester, narrow: narrow, topic: 'new topic');
        await tester.pump();
        checkComposeBoxHintTexts(tester,
          topicHintText: 'Enter a topic '
                         '(skip for “${eg.defaultRealmEmptyTopicDisplayName}”)',
          contentHintText: 'Message #${channel.name} > new topic');
      });
    });

    group('to ChannelNarrow, mandatory topics', () {
      final narrow = ChannelNarrow(channel.streamId);

      testWidgets('with empty topic', (tester) async {
        await prepare(tester, narrow: narrow, realmTopicsPolicy: .disableEmptyTopic);
        checkComposeBoxHintTexts(tester,
          topicHintText: 'Topic',
          contentHintText: 'Message #${channel.name}');
      });

      testWidgets('legacy: with empty topic', (tester) async {
        await prepare(tester, narrow: narrow, mandatoryTopics: true,
          zulipFeatureLevel: 333); // TODO(server-10)
        checkComposeBoxHintTexts(tester,
          topicHintText: 'Topic',
          contentHintText: 'Message #${channel.name}');
      });

      group('with non-empty but vacuous topics', () {
        testWidgets('realm_empty_topic_display_name', (tester) async {
          await prepare(tester, narrow: narrow, realmTopicsPolicy: .disableEmptyTopic);
          await enterTopic(tester, narrow: narrow,
            topic: eg.defaultRealmEmptyTopicDisplayName);
          await tester.pump();
          checkComposeBoxHintTexts(tester,
            topicHintText: 'Topic',
            contentHintText: 'Message #${channel.name}');
        });

        testWidgets('"(no topic)"', (tester) async {
          await prepare(tester, narrow: narrow, realmTopicsPolicy: .disableEmptyTopic);
          await enterTopic(tester, narrow: narrow,
            topic: '(no topic)');
          await tester.pump();
          checkComposeBoxHintTexts(tester,
            topicHintText: 'Topic',
            contentHintText: 'Message #${channel.name}');
        });
      });

      testWidgets('with non-empty topic', (tester) async {
        await prepare(tester, narrow: narrow, realmTopicsPolicy: .disableEmptyTopic);
        await enterTopic(tester, narrow: narrow, topic: 'new topic');
        await tester.pump();
        checkComposeBoxHintTexts(tester,
          topicHintText: 'Topic',
          contentHintText: 'Message #${channel.name} > new topic');
      });
    });

    testWidgets('to ChannelNarrow, empty topic only', (tester) async {
      final channel = eg.stream(topicsPolicy: .emptyTopicOnly);
      await prepareComposeBox(tester,
        narrow: ChannelNarrow(channel.streamId),
        subscriptions: [eg.subscription(channel)]);
      checkComposeBoxHintTexts(tester,
        topicHintText: eg.defaultRealmEmptyTopicDisplayName,
        contentHintText: 'Message #${channel.name} > '
                         '${eg.defaultRealmEmptyTopicDisplayName}');
      check(tester.widget<TextField>(topicInputFinder)).decoration.isNotNull()
        .hintStyle.isNotNull().fontStyle.equals(FontStyle.italic);
    });

    group('to TopicNarrow', () {
      testWidgets('with non-empty topic', (tester) async {
        await prepare(tester,
          narrow: TopicNarrow(channel.streamId, TopicName('topic')));
        checkComposeBoxHintTexts(tester,
          contentHintText: 'Message #${channel.name} > topic');
      });

      testWidgets('with empty topic', (tester) async {
        await prepare(tester,
          narrow: TopicNarrow(channel.streamId, TopicName('')));
        checkComposeBoxHintTexts(tester, contentHintText:
          'Message #${channel.name} > ${eg.defaultRealmEmptyTopicDisplayName}');
      });
    });

    testWidgets('to DmNarrow with self', (tester) async {
      await prepare(tester, narrow: DmNarrow.withUser(
        eg.selfUser.userId, selfUserId: eg.selfUser.userId));
      checkComposeBoxHintTexts(tester,
        contentHintText: 'Write yourself a note');
    });

    testWidgets('to 1:1 DmNarrow', (tester) async {
      await prepare(tester, narrow: DmNarrow.withUser(
        eg.otherUser.userId, selfUserId: eg.selfUser.userId));
      checkComposeBoxHintTexts(tester,
        contentHintText: 'Message @${eg.otherUser.fullName}');
    });

    testWidgets('to group DmNarrow', (tester) async {
      await prepare(tester, narrow: DmNarrow.withOtherUsers(
        [eg.otherUser.userId, eg.thirdUser.userId],
        selfUserId: eg.selfUser.userId));
      checkComposeBoxHintTexts(tester,
        contentHintText: 'Message group');
    });
  });

  group('topic input', () {
    testWidgets('disable/enable on emptyTopicOnly policy changes', (tester) async {
      final channel = eg.stream(topicsPolicy: .allowEmptyTopic);

      Future<void> changePolicy(ChannelTopicsPolicy value) async {
        await store.handleEvent(eg.channelUpdateEvent(store.streams[channel.streamId]!,
          property: ChannelPropertyName.topicsPolicy, value: value));
        await tester.pump();
      }

      await prepareComposeBox(tester,
        narrow: ChannelNarrow(channel.streamId),
        subscriptions: [eg.subscription(channel)]);
      check(tester.widget<TextField>(topicInputFinder)).enabled.equals(true);

      // Toggling [TextField.enabled] changes [FocusNode.canRequestFocus],
      // which notifies focus listeners without an actual focus change;
      // the policy changes below cover handling that.
      await changePolicy(ChannelTopicsPolicy.emptyTopicOnly);
      check(tester.widget<TextField>(topicInputFinder)).enabled.equals(false);

      await changePolicy(ChannelTopicsPolicy.allowEmptyTopic);
      check(tester.widget<TextField>(topicInputFinder)).enabled.equals(true);
    });

    testWidgets('clear topic input on policy change to emptyTopicOnly', (tester) async {
      final channel = eg.stream(topicsPolicy: .allowEmptyTopic);
      final narrow = ChannelNarrow(channel.streamId);
      await prepareComposeBox(tester,
        narrow: narrow,
        subscriptions: [eg.subscription(channel)]);
      await enterTopic(tester, narrow: narrow, topic: 'some topic');
      check(state).controller.isA<StreamComposeBoxController>()
        .topic.text.equals('some topic');

      await store.handleEvent(eg.channelUpdateEvent(store.streams[channel.streamId]!,
        property: ChannelPropertyName.topicsPolicy,
        value: ChannelTopicsPolicy.emptyTopicOnly));
      await tester.pump(Duration.zero);
      check(state).controller.isA<StreamComposeBoxController>()
        .topic.text.equals('');
    });
  });

  group('ComposeBox textCapitalization', () {
    void checkComposeBoxTextFields(WidgetTester tester, {
      required bool expectTopicTextField,
    }) {
      if (expectTopicTextField) {
        final topicController = (controller as StreamComposeBoxController).topic;
        final topicTextField = tester.widgetList<TextField>(find.byWidgetPredicate(
          (widget) => widget is TextField && widget.controller == topicController
        )).singleOrNull;
        check(topicTextField).isNotNull()
          .textCapitalization.equals(TextCapitalization.none);
      } else {
        check(controller).isA<FixedDestinationComposeBoxController>();
        check(find.byType(TextField)).findsOne(); // just content input, no topic
      }

      final contentTextField = tester.widget<TextField>(find.byWidgetPredicate(
        (widget) => widget is TextField
          && widget.controller == controller!.content));
      check(contentTextField)
        .textCapitalization.equals(TextCapitalization.sentences);
    }

    testWidgets('_StreamComposeBox', (tester) async {
      final channel = eg.stream();
      await prepareComposeBox(tester,
        narrow: ChannelNarrow(channel.streamId), subscriptions: [eg.subscription(channel)]);
      checkComposeBoxTextFields(tester, expectTopicTextField: true);
    });

    testWidgets('_FixedDestinationComposeBox', (tester) async {
      final channel = eg.stream();
      await prepareComposeBox(tester,
        narrow: eg.topicNarrow(channel.streamId, 'topic'), subscriptions: [eg.subscription(channel)]);
      checkComposeBoxTextFields(tester, expectTopicTextField: false);
    });
  });

  group('ComposeBox typing notices', () {
    final channel = eg.stream();
    final narrow = eg.topicNarrow(channel.streamId, 'some topic');

    void checkTypingRequest(TypingOp op, SendableNarrow narrow) =>
      checkSetTypingStatusRequests(connection.takeRequests(), [(op, narrow)]);

    Future<void> checkStartTyping(WidgetTester tester, SendableNarrow narrow) async {
      connection.prepare(json: {});
      await enterContent(tester, 'hello world');
      checkTypingRequest(TypingOp.start, narrow);
    }

    testWidgets('smoke TopicNarrow', (tester) async {
      await prepareComposeBox(tester,
        narrow: narrow, subscriptions: [eg.subscription(channel)]);

      await checkStartTyping(tester, narrow);

      connection.prepare(json: {});
      await tester.pump(store.serverTypingStoppedWaitPeriod);
      checkTypingRequest(TypingOp.stop, narrow);
    });

    testWidgets('smoke DmNarrow', (tester) async {
      final narrow = DmNarrow.withUsers(
        [eg.otherUser.userId], selfUserId: eg.selfUser.userId);
      await prepareComposeBox(tester, narrow: narrow, otherUsers: [eg.otherUser]);

      await checkStartTyping(tester, narrow);

      connection.prepare(json: {});
      await tester.pump(store.serverTypingStoppedWaitPeriod);
      checkTypingRequest(TypingOp.stop, narrow);
    });

    testWidgets('smoke ChannelNarrow', (tester) async {
      final narrow = ChannelNarrow(channel.streamId);
      final destinationNarrow = eg.topicNarrow(narrow.channelId, 'test topic');
      await prepareComposeBox(tester,
        narrow: narrow, subscriptions: [eg.subscription(channel)]);
      await enterTopic(tester, narrow: narrow, topic: 'test topic');

      await checkStartTyping(tester, destinationNarrow);

      connection.prepare(json: {});
      await tester.pump(store.serverTypingStoppedWaitPeriod);
      checkTypingRequest(TypingOp.stop, destinationNarrow);
    });

    testWidgets('clearing text sends a "typing stopped" notice', (tester) async {
      await prepareComposeBox(tester,
        narrow: narrow, subscriptions: [eg.subscription(channel)]);

      await checkStartTyping(tester, narrow);

      connection.prepare(json: {});
      await enterContent(tester, '');
      checkTypingRequest(TypingOp.stop, narrow);
    });

    testWidgets('hitting send button sends a "typing stopped" notice', (tester) async {
      MessageStoreImpl.debugOutboxEnable = false;
      addTearDown(MessageStoreImpl.debugReset);
      await prepareComposeBox(tester,
        narrow: narrow, subscriptions: [eg.subscription(channel)]);

      await checkStartTyping(tester, narrow);

      connection.prepare(json: {});
      connection.prepare(json: SendMessageResult(id: 123).toJson());
      await tester.tap(sendButtonFinder);
      await tester.pump(Duration.zero);
      final requests = connection.takeRequests();
      checkSetTypingStatusRequests([requests.first], [(TypingOp.stop, narrow)]);
      check(requests).length.equals(2);
    });

    Future<void> prepareComposeBoxWithNavigation(WidgetTester tester) async {
      addTearDown(testBinding.reset);
      final selfUser = eg.selfUser;
      final selfAccount = eg.account(user: selfUser);
      await testBinding.globalStore.add(selfAccount, eg.initialSnapshot());

      store = await testBinding.globalStore.perAccount(selfAccount.id);
      await store.addUser(selfUser);
      await store.addStream(channel);
      connection = store.connection as FakeApiConnection;

      await tester.pumpWidget(const ZulipApp());
      await tester.pump();
      final navigator = await ZulipApp.navigator;
      unawaited(navigator.push(MaterialAccountWidgetRoute(
        accountId: selfAccount.id, page: ComposeBox(narrow: narrow))));
      await tester.pumpAndSettle();
    }

    testWidgets('navigating away sends a "typing stopped" notice', (tester) async {
      await prepareComposeBoxWithNavigation(tester);

      await checkStartTyping(tester, narrow);

      connection.prepare(json: {});
      (await ZulipApp.navigator).pop();
      await tester.pump(Duration.zero);
      checkTypingRequest(TypingOp.stop, narrow);
    });

    testWidgets('for content input, unfocusing sends a "typing stopped" notice', (tester) async {
      final narrow = ChannelNarrow(channel.streamId);
      final destinationNarrow = eg.topicNarrow(narrow.channelId, 'test topic');
      await prepareComposeBox(tester,
        narrow: narrow, subscriptions: [eg.subscription(channel)]);
      await enterTopic(tester, narrow: narrow, topic: 'test topic');

      await checkStartTyping(tester, destinationNarrow);

      connection.prepare(json: {});
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pump(Duration.zero);
      checkTypingRequest(TypingOp.stop, destinationNarrow);
    });

    testWidgets('selection change sends a "typing started" notice', (tester) async {
      await prepareComposeBox(tester,
        narrow: narrow, subscriptions: [eg.subscription(channel)]);

      await checkStartTyping(tester, narrow);

      connection.prepare(json: {});
      await tester.pump(store.serverTypingStoppedWaitPeriod);
      checkTypingRequest(TypingOp.stop, narrow);

      connection.prepare(json: {});
      controller!.content.selection =
        const TextSelection(baseOffset: 0, extentOffset: 2);
      checkTypingRequest(TypingOp.start, narrow);

      // Ensures that a "typing stopped" notice is sent when the test ends.
      connection.prepare(json: {});
      await tester.pump(store.serverTypingStoppedWaitPeriod);
      checkTypingRequest(TypingOp.stop, narrow);
    });

    testWidgets('unfocusing app sends a "typing stopped" notice', (tester) async {
      await prepareComposeBox(tester,
        narrow: narrow, subscriptions: [eg.subscription(channel)]);

      await checkStartTyping(tester, narrow);

      connection.prepare(json: {});
      // While this state lives on [ServicesBinding], testWidgets resets it
      // for us when the test ends so we don't have to:
      //   https://github.com/flutter/flutter/blob/c78c166e3ecf963ca29ed503e710fd3c71eda5c9/packages/flutter_test/lib/src/binding.dart#L1189
      // On iOS and Android, a transition to [hidden] is synthesized before
      // transitioning into [paused].
      WidgetsBinding.instance.handleAppLifecycleStateChanged(
        AppLifecycleState.hidden);
      await tester.pump(Duration.zero);
      checkTypingRequest(TypingOp.stop, narrow);

      WidgetsBinding.instance.handleAppLifecycleStateChanged(
        AppLifecycleState.paused);
      await tester.pump(Duration.zero);
      check(connection.lastRequest).isNull();
    });
  });

  group('message-send request response', () {
    Future<void> setupAndTapSend(WidgetTester tester, {
      required void Function(int messageId) prepareResponse,
    }) async {
      TypingNotifier.debugEnable = false;
      addTearDown(TypingNotifier.debugReset);
      MessageStoreImpl.debugOutboxEnable = false;
      addTearDown(MessageStoreImpl.debugReset);

      final zulipLocalizations = GlobalLocalizations.zulipLocalizations;
      await prepareComposeBox(tester,
        narrow: eg.topicNarrow(123, 'some topic'),
        subscriptions: [eg.subscription(eg.stream(streamId: 123))]);

      await enterContent(tester, 'hello world');

      prepareResponse(456);
      await tester.tap(find.byTooltip(zulipLocalizations.composeBoxSendTooltip));
      await tester.pump(Duration.zero);

      check(connection.lastRequest).isA<http.Request>()
        ..method.equals('POST')
        ..url.path.equals('/api/v1/messages')
        ..bodyFields.deepEquals({
            'type': 'channel',
            'to': '123',
            'topic': 'some topic',
            'content': 'hello world',
            'read_by_sender': 'true',
          });
    }

    testWidgets('success', (tester) async {
      await setupAndTapSend(tester, prepareResponse: (int messageId) {
        connection.prepare(json: SendMessageResult(id: messageId).toJson());
      });
      checkNoDialog(tester);
    });

    testWidgets('ZulipApiException', (tester) async {
      await setupAndTapSend(tester, prepareResponse: (message) {
        connection.prepare(apiException: eg.apiBadRequest(
          message: 'You do not have permission to initiate direct message conversations.'));
      });
      final zulipLocalizations = GlobalLocalizations.zulipLocalizations;
      await tester.tap(find.byWidget(checkErrorDialog(tester,
        expectedTitle: zulipLocalizations.errorMessageNotSent,
        expectedMessage: zulipLocalizations.errorServerMessage(
          'You do not have permission to initiate direct message conversations.'),
      )));
    });

    testWidgets('if channel is unsubscribed, refresh on message-send success', (tester) async {
      // Regression test for the "first buggy behavior"
      // in https://github.com/zulip/zulip-flutter/issues/1798 .
      TypingNotifier.debugEnable = false;
      addTearDown(TypingNotifier.debugReset);
      assert(MessageStoreImpl.debugOutboxEnable);

      final channel = eg.stream();
      final narrow = eg.topicNarrow(channel.streamId, 'some topic');
      final messages = [eg.streamMessage(stream: channel, topic: 'some topic')];
      final zulipLocalizations = GlobalLocalizations.zulipLocalizations;
      await prepareComposeBox(tester,
        narrow: narrow,
        streams: [channel],
        messages: messages);
      assert(store.subscriptions[channel.streamId] == null);

      await enterContent(tester, 'hello world');

      connection.prepare(
        json: SendMessageResult(id: 456).toJson(), delay: Duration(seconds: 1));
      await tester.tap(find.byTooltip(zulipLocalizations.composeBoxSendTooltip));
      await tester.pump(Duration(milliseconds: 500));
      check(connection.takeRequests()).single.isA<http.Request>()
        ..method.equals('POST')
        ..url.path.equals('/api/v1/messages');

      final newMessage = eg.streamMessage(
        stream: channel, topic: 'some topic',
        content: '<p>hello world</p>');
      connection.prepare(json: eg.newestGetMessagesResult(
        foundOldest: true, messages: [...messages, newMessage]).toJson());
      await tester.pump(Duration(milliseconds: 500));
      check(connection.lastRequest).isA<http.Request>()
        ..method.equals('GET')
        ..url.path.equals('/api/v1/messages')
        ..url.queryParameters.deepEquals({
          'narrow': jsonEncode(resolveApiNarrowForServer(
            narrow.apiEncode(), connection.zulipFeatureLevel!)),
          'anchor': 'newest',
          'num_before': '100',
          'num_after': '100',
          'allow_empty_topic_name': 'true',
        });
      check(find.descendant(
        of: find.byType(MessageWithPossibleSender),
        matching: find.text('hello world'))
      ).findsOne();
      // Regression coverage for the "third buggy behavior"
      // in https://github.com/zulip/zulip-flutter/issues/1798 .
      check(find.byType(OutboxMessageWithPossibleSender)).findsNothing();
    });
  });

  group('voice messages', () {
    final channel = eg.stream();
    final micButton = find.byIcon(Icons.mic);
    final uploadUrl = '/user_uploads/1/4e/m2A3MSqFnWRLUf9SaPzQ0Up_/voice-message.m4a';

    Future<void> prepare(WidgetTester tester, {
      Narrow? narrow,
      int? zulipFeatureLevel,
      RealmTopicsPolicy? realmTopicsPolicy,
    }) async {
      TypingNotifier.debugEnable = false;
      addTearDown(TypingNotifier.debugReset);
      MessageStoreImpl.debugOutboxEnable = false;
      addTearDown(MessageStoreImpl.debugReset);
      await prepareComposeBox(tester,
        narrow: narrow ?? TopicNarrow(channel.streamId, eg.t('some topic')),
        subscriptions: [eg.subscription(channel)],
        zulipFeatureLevel: zulipFeatureLevel,
        realmTopicsPolicy: realmTopicsPolicy);
    }

    /// Press and hold the mic button.
    Future<TestGesture> pressMic(WidgetTester tester) async {
      final gesture = await tester.startGesture(tester.getCenter(micButton));
      await tester.pump();
      return gesture;
    }

    void prepareUploadAndSend() {
      connection.prepare(json: UploadFileResult(url: uploadUrl).toJson());
      connection.prepare(json: SendMessageResult(id: 123).toJson());
    }

    final filenameRegexp = RegExp(r'^voice-message-\d{4}-\d\d-\d\d-\d\d-\d\d-\d\d\.m4a$');

    testWidgets('mic button when there is nothing to send, send button otherwise', (tester) async {
      await prepare(tester);
      check(micButton).findsOne();
      check(sendButtonFinder).findsNothing();

      await enterContent(tester, 'hello');
      check(micButton).findsNothing();
      check(sendButtonFinder).findsOne();

      await enterContent(tester, '  \n');
      check(micButton).findsOne();
      check(sendButtonFinder).findsNothing();
    });

    testWidgets('hold, release: uploads the recording and sends it', (tester) async {
      await prepare(tester);
      prepareUploadAndSend();

      final gesture = await pressMic(tester);
      final recorder = testBinding.audioRecorders.single;
      check(recorder.isRecording).isTrue();
      tester.widget(find.text('Slide to cancel'));
      tester.widget(find.text('0:00'));
      // The attach buttons make way for the status.
      check(find.byIcon(ZulipIcons.attach_file)).findsNothing();

      await tester.pump(const Duration(seconds: 3));
      tester.widget(find.text('0:03'));

      await gesture.up();
      await tester.pump(Duration.zero);
      check(recorder.wasStopped).isTrue();
      await tester.pump(Duration.zero);

      final [uploadRequest, sendRequest] = connection.takeRequests();
      check(uploadRequest).isA<http.MultipartRequest>()
        ..method.equals('POST')
        ..url.path.equals('/api/v1/user_uploads')
        ..files.single.which((it) => it
          ..field.equals('file')
          ..length.equals(1000)
          ..filename.which((it) => it.isNotNull().matchesPattern(filenameRegexp))
          ..contentType.asString.equals('audio/mp4'));

      final filename = (uploadRequest as http.MultipartRequest).files.single.filename!;
      check(sendRequest).isA<http.Request>()
        ..method.equals('POST')
        ..url.path.equals('/api/v1/messages')
        ..bodyFields.deepEquals({
            'type': 'channel',
            'to': '${channel.streamId}',
            'topic': 'some topic',
            'content': '![$filename]($uploadUrl)',
            'read_by_sender': 'true',
          });

      check(recorder.isDisposed).isTrue();
      check(micButton).findsOne();
      check(find.byIcon(ZulipIcons.attach_file)).findsOne();
      check(controller!.content.text).isEmpty();
    });

    testWidgets('while sending, shows progress', (tester) async {
      await prepare(tester);
      connection.prepare(delay: const Duration(seconds: 5),
        json: UploadFileResult(url: uploadUrl).toJson());
      connection.prepare(json: SendMessageResult(id: 123).toJson());

      final gesture = await pressMic(tester);
      await tester.pump(const Duration(seconds: 2));
      await gesture.up();
      await tester.pump(const Duration(seconds: 1));
      tester.widget(find.text('Sending voice message…'));
      check(find.byIcon(ZulipIcons.attach_file)).findsNothing();

      await tester.pump(const Duration(seconds: 5));
      check(find.text('Sending voice message…')).findsNothing();
      check(find.byIcon(ZulipIcons.attach_file)).findsOne();
    });

    testWidgets('direct message destination', (tester) async {
      final otherUser = eg.otherUser;
      await prepareComposeBox(tester,
        narrow: DmNarrow.withUser(otherUser.userId, selfUserId: eg.selfUser.userId),
        otherUsers: [otherUser]);
      TypingNotifier.debugEnable = false;
      addTearDown(TypingNotifier.debugReset);
      MessageStoreImpl.debugOutboxEnable = false;
      addTearDown(MessageStoreImpl.debugReset);
      prepareUploadAndSend();

      final gesture = await pressMic(tester);
      await tester.pump(const Duration(seconds: 2));
      await gesture.up();
      await tester.pump(Duration.zero);
      await tester.pump(Duration.zero);

      check(connection.lastRequest).isA<http.Request>()
        ..url.path.equals('/api/v1/messages')
        ..bodyFields['type'].equals('direct')
        ..bodyFields['to'].equals(jsonEncode(
          [eg.selfUser.userId, otherUser.userId]..sort()));
    });

    testWidgets('older server: sends a link, not an audio player', (tester) async {
      await prepare(tester, zulipFeatureLevel: 404);
      prepareUploadAndSend();

      final gesture = await pressMic(tester);
      await tester.pump(const Duration(seconds: 2));
      await gesture.up();
      await tester.pump(Duration.zero);
      await tester.pump(Duration.zero);

      check((connection.lastRequest as http.Request).bodyFields['content'])
        .isNotNull().matchesPattern(
          RegExp(r'^\[voice-message-[\d-]+\.m4a\]\(' + RegExp.escape(uploadUrl) + r'\)$'));
    });

    testWidgets('slide to cancel', (tester) async {
      await prepare(tester);

      final gesture = await pressMic(tester);
      await tester.pump(const Duration(seconds: 2));
      final recorder = testBinding.audioRecorders.single;

      await gesture.moveBy(const Offset(-40, 0));
      await tester.pump();
      tester.widget(find.text('Slide to cancel'));

      await gesture.moveBy(const Offset(-80, 0));
      await tester.pump();
      tester.widget(find.text('Release to cancel'));

      // Sliding back un-arms the cancel.
      await gesture.moveBy(const Offset(100, 0));
      await tester.pump();
      tester.widget(find.text('Slide to cancel'));

      await gesture.moveBy(const Offset(-100, 0));
      await tester.pump();
      await gesture.up();
      await tester.pump(Duration.zero);

      check(recorder.wasCanceled).isTrue();
      check(recorder.wasStopped).isFalse();
      check(recorder.isDisposed).isTrue();
      check(connection.takeRequests()).isEmpty();
      checkNoDialog(tester);
      check(find.byIcon(ZulipIcons.attach_file)).findsOne();
    });

    testWidgets('pointer canceled: discards the recording', (tester) async {
      await prepare(tester);
      final gesture = await pressMic(tester);
      await tester.pump(const Duration(seconds: 2));

      await gesture.cancel();
      await tester.pump(Duration.zero);

      check(testBinding.audioRecorders.single.wasCanceled).isTrue();
      check(connection.takeRequests()).isEmpty();
    });

    testWidgets('too short: no recording, with a hint', (tester) async {
      final reportedErrors = <String?>[];
      reportErrorToUserBriefly = (message, {details}) => reportedErrors.add(message);
      addTearDown(() => reportErrorToUserBriefly = defaultReportErrorToUserBriefly);
      await prepare(tester);

      final gesture = await pressMic(tester);
      await tester.pump(const Duration(milliseconds: 300));
      await gesture.up();
      await tester.pump(Duration.zero);

      check(testBinding.audioRecorders.single.wasStopped).isFalse();
      check(connection.takeRequests()).isEmpty();
      check(reportedErrors).deepEquals([
        'Hold the button to record a voice message. Release to send it.']);
    });

    testWidgets('permission denied: offers to open settings', (tester) async {
      await prepare(tester);
      testBinding.audioRecordingPermissionGranted = false;

      final gesture = await pressMic(tester);
      await gesture.up();
      await tester.pump(Duration.zero);

      final zulipLocalizations = GlobalLocalizations.zulipLocalizations;
      checkSuggestedActionDialog(tester,
        expectedTitle: zulipLocalizations.permissionsNeededTitle,
        expectedMessage: zulipLocalizations.permissionsDeniedMicrophoneAccess,
        expectedActionButtonText: zulipLocalizations.permissionsNeededOpenSettings);
      check(testBinding.audioRecorders.single.isRecording).isFalse();
      check(connection.takeRequests()).isEmpty();
    });

    testWidgets('released while the permission request is showing', (tester) async {
      await prepare(tester);
      final permission = Completer<bool>();
      testBinding.audioRecordingPermissionFuture = permission.future;

      final gesture = await pressMic(tester);
      await gesture.up();
      await tester.pump();
      permission.complete(true);
      await tester.pump();

      final recorder = testBinding.audioRecorders.single;
      check(recorder.isRecording).isFalse();
      check(recorder.wasStopped).isFalse();
      check(connection.takeRequests()).isEmpty();
      checkNoDialog(tester);
      check(find.byIcon(ZulipIcons.attach_file)).findsOne();
    });

    testWidgets('recorder fails to start: error dialog', (tester) async {
      await prepare(tester);
      testBinding.audioRecordingStartException = Exception('no microphone');

      final gesture = await pressMic(tester);
      await gesture.up();
      await tester.pump(Duration.zero);

      checkErrorDialog(tester,
        expectedTitle: 'Error',
        expectedMessage: 'Exception: no microphone');
      check(find.byIcon(ZulipIcons.attach_file)).findsOne();
    });

    testWidgets('recorder fails to stop: error dialog, nothing sent', (tester) async {
      await prepare(tester);

      final gesture = await pressMic(tester);
      await tester.pump(const Duration(seconds: 3));
      testBinding.audioRecordingStopException = Exception('stop failed');
      await gesture.up();
      await tester.pump(Duration.zero);

      checkErrorDialog(tester,
        expectedTitle: 'Error',
        expectedMessage: 'Exception: stop failed');
      check(connection.takeRequests()).isEmpty();
      check(testBinding.audioRecorders.single.isDisposed).isTrue();
      check(find.byIcon(ZulipIcons.attach_file)).findsOne();
    });

    testWidgets('topic required but empty: error dialog, nothing recorded', (tester) async {
      await prepare(tester,
        narrow: ChannelNarrow(channel.streamId),
        realmTopicsPolicy: RealmTopicsPolicy.disableEmptyTopic);

      final gesture = await pressMic(tester);
      await gesture.up();
      await tester.pump(Duration.zero);

      checkErrorDialog(tester,
        expectedTitle: 'Message not sent',
        expectedMessage: 'Topics are required in this channel.');
      check(testBinding.audioRecorders).isEmpty();
    });

    testWidgets('app goes to the background: discards the recording', (tester) async {
      await prepare(tester);
      final gesture = await pressMic(tester);
      await tester.pump(const Duration(seconds: 2));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      check(testBinding.audioRecorders.single.isRecording).isTrue();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump(Duration.zero);
      await tester.pump(Duration.zero);
      check(testBinding.audioRecorders.single.wasCanceled).isTrue();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      check(find.byIcon(ZulipIcons.attach_file)).findsOne();

      await gesture.up();
      await tester.pump(Duration.zero);
      check(connection.takeRequests()).isEmpty();
    });

    testWidgets('maximum duration: sends what has been recorded', (tester) async {
      await prepare(tester);
      prepareUploadAndSend();

      final gesture = await pressMic(tester);
      await tester.pump(VoiceMessageRecorder.maxDuration + const Duration(seconds: 1));
      await tester.pump(Duration.zero);
      await tester.pump(Duration.zero);

      check(testBinding.audioRecorders.single.wasStopped).isTrue();
      check(connection.takeRequests().map((r) => r.url.path)).deepEquals(
        ['/api/v1/user_uploads', '/api/v1/messages']);

      // The user letting go afterward has no further effect.
      await gesture.up();
      await tester.pump();
      check(connection.takeRequests()).isEmpty();
    });

    testWidgets('upload fails: error dialog, nothing sent', (tester) async {
      await prepare(tester);
      connection.prepare(httpStatus: 413, json: {
        'code': 'BAD_REQUEST', 'msg': 'File too big', 'result': 'error'});

      final gesture = await pressMic(tester);
      await tester.pump(const Duration(seconds: 2));
      await gesture.up();
      await tester.pump(Duration.zero);
      await tester.pump(Duration.zero);
      await tester.pump(Duration.zero);

      final [uploadRequest] = connection.takeRequests();
      final filename = (uploadRequest as http.MultipartRequest).files.single.filename!;
      checkErrorDialog(tester,
        expectedTitle: 'Failed to upload file: $filename',
        expectedMessage: 'ZulipApiException: 413 uploadFile: File too big');
      check(testBinding.audioRecorders.single.isDisposed).isTrue();
    });
  });

  group('sending to empty topic', () {
    late ZulipStream channel;

    Future<void> setupAndTapSend(WidgetTester tester, {
      required String topicInputText,
      ChannelTopicsPolicy? channelTopicsPolicy,
      RealmTopicsPolicy? realmTopicsPolicy,
      bool? mandatoryTopics,
      int? zulipFeatureLevel,
    }) async {
      TypingNotifier.debugEnable = false;
      addTearDown(TypingNotifier.debugReset);
      MessageStoreImpl.debugOutboxEnable = false;
      addTearDown(MessageStoreImpl.debugReset);

      channel = eg.stream(topicsPolicy: channelTopicsPolicy);
      final narrow = ChannelNarrow(channel.streamId);
      await prepareComposeBox(tester,
        narrow: narrow, subscriptions: [eg.subscription(channel)],
        mandatoryTopics: mandatoryTopics,
        realmTopicsPolicy: realmTopicsPolicy,
        zulipFeatureLevel: zulipFeatureLevel);

      await enterTopic(tester, narrow: narrow, topic: topicInputText);
      await enterContent(tester, 'test content');
      await tester.tap(sendButtonFinder);
      await tester.pump();
    }

    void checkMessageNotSent(WidgetTester tester) {
      check(connection.takeRequests()).isEmpty();
      checkErrorDialog(tester,
        expectedTitle: 'Message not sent',
        expectedMessage: 'Topics are required in this channel.');
    }

    testWidgets('empty topic -> ""', (tester) async {
      await setupAndTapSend(tester,
        topicInputText: '',
        realmTopicsPolicy: .allowEmptyTopic);
      check(connection.lastRequest).isA<http.Request>()
        ..method.equals('POST')
        ..url.path.equals('/api/v1/messages')
        ..bodyFields['topic'].equals('');
    });

    testWidgets('legacy: empty topic -> "(no topic)"', (tester) async {
      await setupAndTapSend(tester,
        topicInputText: '',
        mandatoryTopics: false,
        zulipFeatureLevel: 333);
      check(connection.lastRequest).isA<http.Request>()
        ..method.equals('POST')
        ..url.path.equals('/api/v1/messages')
        ..bodyFields['topic'].equals('(no topic)');
    });

    testWidgets('if topics are mandatory, reject empty topic', (tester) async {
      await setupAndTapSend(tester,
        topicInputText: '',
        realmTopicsPolicy: .disableEmptyTopic);
      checkMessageNotSent(tester);
    });

    testWidgets('if topics are mandatory, reject `realmEmptyTopicDisplayName`', (tester) async {
      await setupAndTapSend(tester,
        topicInputText: eg.defaultRealmEmptyTopicDisplayName,
        realmTopicsPolicy: .disableEmptyTopic);
      checkMessageNotSent(tester);
    });

    testWidgets('if topics are mandatory, reject "(no topic)"', (tester) async {
      await setupAndTapSend(tester,
        topicInputText: '(no topic)',
        realmTopicsPolicy: .disableEmptyTopic);
      checkMessageNotSent(tester);
    });
  });

  group('uploads', () {
    void checkAppearsLoading(WidgetTester tester, bool expected) {
      final sendButtonElement = tester.element(find.ancestor(
        of: sendButtonFinder,
        matching: find.byType(IconButton)));
      final sendButtonWidget = sendButtonElement.widget as IconButton;
      final designVariables = DesignVariables.of(sendButtonElement);
      final expectedIconColor = expected
        ? designVariables.icon.withFadedAlpha(0.5)
        : designVariables.icon;
      check(sendButtonWidget.icon)
        .isA<Icon>().color.isNotNull().isSameColorAs(expectedIconColor);
    }

    Future<void> prepare(WidgetTester tester) async {
      TypingNotifier.debugEnable = false;
      addTearDown(TypingNotifier.debugReset);

      final channel = eg.stream();
      final narrow = ChannelNarrow(channel.streamId);
      await prepareComposeBox(tester,
        narrow: narrow, subscriptions: [eg.subscription(channel)]);

      // (When we check that the send button looks disabled, it should be because
      // the file is uploading, not a pre-existing reason.)
      await enterTopic(tester, narrow: narrow, topic: 'some topic');
      await enterContent(tester, 'see image: ');
      await tester.pump();
    }

    group('attach from media library', () {
      group('Android (uses image_picker)', () {
        testWidgets('success', (tester) async {
          await prepare(tester);
          checkAppearsLoading(tester, false);

          testBinding.pickMultipleMediaResult = [XFile.fromData(
            // TODO test inference of MIME type when it's missing here
            mimeType: 'image/jpeg',
            utf8.encode('asdf'),
            name: 'image.jpg',
            length: 12345,
            path: '/data/user/0/com.zulipmobile/cache/image.jpg',
          )];
          connection.prepare(delay: const Duration(seconds: 1), json:
            UploadFileResult(url: '/user_uploads/1/4e/m2A3MSqFnWRLUf9SaPzQ0Up_/image.jpg').toJson());

          await tester.tap(find.byIcon(ZulipIcons.image));
          await tester.pump();
          final call = testBinding.takePickMultipleMediaCalls().single;
          check(call.requestFullMetadata).equals(false);

          checkNoDialog(tester);

          check(controller!.content.text)
            .equals('see image: [Uploading image.jpg…]()\n\n');
          // (the request is checked more thoroughly in API tests)
          check(connection.lastRequest!).isA<http.MultipartRequest>()
            ..method.equals('POST')
            ..files.single.which((it) => it
              ..field.equals('file')
              ..length.equals(12345)
              ..filename.equals('image.jpg')
              ..contentType.asString.equals('image/jpeg')
              ..has<Future<List<int>>>((f) => f.finalize().toBytes(), 'contents')
                .completes((it) => it.deepEquals(['asdf'.codeUnits].expand((l) => l)))
            );
          checkAppearsLoading(tester, true);

          await tester.pump(const Duration(seconds: 1));
          check(controller!.content.text)
            .equals('see image: [image.jpg](/user_uploads/1/4e/m2A3MSqFnWRLUf9SaPzQ0Up_/image.jpg)\n\n');
          checkAppearsLoading(tester, false);
        }, variant: const TargetPlatformVariant({TargetPlatform.android}));

        testWidgets('multiple files', (tester) async {
          await prepare(tester);
          checkAppearsLoading(tester, false);

          testBinding.pickMultipleMediaResult = [
            XFile.fromData(
              mimeType: 'image/jpeg',
              utf8.encode('asdf'),
              name: 'image.jpg',
              length: 12345,
              path: '/data/user/0/com.zulipmobile/cache/image.jpg'),
            XFile.fromData(
              mimeType: 'image/gif',
              utf8.encode('asdf'),
              name: 'test.gif',
              length: 12345,
              path: '/data/user/0/com.zulipmobile/cache/test.gif'),
          ];
          connection.prepare(delay: const Duration(seconds: 1), json:
            UploadFileResult(url: '/user_uploads/1/4e/m2A3MSqFnWRLUf9SaPzQ0Up_/image.jpg').toJson());
          connection.prepare(delay: const Duration(seconds: 1), json:
            UploadFileResult(url: '/user_uploads/1/4e/m2A3MSqFnWRLUf9SaPzQ0Up_/test.gif').toJson());

          await tester.tap(find.byIcon(ZulipIcons.image));
          await tester.pump();
          final call = testBinding.takePickMultipleMediaCalls().single;
          check(call.requestFullMetadata).equals(false);

          checkNoDialog(tester);

          check(controller!.content.text).equals(
            'see image: [Uploading image.jpg…]()\n\n[Uploading test.gif…]()\n\n');
          checkAppearsLoading(tester, true);

          await tester.pump(const Duration(seconds: 1));
          check(controller!.content.text).equals(
            'see image: [image.jpg](/user_uploads/1/4e/m2A3MSqFnWRLUf9SaPzQ0Up_/image.jpg)\n\n[Uploading test.gif…]()\n\n');
          checkAppearsLoading(tester, true);

          await tester.pump(const Duration(seconds: 1));
          check(controller!.content.text).equals(
            'see image: [image.jpg](/user_uploads/1/4e/m2A3MSqFnWRLUf9SaPzQ0Up_/image.jpg)\n\n[test.gif](/user_uploads/1/4e/m2A3MSqFnWRLUf9SaPzQ0Up_/test.gif)\n\n');
          checkAppearsLoading(tester, false);
        }, variant: const TargetPlatformVariant({TargetPlatform.android}));

        testWidgets('unreadable file skipped with message; other file uploaded', (tester) async {
          await prepare(tester);

          final reportedErrors = <String?>[];
          reportErrorToUserBriefly = (message, {details}) => reportedErrors.add(message);
          addTearDown(() => reportErrorToUserBriefly = defaultReportErrorToUserBriefly);

          testBinding.pickMultipleMediaResult = [
            XFile.fromData(
              mimeType: 'image/jpeg',
              utf8.encode('asdf'),
              name: 'image.jpg',
              length: 12345,
              path: '/data/user/0/com.zulipmobile/cache/image.jpg'),
            _UnreadableXFile('/data/user/0/com.zulipmobile/cache/missing.jpg'),
          ];
          connection.prepare(json:
            UploadFileResult(url: '/user_uploads/1/4e/m2A3MSqFnWRLUf9SaPzQ0Up_/image.jpg').toJson());

          await tester.tap(find.byIcon(ZulipIcons.image));
          await tester.pump();
          check(reportedErrors).single.equals('Could not read file: missing.jpg');

          check(controller!.content.text)
            .equals('see image: [Uploading image.jpg…]()\n\n');

          await tester.pump(const Duration(seconds: 1));
          check(controller!.content.text)
            .equals('see image: [image.jpg](/user_uploads/1/4e/m2A3MSqFnWRLUf9SaPzQ0Up_/image.jpg)\n\n');
        }, variant: const TargetPlatformVariant({TargetPlatform.android}));
      },
      // These tests fail on Windows because [XFile.name] splits on
      // [Platform.pathSeparator], corresponding to the actual host platform
      // the test is running on, instead of the path separator for the
      // target platform the test is simulating.
      // TODO(upstream): unskip after fix to https://github.com/flutter/flutter/issues/161073
      skip: Platform.isWindows);

      testWidgets('iOS (uses file_picker): success', (tester) async {
        await prepare(tester);
        checkAppearsLoading(tester, false);

        testBinding.pickFilesResult = [XFile.fromData(
          utf8.encode('asdf'),
          // TODO test inference of MIME type from initial bytes, when
          //   it can't be inferred from path
          path: '/private/var/mobile/Containers/Data/Application/foo/tmp/image.jpg',
          length: 12345,
        )];
        connection.prepare(delay: const Duration(seconds: 1), json:
          UploadFileResult(url: '/user_uploads/1/4e/m2A3MSqFnWRLUf9SaPzQ0Up_/image.jpg').toJson());

        await tester.tap(find.byIcon(ZulipIcons.image));
        await tester.pump();
        final call = testBinding.takePickFilesCalls().single;
        check(call.type).equals(FileType.media);
        check(call.darwinOptions)
          ..assetRepresentationMode.equals(.current)
          ..orderedSelection.isFalse();

        checkNoDialog(tester);

        check(controller!.content.text)
          .equals('see image: [Uploading image.jpg…]()\n\n');
        // (the request is checked more thoroughly in API tests)
        check(connection.lastRequest!).isA<http.MultipartRequest>()
          ..method.equals('POST')
          ..files.single.which((it) => it
            ..field.equals('file')
            ..length.equals(12345)
            ..filename.equals('image.jpg')
            ..contentType.asString.equals('image/jpeg')
            ..has<Future<List<int>>>((f) => f.finalize().toBytes(), 'contents')
              .completes((it) => it.deepEquals(['asdf'.codeUnits].expand((l) => l)))
          );
        checkAppearsLoading(tester, true);

        await tester.pump(const Duration(seconds: 1));
        check(controller!.content.text)
          .equals('see image: [image.jpg](/user_uploads/1/4e/m2A3MSqFnWRLUf9SaPzQ0Up_/image.jpg)\n\n');
        checkAppearsLoading(tester, false);
      }, variant: const TargetPlatformVariant({TargetPlatform.iOS}),
      // TODO(upstream): unskip after fix to https://github.com/flutter/flutter/issues/161073
      skip: Platform.isWindows);

      testWidgets('iOS (uses file_picker): unreadable file skipped with message; other file uploaded', (tester) async {
        await prepare(tester);

        final reportedErrors = <String?>[];
        reportErrorToUserBriefly = (message, {details}) => reportedErrors.add(message);
        addTearDown(() => reportErrorToUserBriefly = defaultReportErrorToUserBriefly);

        testBinding.pickFilesResult = [
          XFile.fromData(
            utf8.encode('asdf'),
            path: '/private/var/mobile/Containers/Data/Application/foo/tmp/image.jpg'),
          _UnreadableXFile(
            '/private/var/mobile/Containers/Data/Application/foo/tmp/missing.jpg'),
        ];
        connection.prepare(json:
          UploadFileResult(url: '/user_uploads/1/4e/m2A3MSqFnWRLUf9SaPzQ0Up_/image.jpg').toJson());

        await tester.tap(find.byIcon(ZulipIcons.image));
        await tester.pump();
        check(reportedErrors).single.equals('Could not read file: missing.jpg');

        check(controller!.content.text)
          .equals('see image: [Uploading image.jpg…]()\n\n');

        await tester.pump(const Duration(seconds: 1));
        check(controller!.content.text)
          .equals('see image: [image.jpg](/user_uploads/1/4e/m2A3MSqFnWRLUf9SaPzQ0Up_/image.jpg)\n\n');
      }, variant: const TargetPlatformVariant({TargetPlatform.iOS}),
      // TODO(upstream): unskip after fix to https://github.com/flutter/flutter/issues/161073
      skip: Platform.isWindows);

      testWidgets('iOS (uses file_picker): user cancels picker', (tester) async {
        await prepare(tester);

        final lastRequest = connection.lastRequest;
        await tester.tap(find.byIcon(ZulipIcons.image));
        await tester.pump();
        final call = testBinding.takePickFilesCalls().single;
        check(call.type).equals(.media);
        checkNoDialog(tester);
        check(controller!.content.text).equals('see image: ');
        check(connection.lastRequest).equals(lastRequest);
      }, variant: const TargetPlatformVariant({.iOS}));

      testWidgets('iOS (uses file_picker): error from picker shown in dialog', (tester) async {
        await prepare(tester);

        testBinding.pickFilesException = PlatformException(
          code: 'some_error', message: 'Something went wrong');
        final lastRequest = connection.lastRequest;
        await tester.tap(find.byIcon(ZulipIcons.image));
        await tester.pump();
        final call = testBinding.takePickFilesCalls().single;
        check(call.type).equals(.media);
        checkErrorDialog(tester,
          expectedTitle: 'Error',
          expectedMessage: 'PlatformException(some_error, Something went wrong, null, null)');
        check(controller!.content.text).equals('see image: ');
        check(connection.lastRequest).equals(lastRequest);
      }, variant: const TargetPlatformVariant({.iOS}));

      testWidgets('iOS (uses file_picker): nothing could be loaded; translated message', (tester) async {
        await prepare(tester);

        testBinding.pickFilesException = PlatformException(
          code: 'load_failed', message: 'None of the picked items could be loaded.');
        final lastRequest = connection.lastRequest;
        await tester.tap(find.byIcon(ZulipIcons.image));
        await tester.pump();
        final call = testBinding.takePickFilesCalls().single;
        check(call.type).equals(.media);
        checkErrorDialog(tester,
          expectedTitle: 'Error',
          expectedMessage: 'The selected files could not be loaded.');
        check(controller!.content.text).equals('see image: ');
        check(connection.lastRequest).equals(lastRequest);
      }, variant: const TargetPlatformVariant({.iOS}));

      // TODO test what happens when selecting (on Android) or uploading fails
    });

    group('attach files', () {
      testWidgets('user cancels picker', (tester) async {
        await prepare(tester);

        final lastRequest = connection.lastRequest;
        await tester.tap(find.byIcon(ZulipIcons.attach_file));
        await tester.pump();
        final call = testBinding.takePickFilesCalls().single;
        check(call.type).equals(.any);
        checkNoDialog(tester);
        check(controller!.content.text).equals('see image: ');
        check(connection.lastRequest).equals(lastRequest);
      }, variant: const TargetPlatformVariant({.iOS, .android}));

      testWidgets('error from picker shown in dialog', (tester) async {
        await prepare(tester);

        testBinding.pickFilesException = PlatformException(
          code: 'some_error', message: 'Something went wrong');
        final lastRequest = connection.lastRequest;
        await tester.tap(find.byIcon(ZulipIcons.attach_file));
        await tester.pump();
        final call = testBinding.takePickFilesCalls().single;
        check(call.type).equals(.any);
        checkErrorDialog(tester,
          expectedTitle: 'Error',
          expectedMessage: 'PlatformException(some_error, Something went wrong, null, null)');
        check(controller!.content.text).equals('see image: ');
        check(connection.lastRequest).equals(lastRequest);
      }, variant: const TargetPlatformVariant({.iOS, .android}));

      testWidgets('iOS: nothing could be loaded; translated message', (tester) async {
        await prepare(tester);

        testBinding.pickFilesException = PlatformException(
          code: 'load_failed', message: 'None of the picked items could be loaded.');
        final lastRequest = connection.lastRequest;
        await tester.tap(find.byIcon(ZulipIcons.attach_file));
        await tester.pump();
        final call = testBinding.takePickFilesCalls().single;
        check(call.type).equals(.any);
        checkErrorDialog(tester,
          expectedTitle: 'Error',
          expectedMessage: 'The selected files could not be loaded.');
        check(controller!.content.text).equals('see image: ');
        check(connection.lastRequest).equals(lastRequest);
      }, variant: const TargetPlatformVariant({.iOS}));

      testWidgets('Android: nothing could be loaded; translated message', (tester) async {
        await prepare(tester);

        testBinding.pickFilesException = PlatformException(
          code: 'unknown_path', message: 'Failed to retrieve path.');
        final lastRequest = connection.lastRequest;
        await tester.tap(find.byIcon(ZulipIcons.attach_file));
        await tester.pump();
        final call = testBinding.takePickFilesCalls().single;
        check(call.type).equals(.any);
        checkErrorDialog(tester,
          expectedTitle: 'Error',
          expectedMessage: 'The selected files could not be loaded.');
        check(controller!.content.text).equals('see image: ');
        check(connection.lastRequest).equals(lastRequest);
      }, variant: const TargetPlatformVariant({.android}));
    });

    group('attach from camera', () {
      testWidgets('success', (tester) async {
        await prepare(tester);
        checkAppearsLoading(tester, false);

        testBinding.pickImageResult = XFile.fromData(
          // TODO test inference of MIME type when it's missing here
          mimeType: 'image/jpeg',
          utf8.encode('asdf'),
          name: 'image.jpg',
          length: 12345,
          path: '/private/var/mobile/Containers/Data/Application/foo/tmp/image.jpg',
        );
        connection.prepare(delay: const Duration(seconds: 1), json:
          UploadFileResult(url: '/user_uploads/1/4e/m2A3MSqFnWRLUf9SaPzQ0Up_/image.jpg').toJson());

        await tester.tap(find.byIcon(ZulipIcons.camera));
        await tester.pump();
        final call = testBinding.takePickImageCalls().single;
        check(call.source).equals(ImageSource.camera);
        check(call.requestFullMetadata).equals(false);

        checkNoDialog(tester);

        check(controller!.content.text)
          .equals('see image: [Uploading image.jpg…]()\n\n');
        // (the request is checked more thoroughly in API tests)
        check(connection.lastRequest!).isA<http.MultipartRequest>()
          ..method.equals('POST')
          ..files.single.which((it) => it
            ..field.equals('file')
            ..length.equals(12345)
            ..filename.equals('image.jpg')
            ..contentType.asString.equals('image/jpeg')
            ..has<Future<List<int>>>((f) => f.finalize().toBytes(), 'contents')
              .completes((it) => it.deepEquals(['asdf'.codeUnits].expand((l) => l)))
          );
        checkAppearsLoading(tester, true);

        await tester.pump(const Duration(seconds: 1));
        check(controller!.content.text)
          .equals('see image: [image.jpg](/user_uploads/1/4e/m2A3MSqFnWRLUf9SaPzQ0Up_/image.jpg)\n\n');
        checkAppearsLoading(tester, false);
      });

      // TODO test what happens when capturing/uploading fails
    },
    // TODO(upstream): unskip after fix to https://github.com/flutter/flutter/issues/161073
    skip: Platform.isWindows);

    testWidgets('use verbatim URL string from server, not re-encoded', (tester) async {
      // Regression test for: https://github.com/zulip/zulip-flutter/issues/1709
      TypingNotifier.debugEnable = false;
      addTearDown(TypingNotifier.debugReset);

      final channel = eg.stream();
      final narrow = eg.topicNarrow(channel.streamId, 'a topic');
      await prepareComposeBox(tester,
        narrow: narrow, subscriptions: [eg.subscription(channel)]);

      testBinding.pickFilesResult = [
        XFile.fromData(utf8.encode('asdf'), path: '한국어 파일.txt')];
      connection.prepare(json: UploadFileResult(url:
        '/user_uploads/1/4e/m2A3MSqFnWRLUf9SaPzQ0Up_/한국어 파일.txt').toJson());
      await tester.tap(find.byIcon(ZulipIcons.attach_file));
      await tester.pump();
      check(controller!.content.text)
        .equals('[Uploading 한국어 파일.txt…]()\n\n');

      await tester.pump(Duration.zero);
      check(controller!.content.text)
        .equals('[한국어 파일.txt]('
          '/user_uploads/1/4e/m2A3MSqFnWRLUf9SaPzQ0Up_/한국어 파일.txt)\n\n');
    });

    group('attach from keyboard', () {
      // This is adapted from:
      //   https://github.com/flutter/flutter/blob/0ffc4ce00/packages/flutter/test/widgets/editable_text_test.dart#L724-L740
      Future<void> insertContentFromKeyboard(WidgetTester tester, {
        required List<int>? data,
        required String attachedFileUrl,
        required String mimeType,
      }) async {
        await tester.showKeyboard(contentInputFinder);
        // This invokes [EditableText.performAction] on the content [TextField],
        // which did not expose an API for testing.
        // TODO(upstream): support a better API for testing this
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.textInput.name,
          SystemChannels.textInput.codec.encodeMethodCall(
            MethodCall('TextInputClient.performAction', <dynamic>[
              -1,
              'TextInputAction.commitContent',
              // This fakes data originally provided by the Flutter engine:
              //   https://github.com/flutter/flutter/blob/0ffc4ce00/engine/src/flutter/shell/platform/android/io/flutter/plugin/editing/InputConnectionAdaptor.java#L497-L548
              {
                "mimeType": mimeType,
                "data": data,
                "uri": attachedFileUrl,
              },
            ])),
          (ByteData? data) {});
      }

      testWidgets('success', (tester) async {
        const fileContent = [1, 0, 1, 0, 0];
        await prepare(tester);
        const uploadUrl = '/user_uploads/1/4e/m2A3MSqFnWRLUf9SaPzQ0Up_/test.gif';
        connection.prepare(json: UploadFileResult(url: uploadUrl).toJson());
        await insertContentFromKeyboard(tester,
          data: fileContent,
          attachedFileUrl:
            'content://com.zulip.android.zulipboard.provider'
            '/root/com.zulip.android.zulipboard/candidate_temp/test.gif',
          mimeType: 'image/gif');

        await tester.pump();
        check(controller!.content.text)
          .equals('see image: [Uploading test.gif…]()\n\n');
        // (the request is checked more thoroughly in API tests)
        check(connection.lastRequest!).isA<http.MultipartRequest>()
          ..method.equals('POST')
          ..files.single.which((it) => it
            ..field.equals('file')
            ..length.equals(fileContent.length)
            ..filename.equals('test.gif')
            ..contentType.asString.equals('image/gif')
            ..has<Future<List<int>>>((f) => f.finalize().toBytes(), 'contents')
              .completes((it) => it.deepEquals(fileContent))
          );
        checkAppearsLoading(tester, true);

        await tester.pump(Duration.zero);
        check(controller!.content.text)
          .equals('see image: [test.gif]($uploadUrl)\n\n');
        checkAppearsLoading(tester, false);
      });

      testWidgets('data is null', (tester) async {
        await prepare(tester);
        await insertContentFromKeyboard(tester,
          data: null,
          attachedFileUrl:
            'content://com.zulip.android.zulipboard.provider'
            '/root/com.zulip.android.zulipboard/candidate_temp/test.gif',
          mimeType: 'image/jpeg');

        await tester.pump();
        check(controller!.content.text).equals('see image: ');
        check(connection.takeRequests()).isEmpty();
        checkErrorDialog(tester,
          expectedTitle: 'Content not inserted',
          expectedMessage: 'The file to be inserted is empty or cannot be accessed.');
        checkAppearsLoading(tester, false);
      });

      testWidgets('data is empty', (tester) async {
        await prepare(tester);
        await insertContentFromKeyboard(tester,
          data: [],
          attachedFileUrl:
            'content://com.zulip.android.zulipboard.provider'
            '/root/com.zulip.android.zulipboard/candidate_temp/test.gif',
          mimeType: 'image/jpeg');

        await tester.pump();
        check(controller!.content.text).equals('see image: ');
        check(connection.takeRequests()).isEmpty();
        checkErrorDialog(tester,
          expectedTitle: 'Content not inserted',
          expectedMessage: 'The file to be inserted is empty or cannot be accessed.');
        checkAppearsLoading(tester, false);
      });
    });
  });

  group('error banner', () {
    final zulipLocalizations = GlobalLocalizations.zulipLocalizations;

    Finder inputFieldFinder() => find.descendant(
      of: find.byType(ComposeBox),
      matching: find.byType(TextField));

    Finder attachButtonFinder(IconData icon) => find.descendant(
      of: find.byType(ComposeBox),
      matching: find.widgetWithIcon(IconButton, icon));

    void checkComposeBoxParts({required bool areShown}) {
      final inputFieldCount = inputFieldFinder().evaluate().length;
      areShown ? check(inputFieldCount).isGreaterThan(0) : check(inputFieldCount).equals(0);
      check(attachButtonFinder(ZulipIcons.attach_file).evaluate().length).equals(areShown ? 1 : 0);
      check(attachButtonFinder(ZulipIcons.image).evaluate().length).equals(areShown ? 1 : 0);
      check(attachButtonFinder(ZulipIcons.camera).evaluate().length).equals(areShown ? 1 : 0);
    }

    void checkBannerWithLabel(String label, {required bool isShown}) {
      check(find.text(label).evaluate().length).equals(isShown ? 1 : 0);
    }

    void checkComposeBoxIsShown(bool isShown, {required String bannerLabel}) {
      checkComposeBoxParts(areShown: isShown);
      checkBannerWithLabel(bannerLabel, isShown: !isShown);
    }

    group('in DMs with deactivated users', () {
      void checkComposeBox({required bool isShown}) => checkComposeBoxIsShown(isShown,
        bannerLabel: zulipLocalizations.composeBoxBannerLabelDeactivatedDmRecipient);

      Future<void> changeUserStatus(WidgetTester tester,
          {required User user, required bool isActive}) async {
        await store.handleEvent(RealmUserUpdateEvent(id: 1,
          userId: user.userId, isActive: isActive));
        await tester.pump();
      }

      DmNarrow dmNarrowWith(User otherUser) => DmNarrow.withUser(otherUser.userId,
        selfUserId: eg.selfUser.userId);

      DmNarrow groupDmNarrowWith(List<User> otherUsers) => DmNarrow.withOtherUsers(
        otherUsers.map((u) => u.userId), selfUserId: eg.selfUser.userId);

      group('1:1 DMs', () {
        testWidgets('compose box replaced with a banner', (tester) async {
          final deactivatedUser = eg.user(isActive: false);
          await prepareComposeBox(tester, narrow: dmNarrowWith(deactivatedUser),
            otherUsers: [deactivatedUser]);
          checkComposeBox(isShown: false);
        });

        testWidgets('active user becomes deactivated -> '
            'compose box is replaced with a banner', (tester) async {
          final activeUser = eg.user(isActive: true);
          await prepareComposeBox(tester, narrow: dmNarrowWith(activeUser),
            otherUsers: [activeUser]);
          checkComposeBox(isShown: true);

          await changeUserStatus(tester, user: activeUser, isActive: false);
          checkComposeBox(isShown: false);
        });

        testWidgets('deactivated user becomes active -> '
            'banner is replaced with the compose box', (tester) async {
          final deactivatedUser = eg.user(isActive: false);
          await prepareComposeBox(tester, narrow: dmNarrowWith(deactivatedUser),
            otherUsers: [deactivatedUser]);
          checkComposeBox(isShown: false);

          await changeUserStatus(tester, user: deactivatedUser, isActive: true);
          checkComposeBox(isShown: true);
        });
      });

      group('group DMs', () {
        testWidgets('compose box replaced with a banner', (tester) async {
          final deactivatedUsers = [eg.user(isActive: false), eg.user(isActive: false)];
          await prepareComposeBox(tester, narrow: groupDmNarrowWith(deactivatedUsers),
            otherUsers: deactivatedUsers);
          checkComposeBox(isShown: false);
        });

        testWidgets('at least one user becomes deactivated -> '
            'compose box is replaced with a banner', (tester) async {
          final activeUsers = [eg.user(isActive: true), eg.user(isActive: true)];
          await prepareComposeBox(tester, narrow: groupDmNarrowWith(activeUsers),
            otherUsers: activeUsers);
          checkComposeBox(isShown: true);

          await changeUserStatus(tester, user: activeUsers[0], isActive: false);
          checkComposeBox(isShown: false);
        });

        testWidgets('all deactivated users become active -> '
            'banner is replaced with the compose box', (tester) async {
          final deactivatedUsers = [eg.user(isActive: false), eg.user(isActive: false)];
          await prepareComposeBox(tester, narrow: groupDmNarrowWith(deactivatedUsers),
            otherUsers: deactivatedUsers);
          checkComposeBox(isShown: false);

          await changeUserStatus(tester, user: deactivatedUsers[0], isActive: true);
          checkComposeBox(isShown: false);

          await changeUserStatus(tester, user: deactivatedUsers[1], isActive: true);
          checkComposeBox(isShown: true);
        });
      });
    });

    testWidgets('channel without content access (channel narrow)', (tester) async {
      final channel = eg.stream(
        inviteOnly: true,
        canSubscribeGroup: GroupSettingValueNamed(eg.nobodyGroup.id),
        canAddSubscribersGroup: GroupSettingValueNamed(eg.nobodyGroup.id));
      await prepareComposeBox(tester,
        narrow: ChannelNarrow(channel.streamId),
        streams: [channel],
        subscriptions: []);
      checkComposeBoxIsShown(false,
        bannerLabel: zulipLocalizations.composeBoxBannerLabelCannotSendUnspecifiedReason);
    });

    testWidgets('channel without content access (topic narrow)', (tester) async {
      final channel = eg.stream(
        inviteOnly: true,
        canSubscribeGroup: GroupSettingValueNamed(eg.nobodyGroup.id),
        canAddSubscribersGroup: GroupSettingValueNamed(eg.nobodyGroup.id));
      await prepareComposeBox(tester,
        narrow: eg.topicNarrow(channel.streamId, 'some topic'),
        streams: [channel],
        subscriptions: []);
      checkComposeBoxIsShown(false,
        bannerLabel: zulipLocalizations.composeBoxBannerLabelCannotSendUnspecifiedReason);
    });

    group('in channel/topic narrow according to channel post policy', () {
      void checkComposeBox({required bool isShown}) => checkComposeBoxIsShown(isShown,
        bannerLabel: zulipLocalizations.composeBoxBannerLabelCannotSendInChannel);

      const channelNarrow = ChannelNarrow(1);
      final topicNarrow = eg.topicNarrow(1, 'topic');

      void testComposeBoxShown({
        required Narrow narrow,
        required bool isChannelSubscribed,
        required bool canSend,
        required bool expected,
      }) {
        final description = [
          narrow.toString(),
          'channel subscribed? $isChannelSubscribed',
          'can send?: $canSend',
        ].join(', ');
        testWidgets(description, (tester) async {
          final channel = eg.stream(streamId: 1,
            channelPostPolicy: ChannelPostPolicy.moderators);
          await prepareComposeBox(tester,
            narrow: narrow,
            selfUser: eg.user(
              role: canSend ? UserRole.administrator : UserRole.member),
            streams: [channel],
            subscriptions: isChannelSubscribed ? [eg.subscription(channel)] : []);
          checkComposeBoxIsShown(expected,
            bannerLabel: isChannelSubscribed
              ? zulipLocalizations.composeBoxBannerLabelCannotSendInChannel
              : zulipLocalizations.composeBoxBannerLabelUnsubscribedWhenCannotSend);
        });
      }

      testComposeBoxShown(
        narrow: channelNarrow,
        isChannelSubscribed: true,
        canSend: true,
        expected: true);

      testComposeBoxShown(
        narrow: channelNarrow,
        isChannelSubscribed: false,
        canSend: true,
        expected: true);

      testComposeBoxShown(
        narrow: channelNarrow,
        isChannelSubscribed: true,
        canSend: false,
        expected: false);

      testComposeBoxShown(
        narrow: channelNarrow,
        isChannelSubscribed: false,
        canSend: false,
        expected: false);

      testComposeBoxShown(
        narrow: topicNarrow,
        isChannelSubscribed: false,
        canSend: false,
        expected: false);

      void testRefreshSubscribeButtons({required Narrow narrow, required bool canSendMessages}) {
        testWidgets('Refresh/Subscribe buttons; ${canSendMessages ? 'with' : 'without'} send-message permission; $narrow', (tester) async {
          final channel = eg.stream(streamId: 1,
            canSendMessageGroup: canSendMessages
              ? eg.groupSetting(members: [eg.selfUser.userId])
              : eg.groupSetting(members: []));
          final messages = List.generate(100, (i) => eg.streamMessage(id: 1000 + i,
            stream: channel, topic: topicNarrow.topic.apiName));

          await prepareComposeBox(tester,
            narrow: ChannelNarrow(channel.streamId),
            selfUser: eg.selfUser,
            streams: [channel],
            subscriptions: [],
            messages: messages);
          checkComposeBoxParts(areShown: canSendMessages);
          checkBannerWithLabel(isShown: true, canSendMessages
            ? zulipLocalizations.composeBoxBannerLabelUnsubscribed
            : zulipLocalizations.composeBoxBannerLabelUnsubscribedWhenCannotSend);
          final model = MessageListPage.ancestorOf(state.context).model!;
          check(model)
            ..fetched.isTrue()..messages.length.equals(100);

          connection.prepare(json:
            eg.newestGetMessagesResult(foundOldest: true, messages: messages).toJson(),
            delay: Duration(seconds: 1));
          await tester.tap(find.widgetWithText(ZulipWebUiKitButton, 'Refresh'));
          await tester.pump();
          check(model)
            ..fetched.isFalse()..messages.length.equals(0);
          await tester.pump(Duration(seconds: 1));
          check(model)
            ..fetched.isTrue()..messages.length.equals(100);

          connection.takeRequests();

          // prepare subscribe request, then refresh (get-messages) request
          connection
            ..prepare(json: {}, delay: Duration(milliseconds: 500))
            ..prepare(json:
                eg.newestGetMessagesResult(foundOldest: true, messages: messages).toJson(),
                delay: Duration(seconds: 1));
          await tester.tap(find.widgetWithText(ZulipWebUiKitButton, 'Subscribe'));
          await tester.pump();
          await tester.pump(Duration.zero);
          check(connection.lastRequest).isA<http.Request>()
            ..method.equals('POST')
            ..url.path.equals('/api/v1/users/me/subscriptions')
            ..bodyFields.deepEquals({
              'subscriptions': jsonEncode([{'name': channel.name}]),
            });
          await tester.pump(Duration(milliseconds: 500));
          check(model)
            ..fetched.isFalse()..messages.length.equals(0);
          await tester.pump(Duration(seconds: 1));
          check(model)
            ..fetched.isTrue()..messages.length.equals(100);
        });
      }

      testRefreshSubscribeButtons(narrow: channelNarrow, canSendMessages: false);
      testRefreshSubscribeButtons(narrow: topicNarrow, canSendMessages: false);
      testRefreshSubscribeButtons(narrow: channelNarrow, canSendMessages: true);
      testRefreshSubscribeButtons(narrow: topicNarrow, canSendMessages: true);

      testWidgets('user loses privilege -> compose box is replaced with the banner', (tester) async {
        final selfUser = eg.user(role: UserRole.administrator);
        await prepareComposeBox(tester,
          narrow: const ChannelNarrow(1),
          selfUser: selfUser,
          subscriptions: [eg.subscription(eg.stream(streamId: 1,
            channelPostPolicy: ChannelPostPolicy.administrators))]);
        checkComposeBox(isShown: true);

        await store.handleEvent(RealmUserUpdateEvent(id: 1,
          userId: selfUser.userId, role: UserRole.moderator));
        await tester.pump();
        checkComposeBox(isShown: false);
      });

      testWidgets('user gains privilege -> banner is replaced with the compose box', (tester) async {
        final selfUser = eg.user(role: UserRole.guest);
        await prepareComposeBox(tester,
          narrow: const ChannelNarrow(1),
          selfUser: selfUser,
          subscriptions: [eg.subscription(eg.stream(streamId: 1,
            channelPostPolicy: ChannelPostPolicy.moderators))]);
        checkComposeBox(isShown: false);

        await store.handleEvent(RealmUserUpdateEvent(id: 1,
          userId: selfUser.userId, role: UserRole.administrator));
        await tester.pump();
        checkComposeBox(isShown: true);
      });

      testWidgets('channel policy becomes stricter -> compose box is replaced with the banner', (tester) async {
        final selfUser = eg.user(role: UserRole.guest);
        final channel = eg.stream(streamId: 1,
          channelPostPolicy: ChannelPostPolicy.any);

        await prepareComposeBox(tester,
          narrow: const ChannelNarrow(1),
          selfUser: selfUser,
          subscriptions: [eg.subscription(channel)]);
        checkComposeBox(isShown: true);

        await store.handleEvent(eg.channelUpdateEvent(channel,
          property: ChannelPropertyName.channelPostPolicy,
          value: ChannelPostPolicy.fullMembers));
        await tester.pump();
        checkComposeBox(isShown: false);
      });

      testWidgets('channel policy becomes less strict -> banner is replaced with the compose box', (tester) async {
        final selfUser = eg.user(role: UserRole.moderator);
        final channel = eg.stream(streamId: 1,
          channelPostPolicy: ChannelPostPolicy.administrators);

        await prepareComposeBox(tester,
          narrow: const ChannelNarrow(1),
          selfUser: selfUser,
          subscriptions: [eg.subscription(channel)]);
        checkComposeBox(isShown: false);

        await store.handleEvent(eg.channelUpdateEvent(channel,
          property: ChannelPropertyName.channelPostPolicy,
          value: ChannelPostPolicy.moderators));
        await tester.pump();
        checkComposeBox(isShown: true);
      });
    });
  });

  group('ComposeBox content input scaling', () {
    const verticalPadding = 8;
    const lineHeight = 22.0; // _fontSize * _lineHeightRatio
    final stream = eg.stream();
    final narrow = eg.topicNarrow(stream.streamId, 'foo');

    /// Adds lines of content until the input stops getting taller,
    /// then checks the height against [maxHeight] and the
    /// number of visible lines against [maxVisibleLines].
    ///
    /// In the [maxVisibleLines] check, the partly-visible line at the bottom
    /// is considered visible.
    Future<void> checkContentInputMaxHeight(WidgetTester tester, {
      required double scaleFactor,
      required int maxVisibleLines,
    }) async {
      tester.platformDispatcher.textScaleFactorTestValue = scaleFactor;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      TypingNotifier.debugEnable = false;
      addTearDown(TypingNotifier.debugReset);

      // Add one line at a time, until the content input reaches its max height.
      int numLines;
      double? height;
      for (numLines = 2; numLines <= 1000; numLines++) {
        final content = List.generate(numLines, (_) => 'foo').join('\n');
        await enterContent(tester, content);
        await tester.pump();
        final newHeight = tester.getRect(contentInputFinder).height
          // max-height is applied to the Padding around the content-input field
          + 2 * verticalPadding;
        if (newHeight == height) {
          break;
        }
        height = newHeight;
      }
      final expectedMaxHeight =
        verticalPadding + scaleFactor * (maxVisibleLines - 0.273) * lineHeight;
      check(height).isNotNull().isCloseTo(expectedMaxHeight, 0.5);
      // The last line added did not stretch the content input,
      // so only the lines before it are at least partially visible.
      check(numLines - 1).equals(maxVisibleLines);
    }

    testWidgets('normal text scale factor', (tester) async {
      await prepareComposeBox(tester,
        narrow: narrow, subscriptions: [eg.subscription(stream)]);

      await checkContentInputMaxHeight(tester,
        scaleFactor: 1.0, maxVisibleLines: 8);
    });

    testWidgets('lower text scale factor', (tester) async {
      await prepareComposeBox(tester,
        narrow: narrow, subscriptions: [eg.subscription(stream)]);
      await checkContentInputMaxHeight(tester,
        scaleFactor: 0.8, maxVisibleLines: 9);
    });

    testWidgets('higher text scale factor', (tester) async {
      await prepareComposeBox(tester,
        narrow: narrow, subscriptions: [eg.subscription(stream)]);
      await checkContentInputMaxHeight(tester,
        scaleFactor: 1.5, maxVisibleLines: 8);
    });

    testWidgets('higher text scale factor exceeding 1.5x threshold', (tester) async {
      await prepareComposeBox(tester,
        narrow: narrow, subscriptions: [eg.subscription(stream)]);
      await checkContentInputMaxHeight(tester,
        scaleFactor: 2.0, maxVisibleLines: 6);
    });
  });

  group('ComposeBoxState new-event-queue transition', () {
    void prepareNewConnection(List<Map<String, dynamic>> responses) {
      final connection = (testBinding.globalStore
          ..clearCachedApiConnections()
          ..useCachedApiConnections = true)
        .apiConnectionFromAccount(store.account) as FakeApiConnection;
      for (final json in responses) {
        connection.prepare(json: json);
      }
    }

    void expireEventQueue() {
      store.updateMachine!
        ..debugPauseLoop()
        ..poll()
        ..debugPrepareLoopError(
            eg.apiExceptionBadEventQueueId(queueId: store.queueId))
        ..debugAdvanceLoop();
    }

    testWidgets('content input not cleared when store changes', (tester) async {
      // Regression test for: https://github.com/zulip/zulip-flutter/issues/1470

      TypingNotifier.debugEnable = false;
      addTearDown(TypingNotifier.debugReset);

      final channel = eg.stream();
      await prepareComposeBox(tester,
        narrow: eg.topicNarrow(channel.streamId, 'topic'),
        subscriptions: [eg.subscription(channel)]);

      await enterContent(tester, 'some content');
      checkContentInputValue(tester, 'some content');

      // For the message-list fetch.
      prepareNewConnection([
        eg.newestGetMessagesResult(foundOldest: true, messages: []).toJson(),
      ]);

      expireEventQueue();
      await tester.pump();
      await tester.pump(Duration.zero);

      final newStore = testBinding.globalStore.perAccountSync(store.accountId)!;
      check(newStore)
        // a new store has replaced the old one
        ..not((it) => it.identicalTo(store))
        // new store has the same boring data, in order to present a compose box
        // that allows composing, instead of a no-posting-permission banner
        ..accountId.equals(store.accountId)
        ..streams.containsKey(channel.streamId);

      checkContentInputValue(tester, 'some content');
    });

    testWidgets('topic input cleared if empty topic only policy set after store changes', (tester) async {
      final channel = eg.stream(topicsPolicy: .allowEmptyTopic);
      final narrow = ChannelNarrow(channel.streamId);
      await prepareComposeBox(tester,
        narrow: narrow,
        subscriptions: [eg.subscription(channel)]);

      await enterTopic(tester, narrow: narrow, topic: 'some topic');

      // For the message-list fetch and the topic-autocomplete refetch.
      prepareNewConnection([
        eg.newestGetMessagesResult(foundOldest: true,
          messages: [eg.streamMessage(stream: channel)]).toJson(),
        GetChannelTopicsResult(topics: []).toJson(),
      ]);

      expireEventQueue();
      await tester.pump();
      await tester.pump(Duration.zero);

      final newStore = testBinding.globalStore.perAccountSync(store.accountId)!;
      check(newStore).not((it) => it.identicalTo(store));
      check(state).controller.isA<StreamComposeBoxController>()
        .topic.text.equals('some topic');

      await newStore.handleEvent(eg.channelUpdateEvent(newStore.streams[channel.streamId]!,
        property: ChannelPropertyName.topicsPolicy,
        value: ChannelTopicsPolicy.emptyTopicOnly));
      await tester.pump(Duration.zero);
      check(state).controller.isA<StreamComposeBoxController>()
        .topic.text.equals('');
    });

    testWidgets('topic input cleared if empty topic only policy set while disconnected', (tester) async {
      final channel = eg.stream(topicsPolicy: .allowEmptyTopic);
      final subscription = eg.subscription(channel);
      final narrow = ChannelNarrow(channel.streamId);
      await prepareComposeBox(tester,
        narrow: narrow,
        subscriptions: [subscription]);

      await enterTopic(tester, narrow: narrow, topic: 'some topic');
      check(state).controller.isA<StreamComposeBoxController>()
        .topic.text.equals('some topic');

      // For the message-list fetch and the topic-autocomplete refetch.
      prepareNewConnection([
        eg.newestGetMessagesResult(foundOldest: true,
          messages: [eg.streamMessage(stream: channel, topic: '')]).toJson(),
        GetChannelTopicsResult(topics: []).toJson(),
      ]);

      testBinding.globalStore.loadPerAccountDuration = const Duration(seconds: 1);
      expireEventQueue();
      await tester.pump();

      // The policy changes while disconnected, mid-reload. The reload's snapshot
      // will already reflect it, and no event about it will ever arrive.
      subscription.topicsPolicy = ChannelTopicsPolicy.emptyTopicOnly;
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(Duration.zero);

      final newStore = testBinding.globalStore.perAccountSync(store.accountId)!;
      check(newStore).not((it) => it.identicalTo(store));
      check(state).controller.isA<StreamComposeBoxController>()
        .topic.text.equals('');
    });
  });

  /// Starts an edit interaction from the action sheet's 'Edit message' button.
  ///
  /// The fetch-raw-content request is prepared with [delay] (default 1s).
  Future<void> startEditInteractionFromActionSheet(
    WidgetTester tester, {
    required int messageId,
    String originalRawContent = 'foo',
    Duration delay = const Duration(seconds: 1),
    bool fetchShouldSucceed = true,
  }) async {
    await tester.longPress(find.byWidgetPredicate((widget) =>
      widget is MessageWithPossibleSender && widget.item.message.id == messageId));
    // sheet appears onscreen; default duration of bottom-sheet enter animation
    await tester.pump(const Duration(milliseconds: 250));
    final findEditButton = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byIcon(ZulipIcons.edit, skipOffstage: false));
    await tester.ensureVisible(findEditButton);
    if (fetchShouldSucceed) {
      connection.prepare(delay: delay,
        json: GetMessageResult(message: eg.streamMessage(content: originalRawContent)).toJson());
    } else {
      connection.prepare(apiException: eg.apiBadRequest(), delay: delay);
    }
    await tester.tap(findEditButton);
    await tester.pump();
    await tester.pump();
    connection.takeRequests();
  }

  Future<void> expectAndHandleDiscardConfirmation(
    WidgetTester tester, {
    required String expectedMessage,
    required bool shouldContinue,
  }) async {
    final (actionButton, cancelButton) = checkSuggestedActionDialog(tester,
      expectedTitle: 'Discard the message you’re writing?',
      expectedMessage: expectedMessage,
      expectDestructiveActionButton: true,
      expectedActionButtonText: 'Discard');
    if (shouldContinue) {
      await tester.tap(find.byWidget(actionButton));
    } else {
      await tester.tap(find.byWidget(cancelButton));
    }
  }

  group('restoreMessageNotSent', () {
    final channel = eg.stream();
    final topic = 'topic';
    final topicNarrow = eg.topicNarrow(channel.streamId, topic);

    final failedMessageContent = 'failed message';
    final failedMessageFinder = find.widgetWithText(
      OutboxMessageWithPossibleSender, failedMessageContent, skipOffstage: true);

    Future<void> prepareMessageNotSent(WidgetTester tester, {
      required Narrow narrow,
      List<User> otherUsers = const [],
    }) async {
      TypingNotifier.debugEnable = false;
      addTearDown(TypingNotifier.debugReset);
      await prepareComposeBox(tester,
        narrow: narrow,
        subscriptions: [eg.subscription(channel)],
        otherUsers: otherUsers);

      if (narrow is ChannelNarrow) {
        connection.prepare(json: GetChannelTopicsResult(topics: []).toJson());
        await enterTopic(tester, narrow: narrow, topic: topic);
      }
      await enterContent(tester, failedMessageContent);
      connection.prepare(httpException: SocketException('error'));
      await tester.tap(find.byIcon(ZulipIcons.send));
      await tester.pump(Duration.zero);
      check(state).controller.content.text.equals('');

      await tester.tap(find.byWidget(checkErrorDialog(tester,
        expectedTitle: 'Message not sent')));
      await tester.pump();
      check(failedMessageFinder).findsOne();
    }

    testWidgets('restore content in DM narrow', (tester) async {
      final dmNarrow = DmNarrow.withUser(
        eg.otherUser.userId, selfUserId: eg.selfUser.userId);
      await prepareMessageNotSent(tester, narrow: dmNarrow, otherUsers: [eg.otherUser]);

      await tester.tap(failedMessageFinder);
      await tester.pump();
      check(state).controller
        ..content.text.equals(failedMessageContent)
        ..contentFocusNode.hasFocus.isTrue();
    });

    testWidgets('restore content in topic narrow', (tester) async {
      await prepareMessageNotSent(tester, narrow: topicNarrow);

      await tester.tap(failedMessageFinder);
      await tester.pump();
      check(state).controller
        ..content.text.equals(failedMessageContent)
        ..contentFocusNode.hasFocus.isTrue();
    });

    testWidgets('restore content and topic in channel narrow', (tester) async {
      final channelNarrow = ChannelNarrow(channel.streamId);
      await prepareMessageNotSent(tester, narrow: channelNarrow);

      await tester.enterText(topicInputFinder, 'topic before restoring');
      check(state).controller.isA<StreamComposeBoxController>()
        ..topic.text.equals('topic before restoring')
        ..content.text.isNotNull().isEmpty();

      await tester.tap(failedMessageFinder);
      await tester.pump();
      check(state).controller.isA<StreamComposeBoxController>()
        ..topic.text.equals(topic)
        ..content.text.equals(failedMessageContent)
        ..contentFocusNode.hasFocus.isTrue();
    });

    testWidgets('restore content but not topic in channel narrow with emptyTopicOnly policy', (tester) async {
      // Regression test for: https://github.com/zulip/zulip-flutter/pull/2340#pullrequestreview-4666573105
      final channelNarrow = ChannelNarrow(channel.streamId);
      await prepareMessageNotSent(tester, narrow: channelNarrow);

      await tester.enterText(topicInputFinder, 'topic before restoring');
      check(state).controller.isA<StreamComposeBoxController>()
        ..topic.text.equals('topic before restoring')
        ..content.text.isNotNull().isEmpty();

      await store.handleEvent(eg.channelUpdateEvent(store.streams[channel.streamId]!,
        property: ChannelPropertyName.topicsPolicy,
        value: ChannelTopicsPolicy.emptyTopicOnly));
      await tester.pump(Duration.zero);

      await tester.tap(failedMessageFinder);
      await tester.pump();
      check(state).controller.isA<StreamComposeBoxController>()
        ..topic.text.equals('')
        ..content.text.equals(failedMessageContent)
        ..contentFocusNode.hasFocus.isTrue();
    });

    Future<void> expectAndHandleDiscardForMessageNotSentConfirmation(
      WidgetTester tester, {
      required bool shouldContinue,
    }) {
      return expectAndHandleDiscardConfirmation(tester,
        expectedMessage: 'When you restore an unsent message, the content that was previously in the compose box is discarded.',
        shouldContinue: shouldContinue);
    }

    testWidgets('interrupting new-message compose: proceed through confirmation dialog', (tester) async {
      await prepareMessageNotSent(tester, narrow: topicNarrow);
      await enterContent(tester, 'composing something');

      await tester.tap(failedMessageFinder);
      await tester.pump();
      check(state).controller.content.text.equals('composing something');

      await expectAndHandleDiscardForMessageNotSentConfirmation(tester,
        shouldContinue: true);
      await tester.pump();
      check(state).controller.content.text.equals(failedMessageContent);
    });

    testWidgets('interrupting new-message compose: cancel confirmation dialog', (tester) async {
      await prepareMessageNotSent(tester, narrow: topicNarrow);
      await enterContent(tester, 'composing something');

      await tester.tap(failedMessageFinder);
      await tester.pump();
      check(state).controller.content.text.equals('composing something');

      await expectAndHandleDiscardForMessageNotSentConfirmation(tester,
        shouldContinue: false);
      await tester.pump();
      check(state).controller.content.text.equals('composing something');
    });

    testWidgets('interrupting message edit: proceed through confirmation dialog', (tester) async {
      await prepareMessageNotSent(tester, narrow: topicNarrow);

      final messageToEdit = eg.streamMessage(
        sender: eg.selfUser, stream: channel, topic: topic,
        content: 'message to edit');
      await store.addMessage(messageToEdit);
      await tester.pump();

      await startEditInteractionFromActionSheet(tester, messageId: messageToEdit.id,
        originalRawContent: 'message to edit',
        delay: Duration.zero);
      await tester.pump(const Duration(milliseconds: 250)); // bottom-sheet animation

      await tester.tap(failedMessageFinder);
      await tester.pump();
      check(state).controller.content.text.equals('message to edit');

      await expectAndHandleDiscardForMessageNotSentConfirmation(tester,
        shouldContinue: true);
      await tester.pump();
      check(state).controller.content.text.equals(failedMessageContent);
    });

    testWidgets('interrupting message edit: cancel confirmation dialog', (tester) async {
      await prepareMessageNotSent(tester, narrow: topicNarrow);

      final messageToEdit = eg.streamMessage(
        sender: eg.selfUser, stream: channel, topic: topic,
        content: 'message to edit');
      await store.addMessage(messageToEdit);
      await tester.pump();

      await startEditInteractionFromActionSheet(tester, messageId: messageToEdit.id,
        originalRawContent: 'message to edit',
        delay: Duration.zero);
      await tester.pump(const Duration(milliseconds: 250)); // bottom-sheet animation

      await tester.tap(failedMessageFinder);
      await tester.pump();
      check(state).controller.content.text.equals('message to edit');

      await expectAndHandleDiscardForMessageNotSentConfirmation(tester,
        shouldContinue: false);
      await tester.pump();
      check(state).controller.content.text.equals('message to edit');
    });
  });

  group('edit message', () {
    final channel = eg.stream();
    final topic = 'topic';
    final message = eg.streamMessage(sender: eg.selfUser, stream: channel, topic: topic);
    final dmMessage = eg.dmMessage(from: eg.selfUser, to: [eg.otherUser]);

    final channelNarrow = ChannelNarrow(channel.streamId);
    final topicNarrow = eg.topicNarrow(channel.streamId, topic);
    final dmNarrow = DmNarrow.ofMessage(dmMessage, selfUserId: eg.selfUser.userId);

    Message msgInNarrow(Narrow narrow) {
      final List<Message> messages = [message, dmMessage];
      return messages.where(
        // TODO(#1667) will be null in a search narrow; remove `!`.
        (m) => narrow.containsMessage(m)!
      ).single;
    }

    int msgIdInNarrow(Narrow narrow) => msgInNarrow(narrow).id;

    Future<void> prepareEditMessage(WidgetTester tester, {required Narrow narrow}) async {
      MessageStoreImpl.debugOutboxEnable = false;
      addTearDown(MessageStoreImpl.debugReset);
      await prepareComposeBox(tester,
        narrow: narrow,
        otherUsers: [eg.otherUser],
        subscriptions: [eg.subscription(channel)]);
      await store.addMessages([message, dmMessage]);
      await tester.pump(); // message list updates
    }

    Future<void> takeErrorDialogAndPump(WidgetTester tester) async {
      final errorDialog = checkErrorDialog(tester, expectedTitle: 'Message not saved');
      await tester.tap(find.byWidget(errorDialog));
      await tester.pump();
    }

    /// Check that the compose box is in the "Preparing…" state,
    /// awaiting the fetch-raw-content request.
    Future<void> checkAwaitingRawMessageContent(WidgetTester tester) async {
      check(state.controller)
        .isA<EditMessageComposeBoxController>()
        ..originalRawContent.isNull()
        ..content.value.text.equals('');
      check(tester.widget(contentInputFinder))
        .isA<TextField>()
        .decoration.isNotNull().hintText.equals('Preparing…');
      checkContentInputValue(tester, '');

      // Controls are disabled
      await tester.tap(find.byIcon(ZulipIcons.attach_file), warnIfMissed: false);
      await tester.pump();
      check(testBinding.takePickFilesCalls()).isEmpty();

      // Save button is disabled
      final lastRequest = connection.lastRequest;
      await tester.tap(
        find.widgetWithText(ZulipWebUiKitButton, 'Save'), warnIfMissed: false);
      await tester.pump(Duration.zero);
      checkNoDialog(tester);
      check(connection.lastRequest).equals(lastRequest);
    }

    /// Starts an interaction by tapping a failed edit in the message list.
    Future<void> startInteractionFromRestoreFailedEdit(
      WidgetTester tester, {
      required int messageId,
      String originalRawContent = 'foo',
      String newContent = 'bar',
    }) async {
      await startEditInteractionFromActionSheet(tester,
        messageId: messageId, originalRawContent: originalRawContent);
      await tester.pump(Duration(seconds: 1)); // raw-content request
      await enterContent(tester, newContent);

      connection.prepare(apiException: eg.apiBadRequest());
      await tester.tap(find.widgetWithText(ZulipWebUiKitButton, 'Save'));
      await tester.pump(Duration.zero);
      await takeErrorDialogAndPump(tester);
      await tester.tap(find.text('EDIT NOT SAVED'));
      await tester.pump();
      connection.takeRequests();
    }

    void checkRequest(int messageId, {
      required String prevContent,
      required String content,
    }) {
      final prevContentSha256 = sha256.convert(utf8.encode(prevContent)).toString();
      check(connection.takeRequests()).single.isA<http.Request>()
        ..method.equals('PATCH')
        ..url.path.equals('/api/v1/messages/$messageId')
        ..bodyFields.deepEquals({
          'prev_content_sha256': prevContentSha256,
          'content': content,
        });
    }

    /// Check that the compose box is not in editing mode.
    void checkNotInEditingMode(WidgetTester tester, {
      required Narrow narrow,
      String expectedContentText = '',
    }) {
      switch (narrow) {
        case ChannelNarrow():
          check(state.controller)
            .isA<StreamComposeBoxController>()
            .content.value.text.equals(expectedContentText);
        case TopicNarrow():
        case DmNarrow():
          check(state.controller)
            .isA<FixedDestinationComposeBoxController>()
            .content.value.text.equals(expectedContentText);
        default:
          throw StateError('unexpected narrow type');
      }
      checkContentInputValue(tester, expectedContentText);
    }

    /// Check whether the message in the message list says "SAVING EDIT…".
    ///
    /// This state is tested more thoroughly
    /// in test/widgets/message_list_test.dart, naturally.
    void checkEditInProgressInMsglist(WidgetTester tester,
        {required int messageId, required bool expected}) {
      final messageFinder = find.byWidgetPredicate((widget) =>
        widget is MessageWithPossibleSender && widget.item.message.id == messageId);

      check(find.descendant(
        of: messageFinder,
        matching: find.text('SAVING EDIT…'),
      ).evaluate().length).equals(expected ? 1 : 0);
    }

    void testSmoke({required Narrow narrow, required _EditInteractionStart start}) {
      testWidgets('smoke: $narrow, ${start.message()}', (tester) async {
        await prepareEditMessage(tester, narrow: narrow);
        checkNotInEditingMode(tester, narrow: narrow);

        final messageId = msgIdInNarrow(narrow);
        switch (start) {
          case _EditInteractionStart.actionSheet:
            await startEditInteractionFromActionSheet(tester,
              messageId: messageId,
              originalRawContent: 'foo');
            await checkAwaitingRawMessageContent(tester);
            await tester.pump(Duration(seconds: 1)); // fetch-raw-content request
            checkContentInputValue(tester, 'foo');
          case _EditInteractionStart.restoreFailedEdit:
            await startInteractionFromRestoreFailedEdit(tester,
              messageId: messageId,
              originalRawContent: 'foo',
              newContent: 'bar');
            checkContentInputValue(tester, 'bar');
        }

        // Now that we have the raw content, check the input is interactive
        // but no typing notifications are sent…
        check(TypingNotifier.debugEnable).isTrue();
        check(state).controller.contentFocusNode.hasFocus.isTrue();
        await enterContent(tester, 'some new content');
        check(connection.takeRequests()).isEmpty();

        // …and the upload buttons work.
        testBinding.pickFilesResult = [
          XFile.fromData(utf8.encode('asdf'), path: 'file.jpg')];
        connection.prepare(json:
          UploadFileResult(url: '/path/file.jpg').toJson());
        await tester.tap(find.byIcon(ZulipIcons.attach_file), warnIfMissed: false);
        await tester.pump(Duration.zero);
        checkNoDialog(tester);
        check(testBinding.takePickFilesCalls()).length.equals(1);
        connection.takeRequests(); // upload request

        // TODO could also check that quote-and-reply and autocomplete work
        //   (but as their own test cases, for a single narrow and start)

        // Save; check that the request is made and the compose box resets.
        connection.prepare(json: UpdateMessageResult().toJson());
        await tester.tap(find.widgetWithText(ZulipWebUiKitButton, 'Save'));
        checkRequest(messageId,
          prevContent: 'foo', content: 'some new content[file.jpg](/path/file.jpg)');
        await tester.pump(Duration.zero);
        checkNotInEditingMode(tester, narrow: narrow);

        // We'll say "SAVING EDIT…" in the message list until the event arrives.
        // (No need to make the event arrive here; message-list tests do that.)
        checkEditInProgressInMsglist(tester, messageId: messageId, expected: true);
      });
    }
    testSmoke(narrow: channelNarrow, start: _EditInteractionStart.actionSheet);
    testSmoke(narrow: topicNarrow,   start: _EditInteractionStart.actionSheet);
    testSmoke(narrow: dmNarrow,      start: _EditInteractionStart.actionSheet);
    testSmoke(narrow: channelNarrow, start: _EditInteractionStart.restoreFailedEdit);
    testSmoke(narrow: topicNarrow,   start: _EditInteractionStart.restoreFailedEdit);
    testSmoke(narrow: dmNarrow,      start: _EditInteractionStart.restoreFailedEdit);

    Future<void> expectAndHandleDiscardForEditConfirmation(WidgetTester tester, {
      required bool shouldContinue,
    }) {
      return expectAndHandleDiscardConfirmation(tester,
        expectedMessage: 'When you edit a message, the content that was previously in the compose box is discarded.',
        shouldContinue: shouldContinue);
    }

    // Test the "Discard…?" confirmation dialog when you tap "Edit message" in
    // the action sheet but there's text in the compose box for a new message.
    void testInterruptComposingFromActionSheet({required Narrow narrow}) {
      testWidgets('interrupting new-message compose: $narrow', (tester) async {
        TypingNotifier.debugEnable = false;
        addTearDown(TypingNotifier.debugReset);

        final messageId = msgIdInNarrow(narrow);
        await prepareEditMessage(tester, narrow: narrow);
        checkNotInEditingMode(tester, narrow: narrow);

        await enterContent(tester, 'composing new message');

        // Expect confirmation dialog; tap Cancel
        await startEditInteractionFromActionSheet(tester, messageId: messageId);
        await expectAndHandleDiscardForEditConfirmation(tester, shouldContinue: false);
        check(connection.takeRequests()).isEmpty();
        // fetch-raw-content request wasn't actually sent;
        // take back its prepared response
        connection.clearPreparedResponses();

        // Twiddle the input to make sure it still works
        checkNotInEditingMode(tester,
          narrow: narrow, expectedContentText: 'composing new message');
        await enterContent(tester, 'composing new message…');
        checkContentInputValue(tester, 'composing new message…');

        // Try again, but this time tap Discard and expect to enter an edit session
        await startEditInteractionFromActionSheet(tester,
          messageId: messageId, originalRawContent: 'foo');
        await expectAndHandleDiscardForEditConfirmation(tester, shouldContinue: true);
        await tester.pump();
        await checkAwaitingRawMessageContent(tester);
        await tester.pump(Duration(seconds: 1)); // fetch-raw-content request
        check(connection.takeRequests()).length.equals(1);
        checkContentInputValue(tester, 'foo');
        await enterContent(tester, 'bar');

        // Save; check that the request is made and the compose box resets.
        connection.prepare(json: UpdateMessageResult().toJson());
        await tester.tap(find.widgetWithText(ZulipWebUiKitButton, 'Save'));
        checkRequest(messageId, prevContent: 'foo', content: 'bar');
        await tester.pump(Duration.zero);
        checkNotInEditingMode(tester, narrow: narrow);
      });
    }
    // Cover multiple narrows, checking that the Discard button resets the state
    // correctly for each one.
    testInterruptComposingFromActionSheet(narrow: channelNarrow);
    testInterruptComposingFromActionSheet(narrow: topicNarrow);
    testInterruptComposingFromActionSheet(narrow: dmNarrow);

    // Test the "Discard…?" confirmation dialog when you want to restore
    // a failed edit but there's text in the compose box for a new message.
    void testInterruptComposingFromFailedEdit({required Narrow narrow}) {
      testWidgets('interrupting new-message compose by tapping failed edit to restore: $narrow', (tester) async {
        TypingNotifier.debugEnable = false;
        addTearDown(TypingNotifier.debugReset);

        final messageId = msgIdInNarrow(narrow);
        await prepareEditMessage(tester, narrow: narrow);

        await startEditInteractionFromActionSheet(tester,
          messageId: messageId, originalRawContent: 'foo');
        await tester.pump(Duration(seconds: 1)); // raw-content request
        await enterContent(tester, 'bar');

        connection.prepare(apiException: eg.apiBadRequest());
        await tester.tap(find.widgetWithText(ZulipWebUiKitButton, 'Save'));
        connection.takeRequests();
        await tester.pump(Duration.zero);
        await takeErrorDialogAndPump(tester);
        checkNotInEditingMode(tester, narrow: narrow);
        check(find.text('EDIT NOT SAVED')).findsOne();

        await enterContent(tester, 'composing new message');

        // Expect confirmation dialog; tap Cancel
        await tester.tap(find.text('EDIT NOT SAVED'));
        await tester.pump();
        await expectAndHandleDiscardForEditConfirmation(tester, shouldContinue: false);
        checkNotInEditingMode(tester,
          narrow: narrow, expectedContentText: 'composing new message');

        // Twiddle the input to make sure it still works
        await enterContent(tester, 'composing new message…');

        // Try again, but this time tap Discard and expect to enter edit session
        await tester.tap(find.text('EDIT NOT SAVED'));
        await tester.pump();
        await expectAndHandleDiscardForEditConfirmation(tester, shouldContinue: true);
        await tester.pump();
        checkContentInputValue(tester, 'bar');
        await enterContent(tester, 'baz');

        // Save; check that the request is made and the compose box resets.
        connection.prepare(json: UpdateMessageResult().toJson());
        await tester.tap(find.widgetWithText(ZulipWebUiKitButton, 'Save'));
        checkRequest(messageId, prevContent: 'foo', content: 'baz');
        await tester.pump(Duration.zero);
        checkNotInEditingMode(tester, narrow: narrow);
      });
    }
    // (So tests run faster, skip some narrows that are already covered above.)
    testInterruptComposingFromFailedEdit(narrow: channelNarrow);
    // testInterruptComposingFromFailedEdit(narrow: topicNarrow);
    // testInterruptComposingFromFailedEdit(narrow: dmNarrow);

    // TODO also test:
    //   - Restore a failed edit, but when there's compose input for an edit-
    //     message session. (The failed edit would be for a different message,
    //     or else started from a different MessageListPage.)

    void testFetchRawContentFails({required Narrow narrow}) {
      final description = 'fetch-raw-content fails: $narrow';
      testWidgets(description, (tester) async {
        await prepareEditMessage(tester, narrow: narrow);
        checkNotInEditingMode(tester, narrow: narrow);

        final messageId = msgIdInNarrow(narrow);
        await startEditInteractionFromActionSheet(tester,
          messageId: messageId,
          originalRawContent: 'foo',
          fetchShouldSucceed: false);
        await checkAwaitingRawMessageContent(tester);
        await tester.pump(Duration(seconds: 1)); // fetch-raw-content request
        checkErrorDialog(tester, expectedTitle: 'Could not edit message');
        checkNotInEditingMode(tester, narrow: narrow);
      });
    }
    // Skip some narrows so the tests run faster;
    // the codepaths to be tested are basically the same.
    // testFetchRawContentFails(narrow: channelNarrow);
    testFetchRawContentFails(narrow: topicNarrow);
    // testFetchRawContentFails(narrow: dmNarrow);

    /// Test that an edit session is really cleared by the Cancel button.
    ///
    /// If `start: _EditInteractionStart.actionSheet` (the default),
    /// pass duringFetchRawContentRequest to control whether the Cancel button
    /// is tapped during (true) or after (false) the fetch-raw-content request.
    ///
    /// If `start: _EditInteractionStart.restoreFailedEdit`,
    /// don't pass duringFetchRawContentRequest.
    void testCancel({
      required Narrow narrow,
      _EditInteractionStart start = _EditInteractionStart.actionSheet,
      bool? duringFetchRawContentRequest,
    }) {
      final description = StringBuffer()..write('tap Cancel ');
      switch (start) {
        case _EditInteractionStart.actionSheet:
          assert(duringFetchRawContentRequest != null);
          description
            ..write(duringFetchRawContentRequest! ? 'during ' : 'after ')
            ..write('fetch-raw-content request: ');
        case _EditInteractionStart.restoreFailedEdit:
          assert(duringFetchRawContentRequest == null);
          description.write('when editing from a restored failed edit: ');
      }
      description.write('$narrow');
      testWidgets(description.toString(), (tester) async {
        await prepareEditMessage(tester, narrow: narrow);
        checkNotInEditingMode(tester, narrow: narrow);

        final messageId = msgIdInNarrow(narrow);
        switch (start) {
          case _EditInteractionStart.actionSheet:
            await startEditInteractionFromActionSheet(tester,
              messageId: messageId, delay: Duration(seconds: 5));
            await checkAwaitingRawMessageContent(tester);
            await tester.pump(duringFetchRawContentRequest!
              ? Duration(milliseconds: 500)
              : Duration(seconds: 5));
          case _EditInteractionStart.restoreFailedEdit:
            await startInteractionFromRestoreFailedEdit(tester,
              messageId: messageId,
              newContent: 'bar');
            checkContentInputValue(tester, 'bar');
        }

        await tester.tap(find.widgetWithText(ZulipWebUiKitButton, 'Cancel'));
        await tester.pump();
        checkNotInEditingMode(tester, narrow: narrow);

        // We've canceled the previous edit session, so we should be able to
        // do a new edit-message session…
        await startEditInteractionFromActionSheet(tester,
          messageId: messageId, originalRawContent: 'foo');
        await checkAwaitingRawMessageContent(tester);
        await tester.pump(Duration(seconds: 1)); // fetch-raw-content request
        checkContentInputValue(tester, 'foo');
        await enterContent(tester, 'qwerty');
        connection.prepare(json: UpdateMessageResult().toJson());
        await tester.tap(find.widgetWithText(ZulipWebUiKitButton, 'Save'));
        checkRequest(messageId, prevContent: 'foo', content: 'qwerty');
        await tester.pump(Duration.zero);
        checkNotInEditingMode(tester, narrow: narrow);

        // …or send a new message.
        connection.prepare(json: {}); // for typing-start request
        connection.prepare(json: {}); // for typing-stop request
        await enterContent(tester, 'new message to send');
        state.controller.contentFocusNode.unfocus();
        await tester.pump();
        check(connection.takeRequests()).deepEquals(<Condition<Object?>>[
          (it) => it.isA<http.Request>()
            ..method.equals('POST')..url.path.equals('/api/v1/typing'),
          (it) => it.isA<http.Request>()
            ..method.equals('POST')..url.path.equals('/api/v1/typing')]);
        if (narrow is ChannelNarrow) {
          await enterTopic(tester, narrow: narrow, topic: topic);
        }
        await tester.pump();
        await tapSendButton(tester);
        check(connection.takeRequests()).single.isA<http.Request>()
          ..method.equals('POST')
          ..url.path.equals('/api/v1/messages');
        checkContentInputValue(tester, '');

        if (start == _EditInteractionStart.actionSheet && duringFetchRawContentRequest!) {
          // Await the fetch-raw-content request from the canceled edit session;
          // its completion shouldn't affect anything.
          await tester.pump(Duration(seconds: 5));
        }
        checkNotInEditingMode(tester, narrow: narrow);
        check(connection.takeRequests()).isEmpty();
      });
    }
    // Skip some narrows so the tests run faster;
    // the codepaths to be tested are basically the same.
    testCancel(narrow: channelNarrow, duringFetchRawContentRequest: false);
    // testCancel(narrow: topicNarrow,   duringFetchRawContentRequest: false);
    testCancel(narrow: dmNarrow,      duringFetchRawContentRequest: false);
    // testCancel(narrow: channelNarrow, duringFetchRawContentRequest: true);
    testCancel(narrow: topicNarrow,   duringFetchRawContentRequest: true);
    // testCancel(narrow: dmNarrow,      duringFetchRawContentRequest: true);
    testCancel(narrow: channelNarrow, start: _EditInteractionStart.restoreFailedEdit);
    // testCancel(narrow: topicNarrow,   start: _EditInteractionStart.restoreFailedEdit);
    // testCancel(narrow: dmNarrow,      start: _EditInteractionStart.restoreFailedEdit);

    testWidgets('if channel is unsubscribed, refresh on message-edit success', (tester) async {
      // Regression test for the "first buggy behavior"
      // in https://github.com/zulip/zulip-flutter/issues/1798 .

      final channel = eg.stream();
      final narrow = ChannelNarrow(channel.streamId);
      final message = eg.streamMessage(stream: channel, sender: eg.selfUser);

      await prepareComposeBox(tester, narrow: narrow, streams: [channel]);
      await store.addMessages([message]);
      check(store.subscriptions[channel.streamId]).isNull();
      await tester.pump(); // message list updates

      await startEditInteractionFromActionSheet(tester,
        messageId: message.id, originalRawContent: 'foo');
      await tester.pump(Duration(seconds: 1)); // fetch-raw-content request
      checkContentInputValue(tester, 'foo');

      final newMarkdownContent = ContentExample.emojiUnicode.markdown!;
      await enterContent(tester, newMarkdownContent);

      connection.prepare(json: UpdateMessageResult().toJson(), delay: Duration(seconds: 1));
      await tester.tap(find.widgetWithText(ZulipWebUiKitButton, 'Save'));
      await tester.pump(Duration(milliseconds: 500));
      checkRequest(message.id, prevContent: 'foo', content: newMarkdownContent);

      final updatedMessage =
        Message.fromJson(message.toJson()..['content'] = ContentExample.emojiUnicode.html);
      connection.prepare(json: eg.newestGetMessagesResult(
        foundOldest: true, messages: [updatedMessage]).toJson());
      await tester.pump(Duration(milliseconds: 500));
      check(connection.lastRequest).isA<http.Request>()
        ..method.equals('GET')
        ..url.path.equals('/api/v1/messages')
        ..url.queryParameters.deepEquals({
          'narrow': jsonEncode(resolveApiNarrowForServer(
            narrow.apiEncode(), connection.zulipFeatureLevel!)),
          'anchor': '${message.id}',
          'num_before': '100',
          'num_after': '100',
          'allow_empty_topic_name': 'true',
        });
      check(find.descendant(
        of: find.byType(MessageWithPossibleSender),
        matching: find.text(ContentExample.emojiUnicode.expectedText!))
      ).findsOne();
      // Regression coverage for the "third buggy behavior"
      // in https://github.com/zulip/zulip-flutter/issues/1798 .
      checkEditInProgressInMsglist(tester, messageId: message.id, expected: false);
    });
  });
}

/// How the edit interaction is started:
/// from the action sheet, or by restoring a failed edit.
enum _EditInteractionStart {
  actionSheet,
  restoreFailedEdit;

  String message() {
    return switch (this) {
      _EditInteractionStart.actionSheet => 'from action sheet',
      _EditInteractionStart.restoreFailedEdit => 'from restoring a failed edit',
    };
  }
}

/// An [XFile] whose contents can't be read, as when the underlying file
/// has gone missing from the filesystem.
class _UnreadableXFile extends XFile {
  _UnreadableXFile(super.path);

  @override
  Future<int> length() async =>
    throw PathNotFoundException(path, const OSError());
}

import 'package:checks/checks.dart';
import 'package:test/scaffolding.dart';
import 'package:zulip/api/model/events.dart';
import 'package:zulip/api/model/model.dart';

import '../example_data.dart' as eg;
import 'binding.dart';
import 'test_store.dart';

void main() {
  TestZulipBinding.ensureInitialized();

  test('topic edits replace links and an empty list removes them', () async {
    final store = eg.store();
    addTearDown(store.dispose);
    final message = eg.streamMessage(topic: 'old #1',
      topicLinks: [TopicLink(text: '#1', url: 'https://example.com/1')]);
    await store.addMessage(message);
    final event = eg.updateMessageEventMoveFrom(origMessages: [message], newTopic: TopicName('new #2')).toJson();
    event.addAll({'stream_id': message.streamId, 'orig_subject': 'old #1',
      'subject': 'new #2', 'propagate_mode': 'change_one'});
    event['topic_links'] = [{'text': '#2', 'url': 'https://example.com/2'}];
    await store.handleEvent(UpdateMessageEvent.fromJson(event));
    check(message.topic.apiName).equals('new #2');
    check(message.topicLinks.single.text).equals('#2');
    final edit = eg.updateMessageEditEvent(message).toJson();
    edit['topic_links'] = <Object>[];
    await store.handleEvent(UpdateMessageEvent.fromJson(edit));
    check(message.topicLinks).isEmpty();
  });

  test('content edits retain links; a topic move without links clears old targets', () async {
    final store = eg.store();
    addTearDown(store.dispose);
    final message = eg.streamMessage(topic: 'old #1',
      topicLinks: [TopicLink(text: '#1', url: 'https://example.com/1')]);
    await store.addMessage(message);
    await store.handleEvent(eg.updateMessageEditEvent(message));
    check(message.topicLinks.single.text).equals('#1');
    await store.handleEvent(eg.updateMessageEventMoveFrom(origMessages: [message], newTopic: TopicName('no links')));
    check(message.topicLinks).isEmpty();
  });
}

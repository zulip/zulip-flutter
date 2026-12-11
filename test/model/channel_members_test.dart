import 'package:checks/checks.dart';
import 'package:test/scaffolding.dart';
import 'package:zulip/api/model/events.dart';
import 'package:zulip/model/store.dart';

import '../api/fake_api.dart';
import '../example_data.dart' as eg;
import '../fake_async.dart';
import 'binding.dart';
import 'test_store.dart';

void main() {
  TestZulipBinding.ensureInitialized();
  late PerAccountStore store;
  late FakeApiConnection connection;
  setUp(() {
    store = eg.store();
    connection = store.connection as FakeApiConnection;
  });
  tearDown(() => store.dispose());

  test('load distinct members and expose a read-only set', () async {
    connection.prepare(json: {'subscribers': [1, 2, 2]});
    await store.channelMembers.fetch(10);
    check(store.channelMembers.membersForChannel(10)).isNotNull().deepEquals([1, 2]);
    check(() => store.channelMembers.membersForChannel(10)!.add(3)).throws<UnsupportedError>();
    check(store.channelMembers.membersForChannel(11)).isNull();
  });

  test('coalesce concurrent requests and replay membership events', () => awaitFakeAsync((async) async {
    connection.prepare(delay: const Duration(seconds: 2), json: {'subscribers': [1, 2]});
    final first = store.channelMembers.fetch(10);
    final second = store.channelMembers.fetch(10);
    check(connection.takeRequests()).length.equals(1);
    await store.handleEvent(SubscriptionPeerAddEvent(id: 1, channelIds: [10], userIds: [3]));
    await store.handleEvent(SubscriptionPeerRemoveEvent(id: 2, channelIds: [10], userIds: [2]));
    async.elapse(const Duration(seconds: 2));
    await first;
    await second;
    check(store.channelMembers.membersForChannel(10)).isNotNull().deepEquals([1, 3]);
  }));

  test('update cached members without retaining other channels', () async {
    connection.prepare(json: {'subscribers': [1, 2]});
    await store.channelMembers.fetch(10);
    var notifications = 0;
    store.channelMembers.addListener(() => notifications++);
    await store.handleEvent(SubscriptionPeerAddEvent(id: 1, channelIds: [10, 11], userIds: [2, 3]));
    check(notifications).equals(1);
    check(store.channelMembers.membersForChannel(10)).isNotNull().deepEquals([1, 2, 3]);
    check(store.channelMembers.membersForChannel(11)).isNull();
    await store.handleEvent(SubscriptionPeerRemoveEvent(id: 2, channelIds: [10], userIds: [1]));
    check(store.channelMembers.membersForChannel(10)).isNotNull().deepEquals([2, 3]);
  });

  test('failed fetch can be retried', () async {
    connection.prepare(httpStatus: 400, json: {'result': 'error', 'msg': 'No access', 'code': 'BAD_REQUEST'});
    await check(store.channelMembers.fetch(10)).throws<Exception>();
    check(store.channelMembers.membersForChannel(10)).isNull();
    connection.prepare(json: {'subscribers': [4]});
    await store.channelMembers.fetch(10);
    check(store.channelMembers.membersForChannel(10)).isNotNull().deepEquals([4]);
  });

  test('track self subscribe and unsubscribe', () async {
    final channel = eg.stream();
    await store.addStream(channel);
    connection.prepare(json: {'subscribers': <int>[]});
    await store.channelMembers.fetch(channel.streamId);
    await store.addSubscription(eg.subscription(channel));
    check(store.channelMembers.membersForChannel(channel.streamId)).isNotNull().contains(store.selfUserId);
    await store.removeSubscription(channel.streamId);
    check(store.channelMembers.membersForChannel(channel.streamId)).isNotNull().isEmpty();
  });

  test('refresh replaces membership and preserves concurrent removal', () => awaitFakeAsync((async) async {
    connection.prepare(json: {'subscribers': [1, 2]});
    await store.channelMembers.fetch(10);
    connection.prepare(delay: const Duration(seconds: 1), json: {'subscribers': [1, 2, 3]});
    final refresh = store.channelMembers.fetch(10);
    await store.handleEvent(SubscriptionPeerRemoveEvent(id: 1, channelIds: [10], userIds: [2]));
    async.elapse(const Duration(seconds: 1));
    await refresh;
    check(store.channelMembers.membersForChannel(10)).isNotNull().deepEquals([1, 3]);
  }));

  test('discard fetched data after disposal', () => awaitFakeAsync((async) async {
    connection.prepare(delay: const Duration(seconds: 1), json: {'subscribers': [1]});
    final pending = store.channelMembers.fetch(10);
    store.dispose();
    async.elapse(const Duration(seconds: 1));
    await pending;
    check(store.channelMembers.membersForChannel(10)).isNull();
    // Use a fresh store for tearDown; the original was disposed during the fetch.
    store = eg.store();
  }));
}

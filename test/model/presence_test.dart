import 'package:checks/checks.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart' show TestWidgetsFlutterBinding;
import 'package:test/scaffolding.dart';
import 'package:zulip/api/model/events.dart';
import 'package:zulip/api/model/model.dart';
import 'package:zulip/model/presence.dart';

import '../api/fake_api.dart';
import '../example_data.dart' as eg;
import '../fake_async.dart';
import 'binding.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestZulipBinding.ensureInitialized();

  final now = DateTime.utc(2026, 12, 12, 10);
  final timestamp = now.millisecondsSinceEpoch ~/ 1000;
  PerUserPresence presence({int activeAgo = 0, int idleAgo = 1000}) => PerUserPresence(
    activeTimestamp: timestamp - activeAgo, idleTimestamp: timestamp - idleAgo);

  LegacyPresenceEvent legacy(int userId, PresenceStatus status, int timestamp) => LegacyPresenceEvent(
    id: 1, userId: userId, serverTimestamp: timestamp.toDouble(),
    presence: {'website': PerClientPresence(client: 'website', status: status,
      timestamp: timestamp, pushable: false)});

  test('update multiple users from simplified events and retain others', () async {
    final store = eg.store(initialSnapshot: eg.initialSnapshot(presences: {1: presence()}));
    addTearDown(store.dispose);
    var notifications = 0;
    store.presence.addListener(() => notifications++);
    await store.handleEvent(SimplifiedPresenceEvent(id: 1, presences: {
      2: presence(), 3: presence(activeAgo: 1000, idleAgo: 0),
    }));
    check(store.presence.presenceStatusForUser(1, utcNow: now)).equals(PresenceStatus.active);
    check(store.presence.presenceStatusForUser(2, utcNow: now)).equals(PresenceStatus.active);
    check(store.presence.presenceStatusForUser(3, utcNow: now)).equals(PresenceStatus.idle);
    check(notifications).equals(1);
  });

  test('retain last-active timestamp on a legacy idle event', () async {
    final store = eg.store(initialSnapshot: eg.initialSnapshot(presences: {42: presence(activeAgo: 1000)}));
    addTearDown(store.dispose);
    await store.handleEvent(legacy(42, PresenceStatus.idle, timestamp));
    check(store.presence.presenceStatusForUser(42, utcNow: now)).equals(PresenceStatus.idle);
    check(store.presence.userLastActive(42)).equals(timestamp - 1000);
  });

  test('active timestamp takes priority until it expires', () async {
    final store = eg.store();
    addTearDown(store.dispose);
    await store.handleEvent(legacy(42, PresenceStatus.active, timestamp));
    await store.handleEvent(legacy(42, PresenceStatus.idle, timestamp + 10));
    check(store.presence.presenceStatusForUser(42, utcNow: now)).equals(PresenceStatus.active);
    final afterThreshold = now.add(store.serverPresenceOfflineThreshold + const Duration(seconds: 1));
    check(store.presence.presenceStatusForUser(42, utcNow: afterThreshold)).equals(PresenceStatus.idle);
    check(store.presence.presenceStatusForUser(42,
      utcNow: afterThreshold.add(const Duration(seconds: 10)))).isNull();
  });

  test('ignore old and duplicate updates without notifying', () async {
    final store = eg.store(initialSnapshot: eg.initialSnapshot(presences: {42: presence()}));
    addTearDown(store.dispose);
    var notifications = 0;
    store.presence.addListener(() => notifications++);
    await store.handleEvent(legacy(42, PresenceStatus.active, timestamp - 100));
    await store.handleEvent(SimplifiedPresenceEvent(id: 1, presences: {42: presence()}));
    check(store.presence.userLastActive(42)).equals(timestamp);
    check(notifications).equals(0);
  });

  test('keep event data when an older polling snapshot arrives', () async {
    final store = eg.store();
    addTearDown(store.dispose);
    await store.handleEvent(SimplifiedPresenceEvent(id: 1, presences: {42: presence()}));
    store.presence.debugHandlePresenceResponse({42: presence(activeAgo: 1000), 43: presence()});
    check(store.presence.presenceStatusForUser(42, utcNow: now)).equals(PresenceStatus.active);
    check(store.presence.presenceStatusForUser(43, utcNow: now)).equals(PresenceStatus.active);
    // A subsequent authoritative snapshot can drop users, e.g. when hidden.
    store.presence.debugHandlePresenceResponse({});
    check(store.presence.presenceStatusForUser(42, utcNow: now)).isNull();
  });

  test('keep a newly online user absent from a polling snapshot', () async {
    final store = eg.store();
    addTearDown(store.dispose);
    await store.handleEvent(legacy(42, PresenceStatus.active, timestamp));
    store.presence.debugHandlePresenceResponse({});
    check(store.presence.presenceStatusForUser(42, utcNow: now)).equals(PresenceStatus.active);
  });

  test('ignore events when presence is disabled', () async {
    final store = eg.store(initialSnapshot: eg.initialSnapshot(realmPresenceDisabled: true));
    addTearDown(store.dispose);
    await store.handleEvent(SimplifiedPresenceEvent(id: 1, presences: {42: presence()}));
    check(store.presence.presenceStatusForUser(42, utcNow: now)).isNull();
  });

  test('a delayed poll cannot erase an event received during its request', () => awaitFakeAsync((async) async {
    WidgetsBinding.instance.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final store = eg.store();
    Presence.debugEnable = true;
    addTearDown(() => Presence.debugEnable = false);
    final connection = store.connection as FakeApiConnection;
    connection.prepare(delay: const Duration(seconds: 2), json: {'presences': <String, dynamic>{}});
    store.presence.start();
    async.elapse(store.serverPresencePingInterval);
    check(connection.takeRequests()).length.equals(1);
    await store.handleEvent(SimplifiedPresenceEvent(id: 1, presences: {42: presence()}));
    async.elapse(const Duration(seconds: 2));
    check(store.presence.presenceStatusForUser(42, utcNow: now)).equals(PresenceStatus.active);
    store.dispose();
    async.elapse(store.serverPresencePingInterval);
  }));

  test('empty events do not notify', () async {
    final store = eg.store();
    addTearDown(store.dispose);
    var notifications = 0;
    store.presence.addListener(() => notifications++);
    await store.handleEvent(SimplifiedPresenceEvent(id: 1, presences: {}));
    await store.handleEvent(LegacyPresenceEvent(id: 2, userId: 42,
      serverTimestamp: timestamp.toDouble(), presence: {}));
    check(notifications).equals(0);
  });

  test('show a user online as soon as a presence event arrives', () async {
    // Regression test for https://github.com/zulip/zulip-flutter/issues/1618.
    final store = eg.store();
    addTearDown(store.dispose);
    await store.handleEvent(Event.fromJson({
      'id': 1, 'type': 'presence', 'user_id': 42, 'server_timestamp': timestamp,
      'presence': {'website': {'client': 'website', 'status': 'active',
        'timestamp': timestamp, 'pushable': false}},
    }));
    check(store.presence.presenceStatusForUser(42, utcNow: now)).equals(PresenceStatus.active);
  });
}

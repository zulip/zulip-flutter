import 'package:checks/checks.dart';
import 'package:flutter_checks/flutter_checks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zulip/api/model/events.dart';
import 'package:zulip/api/model/model.dart';
import 'package:zulip/model/store.dart';
import 'package:zulip/widgets/channel_members.dart';
import 'package:zulip/widgets/profile.dart';

import '../api/fake_api.dart';
import '../example_data.dart' as eg;
import '../model/binding.dart';
import '../model/test_store.dart';
import '../test_images.dart';
import 'test_app.dart';

void main() {
  TestZulipBinding.ensureInitialized();
  late PerAccountStore store;
  late FakeApiConnection connection;
  final alice = eg.user(fullName: 'Alice Chen', deliveryEmail: 'alice@example.com');
  final bob = eg.user(fullName: 'Bob Singh');
  final edith = eg.user(fullName: 'Édith Piaf');
  final channel = eg.stream(name: 'design');

  Future<void> prepare({List<User>? users, int? featureLevel, ZulipStream? stream}) async {
    addTearDown(testBinding.reset);
    prepareBoringImageHttpClient();
    addTearDown(() => debugNetworkImageHttpClientProvider = null);
    final selected = stream ?? channel;
    await testBinding.globalStore.add(eg.selfAccount, eg.initialSnapshot(
      zulipFeatureLevel: featureLevel, realmUsers: [eg.selfUser, ...?users], streams: [selected]));
    store = await testBinding.globalStore.perAccount(eg.selfAccount.id);
    connection = store.connection as FakeApiConnection;
  }

  Future<void> pumpPage(WidgetTester tester, {int? channelId}) async {
    await tester.pumpWidget(TestZulipApp(accountId: eg.selfAccount.id,
      child: ChannelMembersPage(channelId: channelId ?? channel.streamId)));
    await tester.pumpAndSettle();
  }

  testWidgets('show sorted members and search names and visible emails', (tester) async {
    await prepare(users: [bob, alice, edith]);
    connection.prepare(json: {'subscribers': [bob.userId, edith.userId, alice.userId]});
    await pumpPage(tester);
    check(find.text('Members of design')).findsOne();
    check(find.text('3 members')).findsOne();
    check(tester.getTopLeft(find.text(alice.fullName)).dy)
      .isLessThan(tester.getTopLeft(find.text(bob.fullName)).dy);
    await tester.enterText(find.byType(TextField), 'EDITH');
    await tester.pump();
    check(find.text(edith.fullName)).findsOne();
    check(find.text(alice.fullName)).findsNothing();
    await tester.enterText(find.byType(TextField), 'alice@');
    await tester.pump();
    check(find.text(alice.fullName)).findsOne();
    await tester.enterText(find.byType(TextField), 'nobody');
    await tester.pump();
    check(find.text('No matching members.')).findsOne();
  });

  testWidgets('open a member profile', (tester) async {
    await prepare(users: [alice]);
    connection.prepare(json: {'subscribers': [alice.userId]});
    await pumpPage(tester);
    await tester.tap(find.text(alice.fullName));
    await tester.pumpAndSettle();
    check(find.byType(ProfilePage)).findsOne();
    check(tester.widget<ProfilePage>(find.byType(ProfilePage)).userId).equals(alice.userId);
  });

  testWidgets('show loading then recover from an error', (tester) async {
    await prepare(users: [alice]);
    connection.prepare(delay: const Duration(seconds: 1), httpStatus: 400,
      json: {'result': 'error', 'code': 'BAD_REQUEST', 'msg': 'No access'});
    await tester.pumpWidget(TestZulipApp(accountId: eg.selfAccount.id,
      child: ChannelMembersPage(channelId: channel.streamId)));
    await tester.pump();
    check(find.byType(CircularProgressIndicator)).findsOne();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    check(find.text('Could not load channel members.')).findsOne();
    connection.prepare(json: {'subscribers': [alice.userId]});
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    check(find.text(alice.fullName)).findsOne();
  });

  testWidgets('update membership and names while open', (tester) async {
    await prepare(users: [alice, bob]);
    connection.prepare(json: {'subscribers': [alice.userId]});
    await pumpPage(tester);
    await store.handleEvent(SubscriptionPeerAddEvent(id: 1,
      channelIds: [channel.streamId], userIds: [bob.userId]));
    await tester.pump();
    check(find.text(bob.fullName)).findsOne();
    check(find.text('2 members')).findsOne();
    await store.handleEvent(SubscriptionPeerRemoveEvent(id: 2,
      channelIds: [channel.streamId], userIds: [alice.userId]));
    await store.handleEvent(RealmUserUpdateEvent(id: 3, userId: bob.userId, fullName: 'Robert Singh'));
    await tester.pump();
    check(find.text('Robert Singh')).findsOne();
    check(find.text(alice.fullName)).findsNothing();
    check(find.text('1 member')).findsOne();
  });

  testWidgets('empty response and inactive users', (tester) async {
    final inactive = eg.user(fullName: 'Inactive', isActive: false);
    await prepare(users: [inactive]);
    connection.prepare(json: {'subscribers': [inactive.userId]});
    await pumpPage(tester);
    check(find.text('This channel has no members.')).findsOne();
    check(find.text('0 members')).findsOne();
  });

  testWidgets('refresh the list', (tester) async {
    await prepare(users: [alice, bob]);
    connection.prepare(json: {'subscribers': [alice.userId]});
    await pumpPage(tester);
    connection.prepare(json: {'subscribers': [alice.userId, bob.userId]});
    await tester.tap(find.byTooltip('Refresh members'));
    await tester.pumpAndSettle();
    check(find.text(bob.fullName)).findsOne();
    check(find.text('2 members')).findsOne();
  });

  testWidgets('ignore an old response after switching channels', (tester) async {
    final other = eg.stream(name: 'engineering');
    await prepare(users: [alice, bob]);
    await store.addStream(other);
    connection.prepare(delay: const Duration(seconds: 2), json: {'subscribers': [alice.userId]});
    await tester.pumpWidget(TestZulipApp(accountId: eg.selfAccount.id,
      child: ChannelMembersPage(channelId: channel.streamId)));
    await tester.pump();
    connection.prepare(json: {'subscribers': [bob.userId]});
    await pumpPage(tester, channelId: other.streamId);
    check(find.text(bob.fullName)).findsOne();
    await tester.pump(const Duration(seconds: 2));
    check(find.text(alice.fullName)).findsNothing();
    check(find.text('Members of engineering')).findsOne();
  });

  testWidgets('support archived channels from feature level 480', (tester) async {
    final archived = eg.stream(isArchived: true);
    await prepare(stream: archived, featureLevel: 480, users: [alice]);
    connection.prepare(json: {'subscribers': [alice.userId]});
    await pumpPage(tester, channelId: archived.streamId);
    check(find.text(alice.fullName)).findsOne();
  });

  testWidgets('handle unknown members without enabling a missing profile', (tester) async {
    await prepare();
    connection.prepare(json: {'subscribers': [999999]});
    await pumpPage(tester);
    check(find.text('(unknown user)')).findsOne();
    await tester.tap(find.text('(unknown user)'));
    await tester.pump();
    check(find.byType(ProfilePage)).findsNothing();
  });

  testWidgets('wrap long names at larger text sizes', (tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final user = eg.user(fullName: 'A very long member name for a small screen',
      deliveryEmail: 'very-long-address@example.com');
    await prepare(users: [user]);
    connection.prepare(json: {'subscribers': [user.userId]});
    await pumpPage(tester);
    check(find.text(user.fullName)).findsOne();
    check(tester.takeException()).isNull();
  });

  testWidgets('unavailable channel does not make a request', (tester) async {
    await prepare();
    await pumpPage(tester, channelId: -1);
    check(find.text('This channel is not available.')).findsOne();
    check(connection.takeRequests()).isEmpty();
  });

  testWidgets('no archived member request before feature level 480', (tester) async {
    final archived = eg.stream(isArchived: true);
    await prepare(stream: archived, featureLevel: 479);
    await pumpPage(tester, channelId: archived.streamId);
    check(find.text('This channel is not available.')).findsOne();
    check(connection.takeRequests()).isEmpty();
  });
}

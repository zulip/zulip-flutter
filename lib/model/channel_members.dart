import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../api/model/events.dart';
import '../api/route/channels.dart';
import 'store.dart';

/// Fetched channel membership, kept current by subscription events.
class ChannelMembers extends PerAccountStoreBase with ChangeNotifier {
  ChannelMembers({required super.core});

  final Map<int, Set<int>> _members = {};
  final Map<int, Future<void>> _fetches = {};
  final Map<int, Map<int, bool>> _changesDuringFetch = {};
  bool _disposed = false;

  Set<int>? membersForChannel(int channelId) {
    final members = _members[channelId];
    return members == null ? null : UnmodifiableSetView(members);
  }

  /// Refresh membership, coalescing concurrent requests for the same channel.
  Future<void> fetch(int channelId) async {
    assert(!_disposed);
    final pending = _fetches[channelId];
    if (pending != null) return pending;
    final future = _fetch(channelId);
    _fetches[channelId] = future;
    try {
      await future;
    } finally {
      unawaited(_fetches.remove(channelId));
    }
  }

  Future<void> _fetch(int channelId) async {
    final changes = _changesDuringFetch[channelId] = {};
    try {
      final result = await getSubscribers(connection, channelId: channelId);
      if (_disposed) return;
      final members = result.subscribers.toSet();
      // Events received during the request take precedence over its snapshot.
      for (final change in changes.entries) {
        change.value ? members.add(change.key) : members.remove(change.key);
      }
      _members[channelId] = members;
      notifyListeners();
    } finally {
      _changesDuringFetch.remove(channelId);
    }
  }

  void handleSubscriptionEvent(SubscriptionEvent event) {
    switch (event) {
      case SubscriptionPeerAddEvent():
        _change(event.channelIds, event.userIds, add: true);
      case SubscriptionPeerRemoveEvent():
        _change(event.channelIds, event.userIds, add: false);
      case SubscriptionAddEvent():
        _change(event.subscriptions.map((s) => s.streamId), [selfUserId], add: true);
      case SubscriptionRemoveEvent():
        _change(event.channelIds, [selfUserId], add: false);
      case SubscriptionUpdateEvent():
        break;
    }
  }

  void _change(Iterable<int> channelIds, List<int> userIds, {required bool add}) {
    var changed = false;
    for (final channelId in channelIds) {
      for (final userId in userIds) {
        _changesDuringFetch[channelId]?[userId] = add;
        final members = _members[channelId];
        if (members == null) continue;
        changed = (add ? members.add(userId) : members.remove(userId)) || changed;
      }
    }
    if (changed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

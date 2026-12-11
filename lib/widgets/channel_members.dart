import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../generated/l10n/zulip_localizations.dart';
import '../model/autocomplete.dart';
import '../model/store.dart';
import 'app_bar.dart';
import 'button.dart';
import 'icons.dart';
import 'input.dart';
import 'page.dart';
import 'profile.dart';
import 'store.dart';
import 'text.dart';
import 'theme.dart';
import 'user.dart';

class ChannelMembersPage extends StatefulWidget {
  const ChannelMembersPage({super.key, required this.channelId});

  final int channelId;

  static AccountRoute<void> buildRoute({required BuildContext context, required int channelId}) =>
    MaterialAccountWidgetRoute(context: context, page: ChannelMembersPage(channelId: channelId));

  @override
  State<ChannelMembersPage> createState() => _ChannelMembersPageState();
}

class _ChannelMembersPageState extends State<ChannelMembersPage>
    with PerAccountStoreAwareStateMixin<ChannelMembersPage> {
  PerAccountStore? store;
  final search = TextEditingController();
  bool loading = true;
  Object? error;
  int generation = 0;

  @override
  void onNewStore() {
    store = PerAccountStoreWidget.of(context);
    unawaited(_load());
  }

  @override
  void didUpdateWidget(covariant ChannelMembersPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.channelId != widget.channelId) {
      search.clear();
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    final store = this.store!;
    final generation = ++this.generation;
    setState(() { loading = true; error = null; });
    final channel = store.streams[widget.channelId];
    if (channel == null || !store.selfCanViewChannelMembers(channel)) {
      setState(() => loading = false);
      return;
    }
    try {
      await store.channelMembers.fetch(widget.channelId);
    } catch (e) {
      if (mounted && generation == this.generation) error = e;
    } finally {
      if (mounted && generation == this.generation) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = PerAccountStoreWidget.of(context);
    final localizations = ZulipLocalizations.of(context);
    final channel = store.streams[widget.channelId];
    final available = channel != null && store.selfCanViewChannelMembers(channel);
    return PageRoot(child: Scaffold(
      appBar: ZulipAppBar(title: Text(
        localizations.channelMembersPageTitle(channel?.name ?? localizations.unknownChannelName),
        maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [if (available) IconButton(
          icon: const Icon(Icons.refresh), tooltip: localizations.channelMembersRefresh,
          onPressed: loading ? null : () => unawaited(_load()))]),
      body: !available
        ? PageBodyEmptyContentPlaceholder(header: localizations.channelMembersUnavailable)
        : loading ? const Center(child: CircularProgressIndicator())
        : error != null ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(localizations.channelMembersLoadError),
            ZulipWebUiKitButton(label: localizations.channelMembersRetry,
              onPressed: () => unawaited(_load())),
          ]))
        : ListenableBuilder(listenable: store.channelMembers,
            builder: (context, _) => _buildMembers(context, store))));
  }

  Widget _buildMembers(BuildContext context, PerAccountStore store) {
    final localizations = ZulipLocalizations.of(context);
    final designVariables = DesignVariables.of(context);
    final members = [
      for (final id in store.channelMembers.membersForChannel(widget.channelId) ?? <int>{})
        if (store.getUser(id)?.isActive != false)
          (id: id, name: store.userDisplayName(id)),
    ]..sort((a, b) {
        final byName = AutocompleteQuery.lowercaseAndStripDiacritics(a.name)
          .compareTo(AutocompleteQuery.lowercaseAndStripDiacritics(b.name));
        return byName != 0 ? byName : a.id.compareTo(b.id);
      });
    final query = AutocompleteQuery.lowercaseAndStripDiacritics(search.text.trim());
    final matches = members.where((member) =>
      AutocompleteQuery.lowercaseAndStripDiacritics(member.name).contains(query)
      || AutocompleteQuery.lowercaseAndStripDiacritics(
        store.getUser(member.id)?.deliveryEmail ?? '').contains(query)).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(padding: const EdgeInsets.all(12), child: TextField(
        controller: search, onChanged: (_) => setState(() {}),
        style: filledInputTextStyle(designVariables),
        decoration: baseFilledInputDecoration(designVariables).copyWith(
          hintText: localizations.channelMembersSearchHint,
          prefixIcon: const Icon(ZulipIcons.search)))),
      Padding(padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
        child: Text(localizations.channelMembersCount(members.length),
          style: TextStyle(color: designVariables.textMessageMuted))),
      Expanded(child: members.isEmpty
        ? PageBodyEmptyContentPlaceholder(header: localizations.channelMembersEmpty)
        : matches.isEmpty
          ? PageBodyEmptyContentPlaceholder(header: localizations.channelMembersNoMatches)
          : RefreshIndicator(onRefresh: _load, child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
              itemCount: matches.length,
              itemBuilder: (context, index) => _MemberRow(userId: matches[index].id)))),
    ]);
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.userId});

  final int userId;

  @override
  Widget build(BuildContext context) {
    final store = PerAccountStoreWidget.of(context);
    final user = store.getUser(userId);
    final designVariables = DesignVariables.of(context);
    return InkWell(
      onTap: user == null ? null : () => Navigator.push(context,
        ProfilePage.buildRoute(context: context, userId: userId)),
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(spacing: 12, children: [
          Avatar(userId: userId, size: 36, borderRadius: 4),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Flexible(child: Text(store.userDisplayName(userId), maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 17, color: designVariables.textMessage)
                  .merge(weightVariableTextStyle(context, wght: 600)))),
              UserStatusEmoji(userId: userId, size: 16,
                padding: const EdgeInsetsDirectional.only(start: 5)),
            ]),
            if (user?.deliveryEmail case final email?)
              Text(email, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 14, color: designVariables.textMessageMuted)),
          ])),
        ])));
  }
}

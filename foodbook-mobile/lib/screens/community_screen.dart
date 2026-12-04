import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../l10n/strings.dart';
import '../state/live.dart';
import '../state/providers.dart';
import '../widgets/common.dart';

/// "Where can I find…?" questions near the map centre, updated live.
class CommunityScreen extends ConsumerStatefulWidget {
  const CommunityScreen({super.key});

  @override
  ConsumerState<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends ConsumerState<CommunityScreen> {
  List<Question>? _questions;
  Object? _error;
  StreamSubscription<ChatEvent>? _sub;

  @override
  void initState() {
    super.initState();
    _load();
    _sub = ref.read(liveProvider).topic('/topic/questions').listen(_onEvent);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _onEvent(ChatEvent e) {
    final q = Question.fromJson(e.data['question'] as Map<String, dynamic>);
    final list = _questions;
    if (list == null || !mounted) return;
    setState(() {
      final i = list.indexWhere((x) => x.id == q.id);
      if (i >= 0) {
        final old = list.removeAt(i);
        list.insert(0, _keepLocal(q, old));
      } else if (e.type == 'QUESTION_CREATED') {
        list.insert(0, q);
      }
    });
  }

  /// Broadcasts are the same for everyone: keep our own "mine" and distance.
  Question _keepLocal(Question q, Question old) => Question(
        id: q.id,
        author: q.author,
        text: q.text,
        areaName: q.areaName,
        latitude: q.latitude,
        longitude: q.longitude,
        resolved: q.resolved,
        messageCount: q.messageCount,
        lastMessageAt: q.lastMessageAt,
        createdAt: q.createdAt,
        distanceKm: old.distanceKm,
        mine: old.mine,
      );

  Future<void> _load() async {
    final LatLng center = ref.read(locationProvider).value ?? ref.read(mapCenterProvider);
    try {
      final list = await ref.read(apiProvider).questions(lat: center.latitude, lng: center.longitude, radiusKm: 30);
      if (mounted) {
        setState(() {
          _questions = list;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _ask() async {
    if (!requireLogin(context, ref)) return;
    final created = await showModalBottomSheet<Question>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _AskSheet(),
    );
    if (created != null && mounted) context.push('/questions/${created.id}');
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final list = _questions;
    return Scaffold(
      appBar: AppBar(title: Text(s.askTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('ask-button'),
        onPressed: _ask,
        icon: const Icon(Icons.forum_outlined),
        label: Text(s.askButton),
      ),
      body: _error != null
          ? ErrorRetry(error: _error!, onRetry: _load)
          : list == null
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _load,
                  child: list.isEmpty
                      ? ListView(children: [Padding(padding: const EdgeInsets.all(32), child: Text(s.noQuestions, textAlign: TextAlign.center))])
                      : ListView.separated(
                          padding: const EdgeInsets.only(bottom: 88),
                          itemCount: list.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, i) {
                            final q = list[i];
                            return ListTile(
                              onTap: () => context.push('/questions/${q.id}'),
                              leading: Avatar(user: q.author),
                              title: Text(q.text, maxLines: 2, overflow: TextOverflow.ellipsis),
                              subtitle: Text([
                                q.author.displayName,
                                if (q.areaName != null) q.areaName!,
                                if (q.distanceKm != null) s.kmAway(q.distanceKm!),
                                s.timeAgo(q.lastMessageAt),
                              ].join(' · ')),
                              trailing: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                                if (q.resolved)
                                  Icon(Icons.check_circle, color: Colors.green.shade600, size: 20)
                                else
                                  const Icon(Icons.chat_bubble_outline, size: 20),
                                Text('${q.messageCount}'),
                              ]),
                            );
                          },
                        ),
                ),
    );
  }
}

class _AskSheet extends ConsumerStatefulWidget {
  const _AskSheet();

  @override
  ConsumerState<_AskSheet> createState() => _AskSheetState();
}

class _AskSheetState extends ConsumerState<_AskSheet> {
  final _text = TextEditingController();
  final _area = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    _area.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final s = S.of(context);
    if (_text.text.trim().length < 5) {
      showMessage(context, s.requiredField);
      return;
    }
    setState(() => _sending = true);
    final LatLng where = ref.read(locationProvider).value ?? ref.read(mapCenterProvider);
    try {
      final q = await ref.read(apiProvider).ask(_text.text.trim(), _area.text.trim(), where.latitude, where.longitude);
      if (mounted) Navigator.pop(context, q);
    } catch (e) {
      if (mounted) {
        setState(() => _sending = false);
        showMessage(context, s.errorText(e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(s.askTitle, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        TextField(
          key: const Key('question-text'),
          controller: _text,
          autofocus: true,
          maxLines: 3,
          maxLength: 500,
          decoration: InputDecoration(hintText: s.askHint, border: const OutlineInputBorder()),
        ),
        TextField(controller: _area, decoration: InputDecoration(labelText: s.area)),
        const SizedBox(height: 16),
        FilledButton(
          key: const Key('send-question'),
          onPressed: _sending ? null : _send,
          child: Text(s.askButton),
        ),
      ]),
    );
  }
}

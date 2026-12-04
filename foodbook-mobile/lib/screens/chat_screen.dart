import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../api/models.dart';
import '../l10n/strings.dart';
import '../state/live.dart';
import '../state/providers.dart';
import '../widgets/common.dart';

/// The chat thread of one question. New messages arrive live; after a reconnect it catches up.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, required this.questionId});

  final int questionId;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  Question? _question;
  final List<ChatMessage> _messages = [];
  Object? _error;
  PlaceSummary? _attached;
  bool _sending = false;
  bool _live = false;
  StreamSubscription<ChatEvent>? _sub;
  StreamSubscription<bool>? _connSub;

  String get _topic => '/topic/questions/${widget.questionId}';

  @override
  void initState() {
    super.initState();
    final live = ref.read(liveProvider);
    _live = live.connected;
    _sub = live.topic(_topic).listen(_onEvent);
    _connSub = live.connectedChanges.listen((connected) {
      if (!mounted) return;
      setState(() => _live = connected);
      if (connected) _catchUp();
    });
    _load();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _connSub?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final api = ref.read(apiProvider);
      final results = await Future.wait([api.question(widget.questionId), api.messages(widget.questionId)]);
      if (!mounted) return;
      setState(() {
        _question = results[0] as Question;
        _messages
          ..clear()
          ..addAll(results[1] as List<ChatMessage>);
        _error = null;
      });
      _scrollToEnd();
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _catchUp() async {
    if (_messages.isEmpty) return _load();
    try {
      final newer = await ref.read(apiProvider).messages(widget.questionId, after: _messages.last.id);
      newer.forEach(_add);
    } catch (_) {
      // the next reconnect tries again
    }
  }

  void _onEvent(ChatEvent e) {
    if (e.type == 'MESSAGE') {
      _add(ChatMessage.fromJson(e.data['message'] as Map<String, dynamic>));
    }
    final q = e.data['question'];
    if (q != null && _question != null && mounted) {
      final updated = Question.fromJson(q as Map<String, dynamic>);
      setState(() => _question = Question(
            id: updated.id,
            author: updated.author,
            text: updated.text,
            areaName: updated.areaName,
            latitude: updated.latitude,
            longitude: updated.longitude,
            resolved: updated.resolved,
            messageCount: updated.messageCount,
            lastMessageAt: updated.lastMessageAt,
            createdAt: updated.createdAt,
            mine: _question!.mine,
          ));
    }
  }

  /// Adds a message once (it can come both from our POST and from the broadcast).
  void _add(ChatMessage m) {
    if (!mounted || _messages.any((x) => x.id == m.id)) return;
    setState(() {
      _messages.add(m);
      _messages.sort((a, b) => a.id.compareTo(b.id));
    });
    _scrollToEnd();
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    if (!requireLogin(context, ref)) return;
    setState(() => _sending = true);
    try {
      final m = await ref.read(apiProvider).sendMessage(widget.questionId, text, placeId: _attached?.id);
      _input.clear();
      setState(() => _attached = null);
      _add(m);
    } catch (e) {
      if (mounted) showMessage(context, S.of(context).errorText(e));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _attachPlace() async {
    final place = await showModalBottomSheet<PlaceSummary>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _PlacePicker(),
    );
    if (place != null) setState(() => _attached = place);
  }

  Future<void> _toggleResolved() async {
    final q = _question!;
    try {
      final updated = await ref.read(apiProvider).setResolved(q.id, !q.resolved);
      if (mounted) setState(() => _question = updated);
    } catch (e) {
      if (mounted) showMessage(context, S.of(context).errorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final me = ref.watch(sessionProvider).user;
    final q = _question;
    return Scaffold(
      appBar: AppBar(
        title: Text(q?.areaName ?? s.community),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Chip(
              visualDensity: VisualDensity.compact,
              avatar: Icon(Icons.circle, size: 10, color: _live ? Colors.green : Colors.orange),
              label: Text(_live ? s.live : s.reconnecting),
            ),
          ),
          if (q != null && q.mine)
            IconButton(
              tooltip: q.resolved ? s.reopen : s.markResolved,
              icon: Icon(q.resolved ? Icons.replay : Icons.check_circle_outline),
              onPressed: _toggleResolved,
            ),
        ],
      ),
      body: _error != null
          ? ErrorRetry(error: _error!, onRetry: _load)
          : q == null
              ? const Center(child: CircularProgressIndicator())
              : Column(children: [
                  Material(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    child: ListTile(
                      leading: Avatar(user: q.author),
                      title: Text(q.text, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('${q.author.displayName} · ${s.timeAgo(q.createdAt)}'),
                      trailing: q.resolved ? Chip(label: Text(s.resolved)) : null,
                    ),
                  ),
                  Expanded(
                    child: _messages.isEmpty
                        ? Center(child: Text(s.noMessages))
                        : ListView.builder(
                            controller: _scroll,
                            padding: const EdgeInsets.all(12),
                            itemCount: _messages.length,
                            itemBuilder: (_, i) => _Bubble(message: _messages[i], mine: _messages[i].author.id == me?.id),
                          ),
                  ),
                  if (_attached != null)
                    ListTile(
                      dense: true,
                      leading: Icon(categoryIcon(_attached!.category)),
                      title: Text(_attached!.name),
                      trailing: IconButton(icon: const Icon(Icons.close), onPressed: () => setState(() => _attached = null)),
                    ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                      child: Row(children: [
                        IconButton(tooltip: s.attachPlace, onPressed: _attachPlace, icon: const Icon(Icons.add_location_alt_outlined)),
                        Expanded(
                          child: TextField(
                            key: const Key('chat-input'),
                            controller: _input,
                            minLines: 1,
                            maxLines: 4,
                            maxLength: 1000,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _send(),
                            decoration: InputDecoration(
                              hintText: s.messageHint,
                              counterText: '',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                            ),
                          ),
                        ),
                        IconButton.filled(
                          key: const Key('chat-send'),
                          onPressed: _sending ? null : _send,
                          icon: const Icon(Icons.send),
                        ),
                      ]),
                    ),
                  ),
                ]),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.mine});

  final ChatMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final scheme = Theme.of(context).colorScheme;
    final place = message.place;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: mine ? scheme.primaryContainer : scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (!mine)
              Text(message.author.displayName, style: TextStyle(fontWeight: FontWeight.bold, color: scheme.primary, fontSize: 12)),
            Text(message.text),
            if (place != null)
              Card(
                margin: const EdgeInsets.only(top: 6),
                child: ListTile(
                  dense: true,
                  onTap: () => context.push('/places/${place.id}'),
                  leading: Icon(categoryIcon(place.category), color: categoryColor(place.category)),
                  title: Text(place.name),
                  subtitle: Text([
                    if (place.rating != null) '${place.rating!.toStringAsFixed(1)}★ (${place.reviewCount})',
                    if (place.neighborhood != null) place.neighborhood!,
                  ].join(' · ')),
                  trailing: const Icon(Icons.chevron_right),
                ),
              ),
            const SizedBox(height: 2),
            Text(s.timeAgo(message.createdAt), style: const TextStyle(fontSize: 10, color: Colors.grey)),
          ]),
        ),
      ),
    );
  }
}

/// Search a place to attach to a chat message.
class _PlacePicker extends ConsumerStatefulWidget {
  const _PlacePicker();

  @override
  ConsumerState<_PlacePicker> createState() => _PlacePickerState();
}

class _PlacePickerState extends ConsumerState<_PlacePicker> {
  List<PlaceSummary> _results = const [];
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () async {
      if (q.trim().length < 2) return;
      final center = ref.read(mapCenterProvider);
      try {
        final r = await ref.read(apiProvider).search(
              filters: SearchFilters(query: q.trim()),
              lat: center.latitude,
              lng: center.longitude,
              size: 20,
            );
        if (mounted) setState(() => _results = r.items);
      } catch (_) {}
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.75,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            key: const Key('place-picker-search'),
            autofocus: true,
            onChanged: _onChanged,
            decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: s.searchHint),
          ),
        ),
        Expanded(
          child: ListView(children: [
            for (final p in _results) PlaceTile(place: p, onTap: () => Navigator.pop(context, p)),
          ]),
        ),
      ]),
    );
  }
}

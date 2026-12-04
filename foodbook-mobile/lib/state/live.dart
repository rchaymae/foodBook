import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:stomp_dart_client/stomp_dart_client.dart';

import 'providers.dart';

/// An event pushed by the server on a STOMP topic (see CommunityDtos.ChatEvent on the backend).
class ChatEvent {
  ChatEvent(this.type, this.data);

  /// MESSAGE, QUESTION_CREATED or QUESTION_UPDATED.
  final String type;
  final Map<String, dynamic> data;
}

/// One shared STOMP connection to /ws. Screens subscribe to topics; posting goes through REST.
/// The connection reconnects by itself; [connected] tells the UI whether it is live.
class LiveConnection {
  LiveConnection(String url) {
    _client = StompClient(
      config: StompConfig(
        url: url,
        reconnectDelay: const Duration(seconds: 3),
        heartbeatIncoming: const Duration(seconds: 20),
        heartbeatOutgoing: const Duration(seconds: 20),
        onConnect: (_) {
          _setConnected(true);
          for (final topic in _topics.keys) {
            _subscribe(topic);
          }
        },
        onDisconnect: (_) => _setConnected(false),
        onWebSocketDone: () => _setConnected(false),
        onWebSocketError: (_) => _setConnected(false),
        onStompError: (_) => _setConnected(false),
      ),
    );
    _client.activate();
  }

  late final StompClient _client;
  final Map<String, StreamController<ChatEvent>> _topics = {};
  final Map<String, StompUnsubscribe> _unsubscribers = {};
  final _connectedController = StreamController<bool>.broadcast();
  bool _connected = false;

  bool get connected => _connected;

  /// Emits true on (re)connect, false on disconnect: listen for true to catch up on missed messages.
  Stream<bool> get connectedChanges => _connectedController.stream;

  void _setConnected(bool value) {
    if (_connected == value) return;
    _connected = value;
    if (!value) _unsubscribers.clear();
    _connectedController.add(value);
  }

  Stream<ChatEvent> topic(String destination) {
    final controller = _topics.putIfAbsent(destination, () {
      late StreamController<ChatEvent> c;
      c = StreamController<ChatEvent>.broadcast(
        onListen: () {
          if (_client.connected) _subscribe(destination);
        },
        onCancel: () {
          _unsubscribers.remove(destination)?.call();
          _topics.remove(destination);
          c.close();
        },
      );
      return c;
    });
    return controller.stream;
  }

  void _subscribe(String destination) {
    if (_unsubscribers.containsKey(destination)) return;
    _unsubscribers[destination] = _client.subscribe(
      destination: destination,
      callback: (frame) {
        final body = frame.body;
        if (body == null) return;
        final json = jsonDecode(body) as Map<String, dynamic>;
        _topics[destination]?.add(ChatEvent(json['type'] as String, json));
      },
    );
  }

  void dispose() {
    _client.deactivate();
    for (final c in _topics.values) {
      c.close();
    }
    _connectedController.close();
  }
}

final liveProvider = Provider<LiveConnection>((ref) {
  final api = ref.watch(apiProvider);
  final live = LiveConnection(api.webSocketUrl);
  ref.onDispose(live.dispose);
  return live;
});

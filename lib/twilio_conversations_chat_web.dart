import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:web/web.dart' as web;

import 'src/models/client_status.dart';
import 'src/models/conversation.dart';
import 'src/models/errors.dart';
import 'src/models/events.dart';
import 'src/models/message.dart';
import 'src/models/participant.dart';
import 'twilio_conversations_chat_platform_interface.dart';

/// Web implementation of [TwilioConversationsPlatform] backed by the
/// Twilio Conversations JS SDK (`@twilio/conversations` 2.6.0).
class TwilioConversationsWeb extends TwilioConversationsPlatform {
  TwilioConversationsWeb();

  static void registerWith(Registrar registrar) {
    TwilioConversationsPlatform.instance = TwilioConversationsWeb();
  }

  static const String _sdkUrl =
      'https://media.twiliocdn.com/sdk/js/conversations/releases/2.6.0/twilio-conversations.min.js';

  JSObject? _client;
  bool _isClientReady = false;
  final Set<String> _attachedConversationSids = {};
  final StreamController<TwilioConversationEvent> _eventController =
      StreamController<TwilioConversationEvent>.broadcast();

  @override
  Stream<TwilioConversationEvent> get events => _eventController.stream;

  @override
  Future<String?> getPlatformVersion() async {
    return web.window.navigator.userAgent;
  }

  void _checkReady() {
    if (_client == null || !_isClientReady) {
      throw const TwilioConversationException(
        code: TwilioErrorCodes.clientNotReady,
        message: 'Client is not initialized',
      );
    }
  }

  Future<void> _ensureSdkLoaded() async {
    final twilio = globalContext.getProperty('Twilio'.toJS) as JSObject?;
    if (twilio != null && twilio.hasProperty('Conversations'.toJS).toDart) {
      return;
    }

    final completer = Completer<void>();
    final script =
        web.document.createElement('script') as web.HTMLScriptElement;
    script.src = _sdkUrl;
    script.async = true;

    script.onload =
        (web.Event event) {
          if (!completer.isCompleted) completer.complete();
        }.toJS;

    script.onerror =
        (web.Event event) {
          if (!completer.isCompleted) {
            completer.completeError(
              const TwilioConversationException(
                code: TwilioErrorCodes.nativeSdkError,
                message: 'Failed to load Twilio Conversations JS SDK',
              ),
            );
          }
        }.toJS;

    web.document.head?.appendChild(script);
    await completer.future;
  }

  @override
  Future<void> initialize(String token) async {
    await _ensureSdkLoaded();

    if (_client != null) {
      await shutdown();
    }

    final twilio = globalContext.getProperty('Twilio'.toJS) as JSObject?;
    final convNs = twilio?.getProperty('Conversations'.toJS) as JSObject?;
    final clientCtor = convNs?.getProperty('Client'.toJS) as JSFunction?;

    if (clientCtor == null) {
      throw const TwilioConversationException(
        code: TwilioErrorCodes.nativeSdkError,
        message: 'Twilio.Conversations.Client is not available',
      );
    }

    final initCompleter = Completer<void>();
    final client = clientCtor.callAsConstructor<JSObject>(token.toJS);
    _client = client;

    client.callMethod(
      'on'.toJS,
      'stateChanged'.toJS,
      ((JSAny? stateAny) {
        final state = (stateAny as JSString?)?.toDart ?? '';
        if (state == 'initialized') {
          _isClientReady = true;
          _eventController.add(
            const ClientReadyEvent(
              status: TwilioClientSynchronizationStatus.completed,
            ),
          );
          if (!initCompleter.isCompleted) initCompleter.complete();
        } else if (state == 'failed') {
          _isClientReady = false;
          _eventController.add(
            const ClientReadyEvent(
              status: TwilioClientSynchronizationStatus.failed,
            ),
          );
          if (!initCompleter.isCompleted) {
            initCompleter.completeError(
              const TwilioConversationException(
                code: TwilioErrorCodes.synchronizationFailed,
                message: 'Twilio Conversations client failed to initialize',
              ),
            );
          }
        }
      }).toJS,
    );

    _attachClientListeners(client);

    // Attach listeners to any already-cached conversations once initialized
    await initCompleter.future;
    try {
      final paginator =
          await (client.callMethod('getSubscribedConversations'.toJS)
                      as JSPromise)
                  .toDart
              as JSObject;
      final items = _jsArrayToList(paginator.getProperty('items'.toJS));
      for (final conv in items) {
        _attachConversationListeners(conv);
      }
    } catch (e) {
      developer.log(
        'TwilioConversationsWeb: Initial conversation sync check failed: $e',
      );
    }
  }

  void _attachClientListeners(JSObject client) {
    client.callMethod(
      'on'.toJS,
      'connectionStateChanged'.toJS,
      ((JSAny? stateAny) {
        final stateStr = (stateAny as JSString?)?.toDart;
        _eventController.add(
          ClientConnectionStateChangedEvent(
            connectionState: TwilioConnectionState.fromString(stateStr),
          ),
        );
      }).toJS,
    );

    client.callMethod(
      'on'.toJS,
      'tokenAboutToExpire'.toJS,
      (() {
        _eventController.add(const ClientTokenAboutToExpireEvent());
      }).toJS,
    );

    client.callMethod(
      'on'.toJS,
      'tokenExpired'.toJS,
      (() {
        _eventController.add(const ClientTokenExpiredEvent());
      }).toJS,
    );

    client.callMethod(
      'on'.toJS,
      'conversationAdded'.toJS,
      ((JSObject conv) {
        _attachConversationListeners(conv);
        _eventController.add(
          ConversationAddedEvent(conversation: _parseConversation(conv)),
        );
      }).toJS,
    );

    client.callMethod(
      'on'.toJS,
      'conversationUpdated'.toJS,
      ((JSObject payload) {
        final conv = payload.getProperty('conversation'.toJS) as JSObject?;
        if (conv != null) {
          _attachConversationListeners(conv);
          final reasons = _jsStringArray(
            payload.getProperty('updateReasons'.toJS),
          );
          _eventController.add(
            ConversationUpdatedEvent(
              conversation: _parseConversation(conv),
              reason: reasons.isNotEmpty ? reasons.first : null,
            ),
          );
        }
      }).toJS,
    );

    client.callMethod(
      'on'.toJS,
      'conversationRemoved'.toJS,
      ((JSObject conv) {
        final sid = _str(conv, 'sid') ?? '';
        _attachedConversationSids.remove(sid);
        _eventController.add(ConversationRemovedEvent(conversationSid: sid));
      }).toJS,
    );

    client.callMethod(
      'on'.toJS,
      'conversationJoined'.toJS,
      ((JSObject conv) {
        _attachConversationListeners(conv);
        _eventController.add(
          ConversationJoinedEvent(conversation: _parseConversation(conv)),
        );
      }).toJS,
    );

    client.callMethod(
      'on'.toJS,
      'conversationLeft'.toJS,
      ((JSObject conv) {
        final sid = _str(conv, 'sid') ?? '';
        _eventController.add(ConversationLeftEvent(conversationSid: sid));
      }).toJS,
    );

    client.callMethod(
      'on'.toJS,
      'connectionError'.toJS,
      ((JSAny? err) {
        _eventController.add(
          TwilioErrorEvent(
            code: TwilioErrorCodes.connectionError,
            message: err?.toString() ?? 'Connection error',
          ),
        );
      }).toJS,
    );
  }

  void _attachConversationListeners(JSObject conv) {
    final convSid = _str(conv, 'sid') ?? '';
    if (convSid.isEmpty || !_attachedConversationSids.add(convSid)) {
      return;
    }

    conv.callMethod(
      'on'.toJS,
      'messageAdded'.toJS,
      ((JSObject msg) {
        _eventController.add(
          MessageAddedEvent(
            message: _parseMessage(msg, fallbackConvSid: convSid),
          ),
        );
      }).toJS,
    );

    conv.callMethod(
      'on'.toJS,
      'messageUpdated'.toJS,
      ((JSObject payload) {
        final msg = payload.getProperty('message'.toJS) as JSObject?;
        if (msg != null) {
          final reasons = _jsStringArray(
            payload.getProperty('updateReasons'.toJS),
          );
          _eventController.add(
            MessageUpdatedEvent(
              message: _parseMessage(msg, fallbackConvSid: convSid),
              reason: reasons.isNotEmpty ? reasons.first : null,
            ),
          );
        }
      }).toJS,
    );

    conv.callMethod(
      'on'.toJS,
      'messageRemoved'.toJS,
      ((JSObject msg) {
        _eventController.add(
          MessageRemovedEvent(
            conversationSid: convSid,
            messageSid: _str(msg, 'sid') ?? '',
          ),
        );
      }).toJS,
    );

    conv.callMethod(
      'on'.toJS,
      'participantJoined'.toJS,
      ((JSObject participant) {
        _eventController.add(
          ParticipantJoinedEvent(
            participant: _parseParticipant(
              participant,
              fallbackConvSid: convSid,
            ),
          ),
        );
      }).toJS,
    );

    conv.callMethod(
      'on'.toJS,
      'participantUpdated'.toJS,
      ((JSObject payload) {
        final participant =
            payload.getProperty('participant'.toJS) as JSObject?;
        if (participant != null) {
          final reasons = _jsStringArray(
            payload.getProperty('updateReasons'.toJS),
          );
          _eventController.add(
            ParticipantUpdatedEvent(
              participant: _parseParticipant(
                participant,
                fallbackConvSid: convSid,
              ),
              reason: reasons.isNotEmpty ? reasons.first : null,
            ),
          );
        }
      }).toJS,
    );

    conv.callMethod(
      'on'.toJS,
      'participantLeft'.toJS,
      ((JSObject participant) {
        _eventController.add(
          ParticipantLeftEvent(
            conversationSid: convSid,
            participantSid: _str(participant, 'sid') ?? '',
          ),
        );
      }).toJS,
    );

    conv.callMethod(
      'on'.toJS,
      'typingStarted'.toJS,
      ((JSObject participant) {
        _eventController.add(
          TypingStartedEvent(
            conversationSid: convSid,
            participantSid: _str(participant, 'sid'),
            identity: _str(participant, 'identity'),
          ),
        );
      }).toJS,
    );

    conv.callMethod(
      'on'.toJS,
      'typingEnded'.toJS,
      ((JSObject participant) {
        _eventController.add(
          TypingEndedEvent(
            conversationSid: convSid,
            participantSid: _str(participant, 'sid'),
            identity: _str(participant, 'identity'),
          ),
        );
      }).toJS,
    );
  }

  @override
  Future<void> shutdown() async {
    final client = _client;
    _client = null;
    _isClientReady = false;
    _attachedConversationSids.clear();
    if (client != null) {
      try {
        final promise = client.callMethod('shutdown'.toJS) as JSPromise?;
        if (promise != null) {
          await promise.toDart;
        }
      } catch (e) {
        developer.log('TwilioConversationsWeb: Error during shutdown: $e');
      }
    }
  }

  @override
  Future<void> updateToken(String token) async {
    _checkReady();
    await (_client!.callMethod('updateToken'.toJS, token.toJS) as JSPromise)
        .toDart;
  }

  Future<JSObject> _resolveConversation(String sidOrUniqueName) async {
    _checkReady();
    final client = _client!;
    final isSid = sidOrUniqueName.startsWith('CH');
    try {
      final method =
          isSid ? 'getConversationBySid' : 'getConversationByUniqueName';
      final conv =
          await (client.callMethod(method.toJS, sidOrUniqueName.toJS)
                      as JSPromise)
                  .toDart
              as JSObject;
      _attachConversationListeners(conv);
      return conv;
    } catch (_) {
      final fallbackMethod =
          isSid ? 'getConversationByUniqueName' : 'getConversationBySid';
      try {
        final conv =
            await (client.callMethod(fallbackMethod.toJS, sidOrUniqueName.toJS)
                        as JSPromise)
                    .toDart
                as JSObject;
        _attachConversationListeners(conv);
        return conv;
      } catch (e) {
        throw TwilioConversationException(
          code: TwilioErrorCodes.conversationNotFound,
          message: 'Conversation "$sidOrUniqueName" not found: $e',
        );
      }
    }
  }

  @override
  Future<TwilioConversation> getConversation(String sidOrUniqueName) async {
    final conv = await _resolveConversation(sidOrUniqueName);
    return _parseConversation(conv);
  }

  @override
  Future<List<TwilioConversation>> getMyConversations() async {
    _checkReady();
    final paginator =
        await (_client!.callMethod('getSubscribedConversations'.toJS)
                    as JSPromise)
                .toDart
            as JSObject;
    final items = _jsArrayToList(paginator.getProperty('items'.toJS));
    return items.map((c) {
      _attachConversationListeners(c);
      return _parseConversation(c);
    }).toList();
  }

  @override
  Future<TwilioConversation> createConversation({
    String? friendlyName,
    String? uniqueName,
    Map<String, dynamic>? attributes,
  }) async {
    _checkReady();
    final opts = JSObject();
    final resolvedFriendly =
        (friendlyName != null && friendlyName.isNotEmpty)
            ? friendlyName
            : (uniqueName != null && uniqueName.isNotEmpty
                ? uniqueName
                : 'New Conversation');
    opts.setProperty('friendlyName'.toJS, resolvedFriendly.toJS);

    if (uniqueName != null && uniqueName.isNotEmpty) {
      opts.setProperty('uniqueName'.toJS, uniqueName.toJS);
    }
    if (attributes != null && attributes.isNotEmpty) {
      opts.setProperty('attributes'.toJS, attributes.jsify());
    }

    final conv =
        await (_client!.callMethod('createConversation'.toJS, opts)
                    as JSPromise)
                .toDart
            as JSObject;
    _attachConversationListeners(conv);

    try {
      await (conv.callMethod('join'.toJS) as JSPromise).toDart;
    } catch (_) {
      // May already be joined by creator
    }

    return _parseConversation(conv);
  }

  @override
  Future<void> joinConversation(String conversationSid) async {
    final conv = await _resolveConversation(conversationSid);
    try {
      await (conv.callMethod('join'.toJS) as JSPromise).toDart;
    } catch (e) {
      final msg = e.toString().toLowerCase();
      if (!msg.contains('already') && !msg.contains('conflict')) {
        rethrow;
      }
    }
  }

  @override
  Future<void> leaveConversation(String conversationSid) async {
    final conv = await _resolveConversation(conversationSid);
    await (conv.callMethod('leave'.toJS) as JSPromise).toDart;
  }

  @override
  Future<TwilioParticipant> addParticipant(
    String conversationSid,
    String identity, {
    Map<String, dynamic>? attributes,
  }) async {
    final conv = await _resolveConversation(conversationSid);
    if (attributes != null && attributes.isNotEmpty) {
      await (conv.callMethod('add'.toJS, identity.toJS, attributes.jsify())
              as JSPromise)
          .toDart;
    } else {
      await (conv.callMethod('add'.toJS, identity.toJS) as JSPromise).toDart;
    }

    final participants = await getParticipants(conversationSid);
    return participants.firstWhere(
      (p) => p.identity == identity,
      orElse:
          () => TwilioParticipant(
            sid: '',
            conversationSid: _str(conv, 'sid') ?? conversationSid,
            identity: identity,
            attributes: attributes,
          ),
    );
  }

  @override
  Future<void> removeParticipant(
    String conversationSid,
    String participantSid,
  ) async {
    final conv = await _resolveConversation(conversationSid);
    final raw =
        await (conv.callMethod('getParticipants'.toJS) as JSPromise).toDart;
    final list = _jsArrayToList(raw);
    for (final p in list) {
      if (_str(p, 'sid') == participantSid) {
        await (p.callMethod('remove'.toJS) as JSPromise).toDart;
        return;
      }
    }
    throw TwilioConversationException(
      code: TwilioErrorCodes.participantNotFound,
      message:
          'Participant $participantSid not found in conversation $conversationSid',
    );
  }

  @override
  Future<List<TwilioParticipant>> getParticipants(
    String conversationSid,
  ) async {
    final conv = await _resolveConversation(conversationSid);
    final convSid = _str(conv, 'sid') ?? conversationSid;
    final raw =
        await (conv.callMethod('getParticipants'.toJS) as JSPromise).toDart;
    return _jsArrayToList(
      raw,
    ).map((p) => _parseParticipant(p, fallbackConvSid: convSid)).toList();
  }

  @override
  Future<TwilioMessage> sendMessage(
    String conversationSid,
    String body, {
    Map<String, dynamic>? attributes,
  }) async {
    final conv = await _resolveConversation(conversationSid);
    final convSid = _str(conv, 'sid') ?? conversationSid;

    final JSAny? idxResult;
    if (attributes != null && attributes.isNotEmpty) {
      idxResult =
          await (conv.callMethod(
                    'sendMessage'.toJS,
                    body.toJS,
                    attributes.jsify(),
                  )
                  as JSPromise)
              .toDart;
    } else {
      idxResult =
          await (conv.callMethod('sendMessage'.toJS, body.toJS) as JSPromise)
              .toDart;
    }

    final sentIndex =
        (idxResult != null && idxResult.isA<JSNumber>())
            ? (idxResult as JSNumber).toDartInt
            : null;

    // Fetch the most recent message(s) to retrieve the server-assigned Message SID
    try {
      final paginator =
          await (conv.callMethod('getMessages'.toJS, 5.toJS) as JSPromise)
                  .toDart
              as JSObject;
      final items = _jsArrayToList(paginator.getProperty('items'.toJS));
      for (final m in items.reversed) {
        final parsed = _parseMessage(m, fallbackConvSid: convSid);
        if ((sentIndex != null && parsed.messageIndex == sentIndex) ||
            parsed.body == body) {
          return parsed;
        }
      }
    } catch (_) {
      // Fallback below
    }

    final myUser = _client?.getProperty('user'.toJS) as JSObject?;
    return TwilioMessage(
      sid: 'IM_sent_${sentIndex ?? DateTime.now().millisecondsSinceEpoch}',
      conversationSid: convSid,
      author: myUser != null ? _str(myUser, 'identity') : null,
      body: body,
      messageIndex: sentIndex ?? 0,
      attributes: attributes,
      dateCreated: DateTime.now(),
    );
  }

  @override
  Future<List<TwilioMessage>> getMessages(
    String conversationSid, {
    int? count,
  }) async {
    final conv = await _resolveConversation(conversationSid);
    final convSid = _str(conv, 'sid') ?? conversationSid;
    final paginator =
        await (conv.callMethod('getMessages'.toJS, (count ?? 50).toJS)
                    as JSPromise)
                .toDart
            as JSObject;
    final items = _jsArrayToList(paginator.getProperty('items'.toJS));
    return items
        .map((m) => _parseMessage(m, fallbackConvSid: convSid))
        .toList();
  }

  // ==========================================
  // JS -> Dart Serialization Helpers
  // ==========================================

  TwilioConversation _parseConversation(JSObject conv) {
    final statusRaw = _str(conv, 'status');
    final status =
        statusRaw == 'joined'
            ? TwilioConversationStatus.joined
            : (statusRaw == 'notParticipating'
                ? TwilioConversationStatus.notParticipating
                : TwilioConversationStatus.unknown);

    final lastMsg = conv.getProperty('lastMessage'.toJS) as JSObject?;
    DateTime? lastMsgDate;
    int? lastMsgIndex;
    if (lastMsg != null) {
      lastMsgDate = _parseJsDate(lastMsg.getProperty('dateCreated'.toJS));
      lastMsgIndex = _int(lastMsg, 'index');
    }

    return TwilioConversation(
      sid: _str(conv, 'sid') ?? '',
      uniqueName: _str(conv, 'uniqueName'),
      friendlyName: _str(conv, 'friendlyName'),
      attributes: _parseAttributes(conv.getProperty('attributes'.toJS)),
      status: status,
      dateCreated: _parseJsDate(conv.getProperty('dateCreated'.toJS)),
      dateUpdated: _parseJsDate(conv.getProperty('dateUpdated'.toJS)),
      lastMessageDate: lastMsgDate,
      lastMessageIndex: lastMsgIndex,
    );
  }

  TwilioParticipant _parseParticipant(
    JSObject p, {
    required String fallbackConvSid,
  }) {
    final conv = p.getProperty('conversation'.toJS) as JSObject?;
    final convSid =
        (conv != null ? _str(conv, 'sid') : null) ?? fallbackConvSid;

    return TwilioParticipant(
      sid: _str(p, 'sid') ?? '',
      conversationSid: convSid,
      identity: _str(p, 'identity'),
      attributes: _parseAttributes(p.getProperty('attributes'.toJS)),
      lastReadMessageIndex: _int(p, 'lastReadMessageIndex'),
      lastReadTimestamp: _parseJsDate(p.getProperty('lastReadTimestamp'.toJS)),
      dateCreated: _parseJsDate(p.getProperty('dateCreated'.toJS)),
      dateUpdated: _parseJsDate(p.getProperty('dateUpdated'.toJS)),
    );
  }

  TwilioMessage _parseMessage(JSObject m, {required String fallbackConvSid}) {
    final conv = m.getProperty('conversation'.toJS) as JSObject?;
    final convSid =
        _str(m, 'conversationSid') ??
        (conv != null ? _str(conv, 'sid') : null) ??
        fallbackConvSid;

    final mediaList = _jsArrayToList(m.getProperty('attachedMedia'.toJS));
    final firstMedia = mediaList.isNotEmpty ? mediaList.first : null;

    return TwilioMessage(
      sid: _str(m, 'sid') ?? '',
      conversationSid: convSid,
      author: _str(m, 'author'),
      body: _str(m, 'body'),
      messageIndex: _int(m, 'index') ?? 0,
      attributes: _parseAttributes(m.getProperty('attributes'.toJS)),
      dateCreated: _parseJsDate(m.getProperty('dateCreated'.toJS)),
      dateUpdated: _parseJsDate(m.getProperty('dateUpdated'.toJS)),
      hasMedia: mediaList.isNotEmpty,
      mediaContentType:
          firstMedia != null ? _str(firstMedia, 'contentType') : null,
      mediaSid: firstMedia != null ? _str(firstMedia, 'sid') : null,
      mediaFilename: firstMedia != null ? _str(firstMedia, 'filename') : null,
      mediaSize: firstMedia != null ? _int(firstMedia, 'size') : null,
    );
  }

  String? _str(JSObject obj, String key) {
    final val = obj.getProperty(key.toJS);
    if (val != null && val.isA<JSString>()) return (val as JSString).toDart;
    return null;
  }

  int? _int(JSObject obj, String key) {
    final val = obj.getProperty(key.toJS);
    if (val != null && val.isA<JSNumber>()) return (val as JSNumber).toDartInt;
    return null;
  }

  DateTime? _parseJsDate(JSAny? val) {
    if (val == null || val.isUndefinedOrNull) return null;
    if (val.isA<JSString>()) return DateTime.tryParse((val as JSString).toDart);
    if (val.isA<JSObject>()) {
      try {
        final iso =
            (val as JSObject).callMethod('toISOString'.toJS) as JSString?;
        if (iso != null) return DateTime.tryParse(iso.toDart);
      } catch (_) {}
    }
    return null;
  }

  Map<String, dynamic>? _parseAttributes(JSAny? val) {
    if (val == null || val.isUndefinedOrNull) return null;
    try {
      final json = globalContext.getProperty('JSON'.toJS) as JSObject?;
      final str = json?.callMethod('stringify'.toJS, val) as JSString?;
      if (str != null && str.toDart.isNotEmpty) {
        final decoded = jsonDecode(str.toDart);
        if (decoded is Map && decoded.isNotEmpty) {
          return Map<String, dynamic>.from(decoded);
        }
      }
    } catch (_) {}
    return null;
  }

  List<JSObject> _jsArrayToList(JSAny? arr) {
    if (arr == null || arr.isUndefinedOrNull) return [];
    final jsArr = arr as JSObject;
    final lenVal = jsArr.getProperty('length'.toJS);
    final length =
        (lenVal != null && lenVal.isA<JSNumber>())
            ? (lenVal as JSNumber).toDartInt
            : 0;
    final result = <JSObject>[];
    for (var i = 0; i < length; i++) {
      final item = jsArr.getProperty(i.toJS);
      if (item != null && item.isA<JSObject>()) {
        result.add(item as JSObject);
      }
    }
    return result;
  }

  List<String> _jsStringArray(JSAny? arr) {
    if (arr == null || arr.isUndefinedOrNull) return [];
    final jsArr = arr as JSObject;
    final lenVal = jsArr.getProperty('length'.toJS);
    final length =
        (lenVal != null && lenVal.isA<JSNumber>())
            ? (lenVal as JSNumber).toDartInt
            : 0;
    final result = <String>[];
    for (var i = 0; i < length; i++) {
      final item = jsArr.getProperty(i.toJS);
      if (item != null && item.isA<JSString>()) {
        result.add((item as JSString).toDart);
      }
    }
    return result;
  }
}

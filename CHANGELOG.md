## 0.1.6

* Updated `README.md` to mark iOS (`15.0+`) as supported and document installation and setup steps for Android, iOS (SwiftPM), and Web.

## 0.1.5

* Retained `TCHConversation` strongly across `leaveConversation` and `joinConversation` completion handlers, dispatched SDK calls onto the main queue, and added a 15s single-shot timeout fallback to prevent hangs on iOS.
* Retained `TCHConversation` and `TCHParticipant` across `removeParticipant` on the main queue on iOS.

## 0.1.4

* Fixed iOS compile error by removing non-existent `TCHClientConnectionState.reconnecting` case in `ConversationsClientManager.swift`.
* Mapped `TCHClientConnectionState.error` to `TwilioConnectionState.error` across iOS and Dart.

## 0.1.3

* Fixed iOS compile error by removing invalid `TCHConversationStatus.unknown` case in `ConversationManager.swift`.
* Serialized iOS client lifecycle on `lifecycleQueue`, waited for client synchronization `.completed` in `initialize()`, safely shut down existing clients on re-initialization, and guarded stale callbacks with a generation counter.
* Updated `ConversationManager`, `ParticipantManager`, and `MessageManager` readiness checks to use `isReady()`, clamped negative message `count` values, aligned `createConversation` auto-join error handling with Android, and rejected empty message bodies on iOS.
* Mapped iOS update reasons (`TCHConversationUpdate`, `TCHParticipantUpdate`, `TCHMessageUpdate`, `TCHUserUpdate`) to cross-platform strings matching Android.
* Added `TwilioConnectionState.synchronizing` and documented Swift Package Manager setup for `TwilioConversationsClient 4.0.9+`.

## 0.1.2

* Added dartdoc documentation comments for the library directive, `TwilioConversations`, `TwilioConversationsPlatform`, `TwilioConversationException`, and `TwilioErrorCodes`.

## 0.1.1

* Updated repository, issue tracker, and author metadata URLs.

## 0.1.0

* Stable release of `twilio_conversations_chat` for Android and Web, with iOS support in pre-release.

## 0.1.0-dev.1

* Initial pre-release of `twilio_conversations_chat`.
* Client initialization, token update, shutdown, and connection/sync state events.
* Conversation lookup, listing, creation, joining, and leaving.
* Participant management (`addParticipant`, `removeParticipant`, `getParticipants`) and messaging (`sendMessage`, `getMessages`) with real-time event streams.
* Tested on Android and Web; iOS implementation is included as pre-release/untested.

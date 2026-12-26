# twilio_conversations_chat

A Flutter plugin for Twilio Conversations real-time chat, conversation management, participants, and messaging across Android, iOS, and Web.

## Platform Support & Requirements

| Platform | Status | Underlying SDK |
| :--- | :--- | :--- |
| Android (`minSdk 24`) | Supported | `com.twilio:conversations-android:6.2.1` |
| iOS (`15.0+`) | Supported | `TwilioConversationsClient 4.0.9+` (SwiftPM) |
| Web | Supported | Twilio Conversations JS SDK `2.6.0` (loaded dynamically) |

---

## Installation & Platform Setup

Add the plugin to your `pubspec.yaml`:

```yaml
dependencies:
  twilio_conversations_chat: ^0.1.6
```

### Android

- Set `minSdk = 24` (or higher) and `compileSdk = 36` (with Java/Kotlin 17) in your app's `android/app/build.gradle(.kts)`.
- Ensure the `INTERNET` permission is declared in `android/app/src/main/AndroidManifest.xml` (Flutter includes it in debug/profile manifests by default, so add it to `main` for release builds):

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

### iOS

- Minimum deployment target is **iOS 15.0**. Update `platform :ios, '15.0'` in `ios/Podfile` (if present) and your Runner target's deployment target in Xcode.
- `TwilioConversationsClient 4.0.9+` is distributed via **Swift Package Manager** (`https://github.com/twilio/conversations-ios`). Enable SwiftPM in your Flutter environment before building for iOS:

```bash
flutter config --enable-swift-package-manager
```

> CocoaPods Trunk no longer receives `TwilioConversationsClient` 4.x updates (including the `4.0.9` token-update crash fix).

- No camera or microphone `Info.plist` usage descriptions are required for text-only chat.

### Web

- No manual `<script>` tag is required; `TwilioConversationsWeb` dynamically loads Twilio Conversations JS SDK `2.6.0` on demand.
- Serve your app over HTTPS (or `localhost` during development).

---

## Plugin API & How to Use

Use the singleton `TwilioConversations.instance` (or construct `TwilioConversations()`):

```dart
import 'package:twilio_conversations_chat/twilio_conversations_chat.dart';

final client = TwilioConversations.instance;
```

### 1. Client Lifecycle & Token Refresh — `initialize()`, `updateToken()`, `shutdown()`

```dart
// Initialize with a Twilio Access Token
await client.initialize(accessToken);

// Refresh the token when ClientTokenAboutToExpireEvent or ClientTokenExpiredEvent fires
await client.updateToken(newAccessToken);

// Shut down the client and release native/web resources
await client.shutdown();
```

### 2. Listen to Real-Time Events — `events`

Subscribe to `client.events` (`Stream<TwilioConversationEvent>`) to react to sync readiness, token expiry, conversations, participants, messages, and typing indicators:

```dart
final subscription = client.events.listen((event) {
  if (event is ClientReadyEvent) {
    debugPrint('Client ready: ${event.status}');
  } else if (event is ClientConnectionStateChangedEvent) {
    debugPrint('Connection state: ${event.connectionState}');
  } else if (event is ClientTokenAboutToExpireEvent ||
      event is ClientTokenExpiredEvent) {
    // Fetch a fresh token from your backend and call client.updateToken(newToken)
  } else if (event is ConversationAddedEvent) {
    debugPrint('Conversation added: ${event.conversation.sid}');
  } else if (event is MessageAddedEvent) {
    debugPrint('${event.message.author}: ${event.message.body}');
  } else if (event is ParticipantJoinedEvent) {
    debugPrint('Participant joined: ${event.participant.identity}');
  } else if (event is TypingStartedEvent) {
    debugPrint('${event.identity} is typing...');
  } else if (event is TypingEndedEvent) {
    debugPrint('${event.identity} stopped typing');
  }
});
```

### 3. Create a Conversation — `createConversation()`

```dart
final TwilioConversation conversation = await client.createConversation(
  friendlyName: 'Support Room',
  uniqueName: 'support-room-123', // optional
  attributes: {'topic': 'onboarding'}, // optional
);
```

### 4. Fetch & List Conversations — `getConversation()`, `getMyConversations()`

```dart
// Fetch a specific conversation by SID or uniqueName
final TwilioConversation conv = await client.getConversation('support-room-123');

// List all conversations the current user participates in
final List<TwilioConversation> conversations = await client.getMyConversations();
```

### 5. Join or Leave a Conversation — `joinConversation()`, `leaveConversation()`

```dart
await client.joinConversation(conversation.sid);

await client.leaveConversation(conversation.sid);
```

### 6. Manage Participants — `addParticipant()`, `removeParticipant()`, `getParticipants()`

```dart
// Add a participant by Twilio user identity
final TwilioParticipant participant = await client.addParticipant(
  conversation.sid,
  'alice',
  attributes: {'role': 'moderator'}, // optional
);

// List all participants in the conversation
final List<TwilioParticipant> participants = await client.getParticipants(
  conversation.sid,
);

// Remove a participant by participant SID
await client.removeParticipant(conversation.sid, participant.sid);
```

### 7. Send & Fetch Messages — `sendMessage()`, `getMessages()`

```dart
// Send a text message (with optional custom JSON attributes)
final TwilioMessage sent = await client.sendMessage(
  conversation.sid,
  'Hello from Flutter!',
  attributes: {'priority': 'normal'}, // optional
);

// Fetch the most recent messages (count is optional)
final List<TwilioMessage> messages = await client.getMessages(
  conversation.sid,
  count: 50,
);
```

See [example/lib/main.dart](example/lib/main.dart) for a complete runnable app.

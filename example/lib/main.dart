import 'dart:async';
import 'package:flutter/material.dart';
import 'package:twilio_conversations_chat/twilio_conversations_chat.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TwilioConversationsExampleApp());
}

class TwilioConversationsExampleApp extends StatelessWidget {
  const TwilioConversationsExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: TwilioConversationsExampleScreen(),
    );
  }
}

class TwilioConversationsExampleScreen extends StatefulWidget {
  const TwilioConversationsExampleScreen({super.key});

  @override
  State<TwilioConversationsExampleScreen> createState() =>
      _TwilioConversationsExampleScreenState();
}

class _TwilioConversationsExampleScreenState
    extends State<TwilioConversationsExampleScreen> {
  final _client = TwilioConversations.instance;
  final _tokenController = TextEditingController();
  final _conversationNameController = TextEditingController(
    text: 'flutter-demo-chat',
  );
  final _messageController = TextEditingController();

  StreamSubscription<TwilioConversationEvent>? _eventSubscription;
  TwilioConversation? _activeConversation;
  final List<TwilioMessage> _messages = [];
  final List<String> _logs = [];
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _eventSubscription = _client.events.listen((event) {
      _addLog('Event: ${event.runtimeType}');
      if (event is ClientReadyEvent) {
        setState(() => _isInitialized = true);
      } else if (event is MessageAddedEvent) {
        if (_activeConversation?.sid == event.message.conversationSid) {
          setState(() => _messages.add(event.message));
        }
      }
    });
  }

  void _addLog(String entry) {
    if (!mounted) return;
    setState(() {
      _logs.insert(0, entry);
      if (_logs.length > 30) _logs.removeLast();
    });
  }

  Future<void> _initialize() async {
    final token = _tokenController.text.trim();
    if (token.isEmpty) return;
    try {
      await _client.initialize(token);
      setState(() => _isInitialized = true);
      _addLog('Client initialized');
    } catch (e) {
      _addLog('Initialize error: $e');
    }
  }

  Future<void> _createOrOpenConversation() async {
    final name = _conversationNameController.text.trim();
    if (name.isEmpty) return;
    try {
      final conversation = await _client.createConversation(friendlyName: name);
      final history = await _client.getMessages(conversation.sid, count: 20);
      setState(() {
        _activeConversation = conversation;
        _messages
          ..clear()
          ..addAll(history);
      });
      _addLog('Opened conversation: ${conversation.sid}');
    } catch (e) {
      _addLog('Conversation error: $e');
    }
  }

  Future<void> _sendMessage() async {
    final conv = _activeConversation;
    final body = _messageController.text.trim();
    if (conv == null || body.isEmpty) return;
    try {
      await _client.sendMessage(conv.sid, body);
      _messageController.clear();
    } catch (e) {
      _addLog('Send error: $e');
    }
  }

  @override
  void dispose() {
    _eventSubscription?.cancel();
    _tokenController.dispose();
    _conversationNameController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Twilio Conversations Demo')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _tokenController,
              decoration: const InputDecoration(labelText: 'Access Token'),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _initialize,
              child: const Text('Initialize'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _conversationNameController,
              decoration: const InputDecoration(labelText: 'Conversation Name'),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _isInitialized ? _createOrOpenConversation : null,
              child: const Text('Create Conversation'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: const InputDecoration(labelText: 'Message'),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _activeConversation != null ? _sendMessage : null,
                  child: const Text('Send'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: ListView.builder(
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  return ListTile(
                    dense: true,
                    title: Text(msg.body ?? ''),
                    subtitle: Text(msg.author ?? 'unknown'),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

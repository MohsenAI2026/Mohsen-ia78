import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const MohsenAiApp());

class MohsenAiApp extends StatelessWidget {
  const MohsenAiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MOHSEN AI',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF17365D),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F8FA),
      ),
      home: const ChatScreen(),
    );
  }
}

enum AiProvider { openai, gemini, claude }

extension AiProviderLabel on AiProvider {
  String get label {
    switch (this) {
      case AiProvider.openai: return 'OpenAI';
      case AiProvider.gemini: return 'Gemini';
      case AiProvider.claude: return 'Claude';
    }
  }

  String get modelHint {
    switch (this) {
      case AiProvider.openai: return 'مدل‌های OpenAI';
      case AiProvider.gemini: return 'مدل‌های Google Gemini';
      case AiProvider.claude: return 'مدل‌های Anthropic Claude';
    }
  }
}

class ChatMessage {
  const ChatMessage({required this.text, required this.isUser});
  final String text;
  final bool isUser;
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  // Set this at build time after deploying the backend:
  // flutter build apk --release --dart-define=MOHSEN_AI_API_URL=https://your-worker.workers.dev
  static const String apiUrl = String.fromEnvironment('MOHSEN_AI_API_URL');

  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final List<ChatMessage> _messages = [
    const ChatMessage(
      text: 'سلام! من MOHSEN AI هستم. یکی از مدل‌های هوش مصنوعی را انتخاب کن و گفت‌وگو را شروع کن.',
      isUser: false,
    ),
  ];

  AiProvider _provider = AiProvider.openai;
  bool _sending = false;
  String _accessToken = '';

  Future<void> _sendMessage() async {
    final prompt = _controller.text.trim();
    if (prompt.isEmpty || _sending) return;

    setState(() {
      _messages.add(ChatMessage(text: prompt, isUser: true));
      _controller.clear();
      _sending = true;
    });
    _scrollToBottom();

    if (apiUrl.isEmpty) {
      setState(() {
        _messages.add(const ChatMessage(
          text: 'اتصال سرور هنوز تنظیم نشده است. ابتدا سرور امن و کلیدهای API را راه‌اندازی می‌کنیم.',
          isUser: false,
        ));
        _sending = false;
      });
      _scrollToBottom();
      return;
    }

    try {
      final response = await http
          .post(
            Uri.parse('${apiUrl.replaceFirst(RegExp(r'/+$'), '')}/chat'),
            headers: {
              'Content-Type': 'application/json',
              if (_accessToken.isNotEmpty) 'Authorization': 'Bearer $_accessToken',
            },
            body: jsonEncode({
              'provider': _provider.name,
              'message': prompt,
            }),
          )
          .timeout(const Duration(seconds: 60));

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(data['error'] ?? 'خطای سرور (${response.statusCode})');
      }
      final answer = (data['reply'] ?? '').toString();
      if (answer.isEmpty) throw Exception('پاسخی از سرور دریافت نشد.');
      setState(() => _messages.add(ChatMessage(text: answer, isUser: false)));
    } catch (e) {
      setState(() => _messages.add(ChatMessage(
        text: 'ارتباط با هوش مصنوعی برقرار نشد: ${e.toString().replaceFirst('Exception: ', '')}',
        isUser: false,
      )));
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _showAccessTokenDialog() async {
    final tokenController = TextEditingController(text: _accessToken);
    final token = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('دسترسی امن به سرور'),
        content: TextField(
          controller: tokenController,
          obscureText: true,
          decoration: const InputDecoration(
            hintText: 'توکن دسترسی سرور',
            helperText: 'این توکن را در تنظیمات امن سرور ساخته‌ایم؛ کلیدهای API را اینجا وارد نکن.',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(context, tokenController.text.trim()), child: const Text('ذخیره')),
        ],
      ),
    );
    tokenController.dispose();
    if (token != null) setState(() => _accessToken = token);
  }

  void _newChat() {
    setState(() {
      _messages
        ..clear()
        ..add(const ChatMessage(
          text: 'گفت‌وگوی تازه شروع شد. چطور می‌توانم کمک کنم؟',
          isUser: false,
        ));
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          title: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('MOHSEN AI', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('دستیار هوشمند شخصی', style: TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'تنظیم دسترسی سرور',
              onPressed: _showAccessTokenDialog,
              icon: const Icon(Icons.lock_outline),
            ),
            IconButton(
              tooltip: 'گفت‌وگوی جدید',
              onPressed: _newChat,
              icon: const Icon(Icons.add_comment_outlined),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: Row(
                children: [
                  const Icon(Icons.auto_awesome, color: Color(0xFF17365D)),
                  const SizedBox(width: 10),
                  const Text('مدل هوش مصنوعی:', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<AiProvider>(
                      value: _provider,
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: AiProvider.values.map((p) => DropdownMenuItem(
                        value: p,
                        child: Text(p.label),
                      )).toList(),
                      onChanged: _sending ? null : (p) {
                        if (p != null) setState(() => _provider = p);
                      },
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                itemCount: _messages.length + (_sending ? 1 : 0),
                itemBuilder: (context, index) {
                  if (_sending && index == _messages.length) {
                    return const Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    );
                  }
                  final message = _messages[index];
                  return Align(
                    alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.84),
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: message.isUser ? const Color(0xFF17365D) : Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: message.isUser ? null : Border.all(color: const Color(0xFFE7EAF0)),
                      ),
                      child: Text(
                        message.text,
                        style: TextStyle(
                          height: 1.65,
                          fontSize: 15,
                          color: message.isUser ? Colors.white : const Color(0xFF202938),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFE7EAF0))),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        minLines: 1,
                        maxLines: 5,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        decoration: InputDecoration(
                          hintText: 'پیامت را بنویس...',
                          filled: true,
                          fillColor: const Color(0xFFF4F6F9),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: _sending ? null : _sendMessage,
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFF17365D),
                        foregroundColor: Colors.white,
                        fixedSize: const Size(48, 48),
                      ),
                      icon: const Icon(Icons.arrow_upward_rounded),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

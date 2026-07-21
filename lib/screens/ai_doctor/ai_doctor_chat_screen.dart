import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../models/chat_message.dart';
import '../../services/gemini_service.dart';
import '../../utils/constants.dart';

class DoctorChatScreen extends StatefulWidget {
  const DoctorChatScreen({super.key});

  @override
  State<DoctorChatScreen> createState() => _DoctorChatScreenState();
}

class _DoctorChatScreenState extends State<DoctorChatScreen>
    with TickerProviderStateMixin {
  // Controllers
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  // State
  final List<ChatMessage> _messages = [];
  bool _isLoading = false;
  bool _isListening = false;
  bool _isSpeaking = false;
  bool _isBangla = false;
  String _listeningText = '';

  final GeminiService _geminiService = GeminiService();
  late SpeechToText _speechToText;
  late FlutterTts _flutterTts;

  // Animation
  late AnimationController _micAnimController;
  late AnimationController _typingAnimController;
  late Animation<double> _micPulse;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _initSpeech();
    _initTts();
    _loadHistory();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_messages.isEmpty) _addWelcomeMessage();
    });
  }

  void _initAnimations() {
    _micAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);

    _typingAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    _micPulse = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _micAnimController, curve: Curves.easeInOut),
    );
  }

  Future<void> _initSpeech() async {
    _speechToText = SpeechToText();
    await _speechToText.initialize();
  }

  Future<void> _initTts() async {
    _flutterTts = FlutterTts();
    await _flutterTts.setLanguage(_isBangla ? 'bn-BD' : 'en-US');
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);
    _flutterTts.setCompletionHandler(() {
      setState(() => _isSpeaking = false);
    });
  }

  void _addWelcomeMessage() {
    final welcome = ChatMessage(
      id: 'welcome',
      text: _isBangla ? AppStrings.welcomeMsgBn : AppStrings.welcomeMsgEn,
      isUser: false,
      timestamp: DateTime.now(),
    );
    setState(() => _messages.add(welcome));
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('chat_history');
    if (raw != null) {
      final List<dynamic> list = jsonDecode(raw);
      setState(() {
        _messages.clear();
        _messages.addAll(list.map((e) => ChatMessage.fromJson(e)));
      });
    }
  }

  Future<void> _saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final data = jsonEncode(_messages.map((m) => m.toJson()).toList());
    await prefs.setString('chat_history', data);
  }

  // ─── SEND MESSAGE (পরিবর্তিত ও আপডেটকৃত) ───────────────────────────────────
  Future<void> _sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    final userMsg = ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: text.trim(),
      isUser: true,
      timestamp: DateTime.now(),
    );

    setState(() {
      _messages.add(userMsg);
      _isLoading = true;
      _textController.clear();
      _listeningText = '';
    });
    _scrollToBottom();

    try {
      // এখানে ম্যাপ স্ট্রাকচারটি নতুন GeminiService-এর সাথে মিল রেখে সাজানো হয়েছে
      final history = _messages
          .where((m) => m.id != userMsg.id && m.isError != true && m.id != 'welcome')
          .map((m) => {
        'text': m.text,
        'isUser': m.isUser,
      })
          .toList();

      final reply = await _geminiService.sendMessage(text.trim(), history);

      final aiMsg = ChatMessage(
        id: '${DateTime.now().millisecondsSinceEpoch}_ai',
        text: reply,
        isUser: false,
        timestamp: DateTime.now(),
      );

      setState(() {
        _messages.add(aiMsg);
        _isLoading = false;
      });
      _scrollToBottom();
      _saveHistory();

      // রেসপন্স পাওয়ার পর তা স্বয়ংক্রিয়ভাবে ভয়েসে শোনাবে
      _speak(reply);
    } catch (e) {
      print('========= SEND MESSAGE ERROR =========');
      print('Error: ${e.toString()}');
      print('======================================');

      String errText;
      final err = e.toString();

      if (err.contains('RATE_LIMIT')) {
        errText = _isBangla
            ? '❌ অনেক বেশি request হয়েছে। একটু পরে আবার চেষ্টা করুন।'
            : '❌ Too many requests. Please wait and try again.';
      } else if (err.contains('TIMEOUT_ERROR') || err.contains('TimeoutException')) {
        errText = _isBangla
            ? '❌ সময় শেষ হয়ে গেছে। ইন্টারনেট সংযোগ দেখুন।'
            : '❌ Request timed out. Check your internet connection.';
      } else if (err.contains('SERVER_BUSY')) {
        errText = _isBangla
            ? '❌ সার্ভারে চাপ বেশি, একটু পর চেষ্টা করুন।'
            : '❌ Server is busy. Please try again shortly.';
      }

      else if (err.contains('INVALID_API_KEY')) {
        errText = _isBangla
            ? '❌ API Key সঠিক নয় বা সেট করা হয়নি।'
            : '❌ Invalid API Key.';
      } else if (err.contains('CLIENT_ERROR')) {
        errText = _isBangla
            ? '❌ ইন্টারনেট সংযোগ নেই।'
            : '❌ No internet connection.';
      } else {
        errText = _isBangla
            ? '❌ দুঃখিত, কোনো সমস্যা হয়েছে। আবার চেষ্টা করুন।'
            : '❌ Something went wrong. Please try again.';
      }


      setState(() {
        _messages.add(ChatMessage(
          id: '${DateTime.now().millisecondsSinceEpoch}_err',
          text: errText,
          isUser: false,
          timestamp: DateTime.now(),
          isError: true,
        ));
        _isLoading = false;
      });
      _scrollToBottom();
    }
  }

  // ─── VOICE ───────────────────────────────────────────────────────────────────
  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speechToText.stop();
      setState(() => _isListening = false);
      if (_listeningText.isNotEmpty) {
        _sendMessage(_listeningText);
      }
    } else {
      final available = await _speechToText.initialize(
        onError: (e) => setState(() {
          _isListening = false;
          _listeningText = '';
        }),
      );
      if (available) {
        setState(() {
          _isListening = true;
          _listeningText = '';
        });
        await _speechToText.listen(
          onResult: (SpeechRecognitionResult result) {
            setState(() => _listeningText = result.recognizedWords);
            if (result.finalResult && result.recognizedWords.isNotEmpty) {
              _speechToText.stop();
              setState(() => _isListening = false);
              _sendMessage(result.recognizedWords);
            }
          },
          localeId: _isBangla ? 'bn_BD' : 'en_US',
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 3),
          partialResults: true,
        );
      } else {
        _showSnack(_isBangla
            ? 'মাইক্রোফোন অনুমতি দিন'
            : 'Please grant microphone permission');
      }
    }
  }

  Future<void> _speak(String text) async {
    final clean = text.replaceAll(RegExp(r'[#*`>]'), '');
    await _flutterTts.setLanguage(_isBangla ? 'bn-BD' : 'en-US');
    setState(() => _isSpeaking = true);
    await _flutterTts.speak(clean);
  }

  Future<void> _stopSpeaking() async {
    await _flutterTts.stop();
    setState(() => _isSpeaking = false);
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  void _toggleLanguage() {
    setState(() => _isBangla = !_isBangla);
    _flutterTts.setLanguage(_isBangla ? 'bn-BD' : 'en-US');
  }

  void _clearChat() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(_isBangla ? 'চ্যাট মুছবেন?' : 'Clear Chat?'),
        content: Text(_isBangla
            ? 'সব বার্তা মুছে যাবে।'
            : 'All messages will be deleted.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_isBangla ? 'বাতিল' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => _messages.clear());
              _addWelcomeMessage();
              SharedPreferences.getInstance()
                  .then((p) => p.remove('chat_history'));
            },
            child: Text(_isBangla ? 'মুছুন' : 'Clear'),
          ),
        ],
      ),
    );
  }

  // ─── BUILD ────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          _buildHeader(),
          _buildQuickSymptoms(),
          Expanded(child: _buildChatList()),
          if (_isListening) _buildListeningBar(),
          if (_isLoading) _buildTypingIndicator(),
          _buildInputBar(),
        ],
      ),
    );
  }

  // ─── HEADER ──────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: AppColors.primaryGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: Colors.white.withOpacity(0.4), width: 2),
                ),
                child: const Center(
                    child: Text('🩺', style: TextStyle(fontSize: 22))),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isBangla
                          ? AppStrings.appTitleBn
                          : AppStrings.appTitleEn,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          margin: const EdgeInsets.only(right: 5),
                          decoration: const BoxDecoration(
                            color: Color(0xFF69F0AE),
                            shape: BoxShape.circle,
                          ),
                        ),
                        Text(
                          _isBangla
                              ? 'Gemini AI • সক্রিয়'
                              : 'Gemini AI • Active',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: _toggleLanguage,
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: Colors.white.withOpacity(0.3)),
                  ),
                  child: Text(
                    _isBangla ? 'বাং | EN' : 'বাং | EN',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.white),
                onSelected: (v) {
                  if (v == 'clear') _clearChat();
                  if (v == 'stop') _stopSpeaking();
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'stop',
                    child: Row(children: [
                      const Icon(Icons.stop_circle_outlined, size: 18),
                      const SizedBox(width: 8),
                      Text(_isBangla ? 'ভয়েস বন্ধ করুন' : 'Stop Speaking'),
                    ]),
                  ),
                  PopupMenuItem(
                    value: 'clear',
                    child: Row(children: [
                      const Icon(Icons.delete_outline,
                          size: 18, color: Colors.red),
                      const SizedBox(width: 8),
                      Text(
                        _isBangla ? 'চ্যাট মুছুন' : 'Clear Chat',
                        style: const TextStyle(color: Colors.red),
                      ),
                    ]),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── QUICK SYMPTOMS ───────────────────────────────────────────────────────────
  Widget _buildQuickSymptoms() {
    final chips =
    _isBangla ? AppStrings.quickSymptomsBn : AppStrings.quickSymptomsEn;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: chips
              .map(
                (s) => GestureDetector(
              onTap: () => _sendMessage(s),
              child: Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.paleBlue,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: AppColors.lightBlue.withOpacity(0.5)),
                ),
                child: Text(
                  s,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.primaryBlue,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          )
              .toList(),
        ),
      ),
    );
  }

  // ─── CHAT LIST ────────────────────────────────────────────────────────────────
  Widget _buildChatList() {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      itemCount: _messages.length,
      itemBuilder: (ctx, i) => _buildMessageBubble(_messages[i]),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg) {
    final isUser = msg.isUser;
    final time = DateFormat('hh:mm a').format(msg.timestamp);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
        isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) ...[
            Container(
              width: 34,
              height: 34,
              margin: const EdgeInsets.only(right: 8),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: AppColors.primaryGradient,
                ),
                shape: BoxShape.circle,
              ),
              child: const Center(
                  child: Text('🩺', style: TextStyle(fontSize: 16))),
            ),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
              isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.78,
                  ),
                  decoration: BoxDecoration(
                    gradient: isUser
                        ? const LinearGradient(
                      colors: AppColors.primaryGradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                        : null,
                    color: msg.isError
                        ? const Color(0xFFFFF3F3)
                        : isUser
                        ? null
                        : Colors.white,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isUser ? 18 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 18),
                    ),
                    border: isUser
                        ? null
                        : Border.all(
                      color: msg.isError
                          ? const Color(0xFFFFCDD2)
                          : AppColors.dividerGray,
                      width: 0.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  child: isUser
                      ? Text(
                    msg.text,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      height: 1.5,
                    ),
                  )
                      : MarkdownBody(
                    data: msg.text,
                    styleSheet: MarkdownStyleSheet(
                      p: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 14,
                        height: 1.6,
                      ),
                      strong: const TextStyle(
                        color: AppColors.primaryBlue,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                      h3: const TextStyle(
                        color: AppColors.primaryBlue,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                      code: TextStyle(
                        backgroundColor:
                        AppColors.paleBlue.withOpacity(0.5),
                        color: AppColors.primaryBlue,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        time,
                        style: const TextStyle(
                            fontSize: 10, color: AppColors.textLight),
                      ),
                      if (!isUser) ...[
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () => _isSpeaking
                              ? _stopSpeaking()
                              : _speak(msg.text),
                          child: Icon(
                            _isSpeaking
                                ? Icons.stop_circle
                                : Icons.volume_up_rounded,
                            size: 14,
                            color: AppColors.secondaryBlue,
                          ),
                        ),
                        const SizedBox(width: 4),
                        GestureDetector(
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: msg.text));
                            _showSnack(_isBangla
                                ? 'কপি হয়েছে'
                                : 'Copied to clipboard');
                          },
                          child: const Icon(
                            Icons.copy_rounded,
                            size: 14,
                            color: AppColors.textLight,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (isUser) ...[
            Container(
              width: 34,
              height: 34,
              margin: const EdgeInsets.only(left: 8),
              decoration: BoxDecoration(
                color: AppColors.paleBlue,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.lightBlue),
              ),
              child: const Center(
                  child: Icon(Icons.person,
                      size: 18, color: AppColors.primaryBlue)),
            ),
          ],
        ],
      ),
    );
  }

  // ─── TYPING INDICATOR ────────────────────────────────────────────────────────
  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Row(
        children: [
          Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.dividerGray),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🩺 ', style: TextStyle(fontSize: 14)),
                Text(
                  _isBangla ? 'Dr. AI লিখছে' : 'Dr. AI is typing',
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textMedium),
                ),
                const SizedBox(width: 8),
                AnimatedBuilder(
                  animation: _typingAnimController,
                  builder: (_, __) {
                    return Row(
                      children: List.generate(3, (i) {
                        final delay = i * 0.33;
                        final value =
                        ((_typingAnimController.value - delay) % 1.0)
                            .clamp(0.0, 1.0);
                        final scale =
                        value < 0.5 ? value * 2 : (1 - value) * 2;
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.secondaryBlue
                                .withOpacity(0.4 + scale * 0.6),
                          ),
                        );
                      }),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── LISTENING BAR ───────────────────────────────────────────────────────────
  Widget _buildListeningBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFCE4EC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEF9A9A)),
      ),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _micPulse,
            builder: (_, child) => Transform.scale(
              scale: _micPulse.value,
              child: child,
            ),
            child: const Icon(Icons.mic, color: Color(0xFFE53935), size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _listeningText.isEmpty
                  ? (_isBangla ? 'শুনছি... কথা বলুন' : 'Listening... Speak now')
                  : _listeningText,
              style:
              const TextStyle(fontSize: 13, color: Color(0xFFC62828)),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          GestureDetector(
            onTap: _toggleListening,
            child: const Icon(Icons.stop_circle,
                color: Color(0xFFE53935), size: 22),
          ),
        ],
      ),
    );
  }

  // ─── INPUT BAR ────────────────────────────────────────────────────────────────
  Widget _buildInputBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: EdgeInsets.fromLTRB(
          12, 10, 12, MediaQuery.of(context).padding.bottom + 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          AnimatedBuilder(
            animation: _micPulse,
            builder: (_, child) => Transform.scale(
              scale: _isListening ? _micPulse.value : 1.0,
              child: child,
            ),
            child: GestureDetector(
              onTap: _toggleListening,
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: _isListening
                        ? [const Color(0xFFE53935), const Color(0xFFFF7043)]
                        : AppColors.primaryGradient,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: (_isListening
                          ? const Color(0xFFE53935)
                          : AppColors.primaryBlue)
                          .withOpacity(0.35),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(
                  _isListening ? Icons.stop : Icons.mic,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(maxHeight: 120),
              decoration: BoxDecoration(
                color: AppColors.backgroundGray,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.dividerGray),
              ),
              child: TextField(
                controller: _textController,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                style: const TextStyle(
                    fontSize: 14, color: AppColors.textDark),
                decoration: InputDecoration(
                  hintText: _isBangla
                      ? AppStrings.typeMsgBn
                      : AppStrings.typeMsgEn,
                  hintStyle: const TextStyle(
                      fontSize: 13, color: AppColors.textLight),
                  border: InputBorder.none,
                  filled: false,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: () => _sendMessage(_textController.text),
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.accentTeal, Color(0xFF00BFA5)],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accentTeal.withOpacity(0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: const Icon(Icons.send_rounded,
                  color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _micAnimController.dispose();
    _typingAnimController.dispose();
    _speechToText.stop();
    _flutterTts.stop();
    super.dispose();
  }
}
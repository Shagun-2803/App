import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../core/app_colors.dart';
import '../../models/chat_message.dart';
import '../../providers/chat_provider.dart';
import '../../providers/vehicle_provider.dart';
import '../../providers/alert_provider.dart';
import '../../providers/theme_provider.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController      _scrollCtrl = ScrollController();
  bool _inputHasText = false;

  // Quick suggestion prompts shown when chat is empty
  static const List<String> _suggestions = [
    '🔋 Is my battery enough for 20 km?',
    '🌡️ Is my motor temperature normal?',
    '🔒 How does auto-lock work?',
    '⚡ Tips for extending EV battery life',
    '🛡️ Explain geofence alerts',
    '🚦 What speed is safe for my EV?',
  ];

  @override
  void initState() {
    super.initState();
    _inputCtrl.addListener(() {
      final has = _inputCtrl.text.trim().isNotEmpty;
      if (has != _inputHasText) setState(() => _inputHasText = has);
    });
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send(String text) async {
    if (text.trim().isEmpty) return;
    _inputCtrl.clear();
    setState(() => _inputHasText = false);

    final vehicle = context.read<VehicleProvider>();
    final alerts  = context.read<AlertProvider>();
    final chat    = context.read<ChatProvider>();

    await chat.sendMessage(
      text:             text,
      vehicleData:      vehicle.data,
      connectionStatus: vehicle.connectionStatus,
      recentAlerts:     alerts.alerts.take(5).toList(),
    );
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final chat    = context.watch<ChatProvider>();
    final vehicle = context.watch<VehicleProvider>();
    final isDark  = context.watch<ThemeProvider>().isDark;

    final bg     = isDark ? AppColors.darkBg      : AppColors.lightBg;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final card   = isDark ? AppColors.darkCard    : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder   : AppColors.lightBorder;
    final text   = isDark ? AppColors.darkText     : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim      : AppColors.lightDim;
    final accent = isDark ? AppColors.cyan         : AppColors.lightAccent;

    // Auto-scroll on new messages
    if (chat.messages.isNotEmpty) _scrollToBottom();

    return Scaffold(
      backgroundColor: bg,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            // ── Top bar ──────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(children: [
                _BackBtn(isDark: isDark),
                const SizedBox(width: 12),
                // ARIA avatar
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [accent, AppColors.purple],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [BoxShadow(
                        color: accent.withOpacity(0.3), blurRadius: 10)],
                  ),
                  child: const Center(child: Text('🤖',
                      style: TextStyle(fontSize: 18))),
                ),
                const SizedBox(width: 10),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('ARIA', style: GoogleFonts.orbitron(
                        fontSize: 14, fontWeight: FontWeight.w900,
                        color: text, letterSpacing: 0.12)),
                    Text(
                        vehicle.data != null
                            ? 'Vehicle data live · ${vehicle.data!.batteryPercent}% battery'
                            : 'General EV assistant',
                        style: GoogleFonts.rajdhani(
                            fontSize: 11, color: dim)),
                  ],
                )),
                // Vehicle context indicator
                _VehicleContextBadge(
                  hasData: vehicle.data != null,
                  isDark: isDark,
                ),
                const SizedBox(width: 8),
                // Clear chat
                if (chat.messages.isNotEmpty)
                  GestureDetector(
                    onTap: () => _showClearDialog(context, chat, isDark),
                    child: Container(
                      width: 34, height: 34,
                      decoration: BoxDecoration(
                          color: card, borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: border)),
                      child: Center(child: Text('🗑',
                          style: TextStyle(fontSize: 14,
                              color: text.withOpacity(0.5)))),
                    ),
                  ),
              ]),
            ),

            // ── Chat area ────────────────────
            Expanded(
              child: chat.messages.isEmpty
                  ? _EmptyState(
                suggestions: _suggestions,
                onSuggestion: _send,
                isDark: isDark,
                hasVehicleData: vehicle.data != null,
              )
                  : ListView.builder(
                controller: _scrollCtrl,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                itemCount: chat.messages.length,
                itemBuilder: (ctx, i) {
                  final msg = chat.messages[i];
                  // Show date separator between messages on different days
                  final showDate = i == 0 ||
                      !_sameDay(
                        chat.messages[i - 1].timestamp,
                        msg.timestamp,
                      );
                  return Column(children: [
                    if (showDate) _DateSeparator(
                        date: msg.timestamp, isDark: isDark),
                    _MessageBubble(
                      message: msg,
                      isDark: isDark,
                    ),
                  ]);
                },
              ),
            ),

            // ── Input bar ────────────────────
            Container(
              padding: EdgeInsets.fromLTRB(
                16, 12, 16,
                MediaQuery.of(context).viewInsets.bottom > 0 ? 12 : 20,
              ),
              decoration: BoxDecoration(
                color: surface,
                border: Border(top: BorderSide(color: border)),
              ),
              child: Row(children: [
                // Text field
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: card,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: border),
                    ),
                    child: Row(children: [
                      const SizedBox(width: 16),
                      Expanded(
                        child: TextField(
                          controller: _inputCtrl,
                          style: GoogleFonts.rajdhani(
                              fontSize: 14, color: text),
                          decoration: InputDecoration(
                            hintText: 'Ask ARIA anything...',
                            hintStyle: GoogleFonts.rajdhani(
                                fontSize: 14, color: dim),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                                vertical: 12),
                          ),
                          maxLines: 4,
                          minLines: 1,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (v) => _send(v),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ]),
                  ),
                ),
                const SizedBox(width: 10),
                // Send button
                GestureDetector(
                  onTap: _inputHasText
                      ? () => _send(_inputCtrl.text)
                      : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 46, height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _inputHasText
                          ? accent
                          : accent.withOpacity(0.2),
                      boxShadow: _inputHasText
                          ? [BoxShadow(
                          color: accent.withOpacity(0.35),
                          blurRadius: 14)]
                          : [],
                    ),
                    child: Icon(
                      Icons.send_rounded,
                      size: 18,
                      color: _inputHasText
                          ? Colors.black
                          : accent.withOpacity(0.4),
                    ),
                  ),
                ),
              ]),
            ),
          ],
        ),
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _showClearDialog(BuildContext ctx, ChatProvider chat, bool isDark) {
    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkCard : Colors.white,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        title: Text('Clear chat?', style: GoogleFonts.orbitron(
            fontSize: 14, fontWeight: FontWeight.w700,
            color: isDark ? AppColors.darkText : AppColors.lightText)),
        content: Text('This will delete all messages.',
            style: GoogleFonts.rajdhani(fontSize: 14,
                color: isDark ? AppColors.darkDim : AppColors.lightDim)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Cancel', style: GoogleFonts.rajdhani(
                  fontSize: 13,
                  color: isDark ? AppColors.darkDim : AppColors.lightDim))),
          TextButton(
              onPressed: () {
                chat.clearChat();
                Navigator.pop(ctx);
              },
              child: Text('Clear', style: GoogleFonts.rajdhani(
                  fontSize: 13, fontWeight: FontWeight.w700,
                  color: AppColors.red))),
        ],
      ),
    );
  }
}

// ── Supporting widgets ────────────────────────────────────────────────────────

class _VehicleContextBadge extends StatelessWidget {
  final bool hasData, isDark;
  const _VehicleContextBadge({required this.hasData, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final color = hasData ? AppColors.green : AppColors.orange;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: color.withOpacity(0.25)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 5, height: 5,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color)),
        const SizedBox(width: 5),
        Text(
          hasData ? 'LIVE' : 'OFFLINE',
          style: GoogleFonts.orbitron(
              fontSize: 8, fontWeight: FontWeight.w700,
              color: color, letterSpacing: 0.1),
        ),
      ]),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isDark;
  const _MessageBubble({required this.message, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final isUser  = message.isUser;
    final accent  = isDark ? AppColors.cyan        : AppColors.lightAccent;
    final card    = isDark ? AppColors.darkCard     : AppColors.lightCard;
    final border  = isDark ? AppColors.darkBorder   : AppColors.lightBorder;
    final text    = isDark ? AppColors.darkText      : AppColors.lightText;
    final dim     = isDark ? AppColors.darkDim       : AppColors.lightDim;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
        isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // ARIA avatar (only on left side)
          if (!isUser) ...[
            Container(
              width: 28, height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                    colors: [accent, AppColors.purple]),
              ),
              child: const Center(child: Text('🤖',
                  style: TextStyle(fontSize: 13))),
            ),
            const SizedBox(width: 8),
          ],

          // Bubble
          Flexible(
            child: Container(
              constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.75),
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isUser
                    ? accent.withOpacity(0.12)
                    : card,
                borderRadius: BorderRadius.only(
                  topLeft:     const Radius.circular(18),
                  topRight:    const Radius.circular(18),
                  bottomLeft:  Radius.circular(isUser ? 18 : 4),
                  bottomRight: Radius.circular(isUser ? 4  : 18),
                ),
                border: Border.all(
                    color: isUser
                        ? accent.withOpacity(0.25)
                        : message.isError
                        ? AppColors.red.withOpacity(0.3)
                        : border),
              ),
              child: message.isLoading
                  ? _TypingIndicator(color: accent)
                  : Text(
                message.content,
                style: GoogleFonts.rajdhani(
                  fontSize: 14,
                  color: message.isError ? AppColors.red : text,
                  height: 1.45,
                ),
              ),
            ),
          ),

          // User avatar (only on right side)
          if (isUser) ...[
            const SizedBox(width: 8),
            Container(
              width: 28, height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                    colors: [accent.withOpacity(0.4),
                      AppColors.purple.withOpacity(0.4)]),
                border: Border.all(color: accent.withOpacity(0.3)),
              ),
              child: const Center(child: Text('👩‍💻',
                  style: TextStyle(fontSize: 13))),
            ),
          ],
        ],
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  final Color color;
  const _TypingIndicator({required this.color});

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat();
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      ...List.generate(3, (i) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) {
          final delay  = i * 0.25;
          final t      = ((_c.value - delay) % 1.0).abs();
          final opacity = t < 0.5 ? t * 2 : (1 - t) * 2;
          return Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Opacity(
              opacity: opacity.clamp(0.2, 1.0),
              child: Container(
                width: 7, height: 7,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.color),
              ),
            ),
          );
        },
      )),
    ]);
  }
}

class _DateSeparator extends StatelessWidget {
  final DateTime date;
  final bool isDark;
  const _DateSeparator({required this.date, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final now       = DateTime.now();
    final today     = DateTime(now.year, now.month, now.day);
    final msgDay    = DateTime(date.year, date.month, date.day);
    final label     = msgDay == today ? 'Today' : _fmt(date);
    final dim       = isDark ? AppColors.darkDim : AppColors.lightDim;
    final border    = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(children: [
        Expanded(child: Divider(color: border, height: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(label, style: GoogleFonts.rajdhani(
              fontSize: 11, color: dim, letterSpacing: 0.06)),
        ),
        Expanded(child: Divider(color: border, height: 1)),
      ]),
    );
  }

  String _fmt(DateTime d) =>
      '${d.day} ${['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][d.month - 1]}';
}

class _EmptyState extends StatelessWidget {
  final List<String> suggestions;
  final ValueChanged<String> onSuggestion;
  final bool isDark, hasVehicleData;
  const _EmptyState({
    required this.suggestions,
    required this.onSuggestion,
    required this.isDark,
    required this.hasVehicleData,
  });

  @override
  Widget build(BuildContext context) {
    final text   = isDark ? AppColors.darkText  : AppColors.lightText;
    final dim    = isDark ? AppColors.darkDim   : AppColors.lightDim;
    final card   = isDark ? AppColors.darkCard  : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    final accent = isDark ? AppColors.cyan      : AppColors.lightAccent;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Column(children: [
        // ARIA intro
        Container(
          width: 80, height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [accent, AppColors.purple],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [BoxShadow(
                color: accent.withOpacity(0.25), blurRadius: 24,
                spreadRadius: 2)],
          ),
          child: const Center(child: Text('🤖',
              style: TextStyle(fontSize: 38))),
        ),
        const SizedBox(height: 16),
        Text('Hi Shagun! I\'m ARIA', style: GoogleFonts.orbitron(
            fontSize: 16, fontWeight: FontWeight.w900,
            color: text, letterSpacing: 0.06)),
        const SizedBox(height: 6),
        Text(
          hasVehicleData
              ? 'I have your live vehicle data. Ask me anything!'
              : 'Vehicle offline — I can still help with general EV questions.',
          style: GoogleFonts.rajdhani(
              fontSize: 13, color: dim, height: 1.4),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        // Live context pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: (hasVehicleData ? AppColors.green : AppColors.orange)
                .withOpacity(0.08),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(
                color: (hasVehicleData ? AppColors.green : AppColors.orange)
                    .withOpacity(0.25)),
          ),
          child: Text(
            hasVehicleData
                ? '⚡ Vehicle data injected into every message'
                : '📡 Connect vehicle for real-time answers',
            style: GoogleFonts.rajdhani(
                fontSize: 11,
                color: hasVehicleData ? AppColors.green : AppColors.orange,
                fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 24),
        // Suggestions
        Align(
          alignment: Alignment.centerLeft,
          child: Text('Try asking:', style: GoogleFonts.rajdhani(
              fontSize: 11, color: dim, letterSpacing: 0.12,
              fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8, runSpacing: 8,
          children: suggestions.map((s) => GestureDetector(
            onTap: () => onSuggestion(
                s.substring(s.indexOf(' ') + 1)), // strip emoji
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(100),
                border: Border.all(color: border),
              ),
              child: Text(s, style: GoogleFonts.rajdhani(
                  fontSize: 12, color: text, fontWeight: FontWeight.w600)),
            ),
          )).toList(),
        ),
      ]),
    );
  }
}

class _BackBtn extends StatelessWidget {
  final bool isDark;
  const _BackBtn({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final card   = isDark ? AppColors.darkCard   : AppColors.lightCard;
    final border = isDark ? AppColors.darkBorder  : AppColors.lightBorder;
    final text   = isDark ? AppColors.darkText     : AppColors.lightText;
    return GestureDetector(
      onTap: () => Navigator.pop(context),
      child: Container(
        width: 38, height: 38,
        decoration: BoxDecoration(
            color: card, borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border)),
        child: Center(child: Icon(
            Icons.arrow_back_ios_new, size: 14, color: text)),
      ),
    );
  }
}
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'kroniv_engine.dart';
import 'liquid_glass.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const KronivApp());
}

class KronivApp extends StatelessWidget {
  const KronivApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KRONIV',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: KronivPalette.bgDeep,
        colorScheme: const ColorScheme.dark(
          primary: KronivPalette.cyan,
          secondary: KronivPalette.green,
          surface: Color(0xFF101B2D),
        ),
      ),
      home: const KronivShell(),
    );
  }
}

class KronivShell extends StatefulWidget {
  const KronivShell({super.key});

  @override
  State<KronivShell> createState() => _KronivShellState();
}

class _KronivShellState extends State<KronivShell> with WidgetsBindingObserver {
  KronivData? _data;
  int _tab = 0;
  Map<String, dynamic> _usage = {'hasPermission': false, 'totalMinutes': 0, 'apps': []};

  final List<ChatMsg> _chat = [
    ChatMsg(
      isUser: false,
      text: 'Welcome back! Main tumhara KRONIV AI Coach hoon. Neeche quick buttons tap karo ya kuch bhi poocho — Offline & live Gemini dono ready hain.',
    ),
  ];

  // Focus timer state
  int _focusPresetMin = 25;
  int _remainingSec = 25 * 60;
  bool _timerRunning = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _boot();
  }

  Future<void> _boot() async {
    final loaded = await KronivData.load();
    final u = await UsageBridge.getTodayUsage();
    if (mounted) {
      setState(() {
        _data = loaded;
        _usage = u;
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      UsageBridge.getTodayUsage().then((u) {
        if (mounted) setState(() => _usage = u);
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  void _save() {
    setState(() {});
    _data?.save();
  }

  void _toggleTimer() {
    HapticFeedback.mediumImpact();
    if (_timerRunning) {
      _timer?.cancel();
      setState(() => _timerRunning = false);
      return;
    }
    setState(() => _timerRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_remainingSec <= 1) {
        t.cancel();
        _data?.focusedMinutesToday += _focusPresetMin;
        _data?.save();
        HapticFeedback.heavyImpact();
        setState(() {
          _timerRunning = false;
          _remainingSec = _focusPresetMin * 60;
        });
        _toast('+$_focusPresetMin min Deep Focus logged!');
      } else {
        setState(() => _remainingSec--);
      }
    });
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(color: KronivPalette.bgDeep, fontWeight: FontWeight.bold)),
        backgroundColor: KronivPalette.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data == null) {
      return const Scaffold(
        body: LiquidAuroraBackground(
          child: Center(child: KronivBrandMark(size: 68)),
        ),
      );
    }

    const navItems = [
      LiquidNavItem('Home', Icons.dashboard_rounded),
      LiquidNavItem('AI', Icons.auto_awesome_rounded),
      LiquidNavItem('Focus', Icons.timer_rounded),
      LiquidNavItem('Track', Icons.bar_chart_rounded),
      LiquidNavItem('Vault', Icons.shield_rounded),
    ];

    return Scaffold(
      extendBody: true,
      body: LiquidAuroraBackground(
        child: SafeArea(
          bottom: false,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            child: switch (_tab) {
              0 => _HomeView(
                  key: const ValueKey('home'),
                  data: data,
                  usage: _usage,
                  onChanged: _save,
                  onJumpTab: (i) => setState(() => _tab = i),
                  onGrantUsage: () => UsageBridge.openSettings(),
                  onToast: _toast,
                ),
              1 => _AiView(
                  key: const ValueKey('ai'),
                  data: data,
                  phoneMinutes: _usage['totalMinutes'] as int? ?? 0,
                  chat: _chat,
                  onNewMsg: () => setState(() {}),
                ),
              2 => _FocusView(
                  key: const ValueKey('focus'),
                  data: data,
                  presetMin: _focusPresetMin,
                  remainingSec: _remainingSec,
                  running: _timerRunning,
                  onPreset: (m) {
                    _timer?.cancel();
                    setState(() {
                      _timerRunning = false;
                      _focusPresetMin = m;
                      _remainingSec = m * 60;
                    });
                  },
                  onToggle: _toggleTimer,
                  onReset: () {
                    _timer?.cancel();
                    setState(() {
                      _timerRunning = false;
                      _remainingSec = _focusPresetMin * 60;
                    });
                  },
                  onLogNow: () {
                    _timer?.cancel();
                    final elapsed = ((_focusPresetMin * 60 - _remainingSec) ~/ 60).clamp(1, 300);
                    data.focusedMinutesToday += elapsed;
                    _save();
                    setState(() {
                      _timerRunning = false;
                      _remainingSec = _focusPresetMin * 60;
                    });
                    _toast('+$elapsed min logged!');
                  },
                ),
              3 => _TrackView(
                  key: const ValueKey('track'),
                  data: data,
                  onChanged: _save,
                ),
              _ => _VaultView(
                  key: const ValueKey('vault'),
                  data: data,
                  usage: _usage,
                  onChanged: _save,
                  onGrantUsage: () => UsageBridge.openSettings(),
                  onRefreshUsage: () async {
                    final u = await UsageBridge.getTodayUsage();
                    if (mounted) setState(() => _usage = u);
                  },
                  onToast: _toast,
                ),
            },
          ),
        ),
      ),
      bottomNavigationBar: LiquidCrystalNavBar(
        items: navItems,
        selectedIndex: _tab,
        onTap: (i) => setState(() => _tab = i),
      ),
    );
  }
}

// ---------------- 1. HOME COCKPIT ----------------
class _HomeView extends StatelessWidget {
  final KronivData data;
  final Map<String, dynamic> usage;
  final VoidCallback onChanged;
  final ValueChanged<int> onJumpTab;
  final VoidCallback onGrantUsage;
  final ValueChanged<String> onToast;

  const _HomeView({
    super.key,
    required this.data,
    required this.usage,
    required this.onChanged,
    required this.onJumpTab,
    required this.onGrantUsage,
    required this.onToast,
  });

  @override
  Widget build(BuildContext context) {
    final hr = DateTime.now().hour;
    final greet = hr < 12 ? 'Good Morning' : (hr < 17 ? 'Good Afternoon' : 'Good Evening');
    final phoneMin = usage['totalMinutes'] as int? ?? 0;
    final hasPerm = usage['hasPermission'] == true;
    final limit = data.dailyPhoneLimitMinutes.clamp(60, 720);
    final ratio = (phoneMin / limit).clamp(0.0, 1.0);
    final over = hasPerm && phoneMin >= limit;
    final shieldColor = over
        ? KronivPalette.coral
        : (!hasPerm ? KronivPalette.amber : KronivPalette.cyan);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 108),
      children: [
        // Brand Header
        Row(
          children: [
            const KronivBrandMark(size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$greet, ${data.userName}',
                    style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    'KRONIV • ${data.lastDate}',
                    style: const TextStyle(color: KronivPalette.cyan, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1),
                  ),
                ],
              ),
            ),
            LiquidGlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              radius: 20,
              accent: KronivPalette.amber,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.local_fire_department_rounded, color: KronivPalette.amber, size: 17),
                  const SizedBox(width: 4),
                  Text('${data.streakDays}d', style: const TextStyle(color: KronivPalette.amber, fontWeight: FontWeight.w900)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Hero Score Ring Glass Card
        LiquidGlassCard(
          accent: KronivPalette.cyan,
          child: Row(
            children: [
              LiquidScoreRing(score: data.scorePercent, size: 108),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${data.tasks.where((t) => t['status'] == 2).length}/${data.tasks.length} Tasks Done',
                      style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Focus: ${UsageBridge.formatMinutes(data.focusedMinutesToday)} • Habits: ${data.habits.where((e) => e).length}/8',
                      style: const TextStyle(color: KronivPalette.green, fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        LiquidButton(
                          label: '+ Task',
                          icon: Icons.add_rounded,
                          filled: true,
                          color: KronivPalette.cyan,
                          onTap: () => _showAddTaskDialog(context),
                        ),
                        LiquidButton(
                          label: 'Ask AI',
                          icon: Icons.auto_awesome_rounded,
                          color: KronivPalette.green,
                          onTap: () => onJumpTab(1),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Phone Usage Shield Alert Card
        LiquidGlassCard(
          accent: shieldColor,
          padding: const EdgeInsets.all(14),
          onTap: hasPerm ? () => onJumpTab(2) : onGrantUsage,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    over ? Icons.warning_amber_rounded : Icons.shield_rounded,
                    color: shieldColor,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      !hasPerm
                          ? 'Enable Phone Screen Monitor (5h Warning)'
                          : over
                              ? 'WARNING: ${UsageBridge.formatMinutes(phoneMin)} Crossed!'
                              : 'Phone Shield: ${UsageBridge.formatMinutes(phoneMin)} / ${UsageBridge.formatMinutes(limit)}',
                      style: TextStyle(color: shieldColor, fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                  ),
                ],
              ),
              if (hasPerm) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 7,
                    backgroundColor: Colors.white.withValues(alpha: 0.12),
                    valueColor: AlwaysStoppedAnimation(shieldColor),
                  ),
                ),
              ] else ...[
                const SizedBox(height: 4),
                const Text(
                  'Tap once to allow Usage Access so Kroniv warns you when distracted.',
                  style: TextStyle(color: KronivPalette.textMuted, fontSize: 11),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Morning Lock-In Top 3 Goals
        LiquidGlassCard(
          accent: KronivPalette.green,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Morning Lock-In • Top 3 Goals',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              ...data.goals.map((g) {
                final done = g['done'] == true;
                return InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    g['done'] = !done;
                    onChanged();
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        Icon(
                          done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                          color: done ? KronivPalette.green : KronivPalette.textMuted,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            g['title'].toString(),
                            style: TextStyle(
                              color: done ? KronivPalette.textMuted : Colors.white,
                              decoration: done ? TextDecoration.lineThrough : null,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Tasks List
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Text(
            "Today's Action Queue",
            style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(height: 6),
        ...data.tasks.asMap().entries.map((entry) {
          final i = entry.key;
          final t = entry.value;
          final status = (t['status'] as int?) ?? 0; // 0=pending,1=running,2=done
          final sColor = status == 2
              ? KronivPalette.green
              : status == 1
                  ? KronivPalette.cyan
                  : KronivPalette.textMuted;
          final pColor = t['priority'] == 'Urgent' ? KronivPalette.coral : KronivPalette.cyan;

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: LiquidGlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              accent: status == 2 ? KronivPalette.green : pColor,
              onTap: () {
                t['status'] = (status + 1) % 3;
                onChanged();
              },
              child: Row(
                children: [
                  Icon(
                    status == 2
                        ? Icons.check_circle_rounded
                        : status == 1
                            ? Icons.play_circle_fill_rounded
                            : Icons.radio_button_unchecked_rounded,
                    color: sColor,
                    size: 26,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t['title'].toString(),
                          style: TextStyle(
                            color: status == 2 ? KronivPalette.textMuted : Colors.white,
                            decoration: status == 2 ? TextDecoration.lineThrough : null,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${t['cat']} • ${t['priority']} • ${t['min']}m',
                          style: TextStyle(color: pColor, fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: KronivPalette.textMuted, size: 20),
                    onPressed: () {
                      data.tasks.removeAt(i);
                      onChanged();
                    },
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  void _showAddTaskDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    final minCtrl = TextEditingController(text: '45');
    String prio = 'Urgent';
    String cat = 'Coding';
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: const Color(0xFF101C2E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: const Text('New Task', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Task Title')),
              const SizedBox(height: 8),
              TextField(controller: minCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Minutes')),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                children: ['Urgent', 'Important', 'Optional'].map((p) {
                  return ChoiceChip(
                    label: Text(p),
                    selected: prio == p,
                    onSelected: (_) => setS(() => prio = p),
                  );
                }).toList(),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: ['Coding', 'RRB', 'Diploma', 'Income', 'Fitness'].map((c) {
                  return ChoiceChip(
                    label: Text(c),
                    selected: cat == c,
                    onSelected: (_) => setS(() => cat = c),
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            LiquidButton(
              label: 'Add',
              filled: true,
              color: KronivPalette.cyan,
              onTap: () {
                if (titleCtrl.text.trim().isNotEmpty) {
                  data.tasks.add({
                    'title': titleCtrl.text.trim(),
                    'cat': cat,
                    'priority': prio,
                    'min': int.tryParse(minCtrl.text) ?? 30,
                    'status': 0,
                    'reason': '',
                  });
                  onChanged();
                  Navigator.pop(ctx);
                  onToast('Task added!');
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- 2. ADVANCED AI COACH ----------------
class _AiView extends StatefulWidget {
  final KronivData data;
  final int phoneMinutes;
  final List<ChatMsg> chat;
  final VoidCallback onNewMsg;

  const _AiView({
    super.key,
    required this.data,
    required this.phoneMinutes,
    required this.chat,
    required this.onNewMsg,
  });

  @override
  State<_AiView> createState() => _AiViewState();
}

class _AiViewState extends State<_AiView> {
  final _ctrl = TextEditingController();
  bool _thinking = false;

  Future<void> _send(String text) async {
    if (text.trim().isEmpty || _thinking) return;
    _ctrl.clear();
    widget.chat.add(ChatMsg(isUser: true, text: text.trim()));
    setState(() => _thinking = true);
    final reply = await KronivAI.ask(
      prompt: text.trim(),
      data: widget.data,
      phoneMinutes: widget.phoneMinutes,
    );
    widget.chat.add(ChatMsg(isUser: false, text: reply));
    if (mounted) {
      setState(() => _thinking = false);
      widget.onNewMsg();
    }
  }

  @override
  Widget build(BuildContext context) {
    final liveMode = widget.data.geminiApiKey.trim().isNotEmpty;
    final quickPrompts = [
      'Aaj ka plan batao',
      'Focus rescue',
      'RRB boost tip',
      'Money audit',
      'Roast my laziness',
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: LiquidGlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            accent: liveMode ? KronivPalette.green : KronivPalette.violet,
            child: Row(
              children: [
                const Icon(Icons.auto_awesome_rounded, color: KronivPalette.cyan, size: 28),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('KRONIV AI Coach', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                      Text(
                        liveMode ? 'Live Gemini 2.0 Flash Active' : 'Smart Offline Engine (Add key in Vault)',
                        style: TextStyle(color: liveMode ? KronivPalette.green : KronivPalette.textMuted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: quickPrompts.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) => LiquidButton(
              label: quickPrompts[i],
              color: KronivPalette.cyan,
              onTap: () => _send(quickPrompts[i]),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            itemCount: widget.chat.length + (_thinking ? 1 : 0),
            itemBuilder: (_, i) {
              if (_thinking && i == widget.chat.length) {
                return const Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text('Thinking...', style: TextStyle(color: KronivPalette.cyan, fontStyle: FontStyle.italic)),
                  ),
                );
              }
              final m = widget.chat[i];
              return Align(
                alignment: m.isUser ? Alignment.centerRight : Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
                    child: LiquidGlassCard(
                      padding: const EdgeInsets.all(13),
                      radius: 20,
                      accent: m.isUser ? KronivPalette.cyan : KronivPalette.green,
                      child: Text(m.text, style: const TextStyle(color: Colors.white, fontSize: 13.5, height: 1.38)),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 102),
          child: LiquidGlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            radius: 28,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      hintText: 'Ask your AI coach...',
                      hintStyle: TextStyle(color: KronivPalette.textMuted),
                      border: InputBorder.none,
                    ),
                    onSubmitted: _send,
                  ),
                ),
                LiquidButton(
                  label: 'Send',
                  icon: Icons.send_rounded,
                  filled: true,
                  color: KronivPalette.cyan,
                  onTap: () => _send(_ctrl.text),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------- 3. FOCUS ORB ----------------
class _FocusView extends StatelessWidget {
  final KronivData data;
  final int presetMin;
  final int remainingSec;
  final bool running;
  final ValueChanged<int> onPreset;
  final VoidCallback onToggle;
  final VoidCallback onReset;
  final VoidCallback onLogNow;

  const _FocusView({
    super.key,
    required this.data,
    required this.presetMin,
    required this.remainingSec,
    required this.running,
    required this.onPreset,
    required this.onToggle,
    required this.onReset,
    required this.onLogNow,
  });

  @override
  Widget build(BuildContext context) {
    final mm = (remainingSec ~/ 60).toString().padLeft(2, '0');
    final ss = (remainingSec % 60).toString().padLeft(2, '0');
    final pct = ((1 - (remainingSec / (presetMin * 60))) * 100).round().clamp(0, 100);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
      children: [
        const Text('Deep Focus Mode', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 4),
        const Text('Put phone face-down. Let the liquid ring run.', style: TextStyle(color: KronivPalette.textMuted)),
        const SizedBox(height: 18),
        LiquidGlassCard(
          accent: running ? KronivPalette.cyan : KronivPalette.green,
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              LiquidScoreRing(score: pct, size: 210),
              const SizedBox(height: 16),
              Text(
                '$mm:$ss',
                style: const TextStyle(color: Colors.white, fontSize: 52, fontWeight: FontWeight.w900, letterSpacing: 2),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: [15, 25, 50, 90].map((m) {
                  return LiquidButton(
                    label: '${m}m',
                    color: KronivPalette.cyan,
                    filled: presetMin == m,
                    onTap: () => onPreset(m),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  LiquidButton(
                    label: running ? 'Pause' : 'Start Focus',
                    icon: running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    filled: true,
                    color: running ? KronivPalette.amber : KronivPalette.green,
                    onTap: onToggle,
                  ),
                  const SizedBox(width: 10),
                  LiquidButton(label: 'Reset', icon: Icons.refresh_rounded, onTap: onReset),
                ],
              ),
              const SizedBox(height: 12),
              LiquidButton(label: 'Finish & Save Minutes', icon: Icons.save_rounded, color: KronivPalette.violet, onTap: onLogNow),
            ],
          ),
        ),
        const SizedBox(height: 14),
        LiquidGlassCard(
          accent: KronivPalette.cyan,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Today's Focused Time", style: TextStyle(color: KronivPalette.textMuted, fontSize: 13)),
              Text(
                UsageBridge.formatMinutes(data.focusedMinutesToday),
                style: const TextStyle(color: KronivPalette.cyan, fontSize: 22, fontWeight: FontWeight.w900),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------- 4. TRACKERS ----------------
class _TrackView extends StatelessWidget {
  final KronivData data;
  final VoidCallback onChanged;
  const _TrackView({super.key, required this.data, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const habitLabels = [
      'College Attendance',
      'Diploma Revision (1h+)',
      'RRB Practice (20 Qs)',
      'Coding & AI Output',
      'Income / Client Action',
      'Fitness (30m Workout)',
      'English Speaking (30m)',
      'Phone Under Limit',
    ];

    final scores = [
      ...data.history.map((h) => h['score'] as int? ?? 0),
      data.scorePercent,
    ];
    final last30 = scores.length > 30 ? scores.sublist(scores.length - 30) : scores;
    final padded = [...List<int>.filled(30 - last30.length, -1), ...last30];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
      children: [
        const Text('Trackers & Heatmap', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        LiquidGlassCard(
          accent: KronivPalette.green,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('30-Day Consistency Grid', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 10,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                ),
                itemCount: 30,
                itemBuilder: (_, i) {
                  final s = padded[i];
                  final c = s < 0
                      ? Colors.white.withValues(alpha: 0.08)
                      : s < 40
                          ? KronivPalette.green.withValues(alpha: 0.25)
                          : s < 70
                              ? KronivPalette.green.withValues(alpha: 0.58)
                              : KronivPalette.green;
                  return Container(
                    decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(6)),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        LiquidGlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Daily Scorecard (${data.habits.where((e) => e).length}/8)',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 6),
              ...List.generate(8, (i) {
                final v = data.habits[i];
                return InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    data.habits[i] = !v;
                    onChanged();
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Icon(v ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                            color: v ? KronivPalette.green : KronivPalette.textMuted),
                        const SizedBox(width: 10),
                        Text(habitLabels[i], style: const TextStyle(color: Colors.white, fontSize: 14)),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 14),
        const Text('RRB Group D Tracker', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
        const SizedBox(height: 8),
        ...data.rrbSubjects.map((s) {
          final att = s['att'] as int? ?? 0;
          final cor = s['cor'] as int? ?? 0;
          final acc = att == 0 ? 0 : ((cor * 100) / att).round();
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: LiquidGlassCard(
              accent: KronivPalette.cyan,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${s['name']}  •  PYQ: ${s['pyq']}  •  Acc: $acc%',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      LiquidButton(label: '+10 PYQ', onTap: () { s['pyq'] = (s['pyq'] as int) + 10; onChanged(); }),
                      LiquidButton(label: '+1 Hit', color: KronivPalette.green, onTap: () { s['att'] = att + 1; s['cor'] = cor + 1; onChanged(); }),
                      LiquidButton(label: '+1 Miss', color: KronivPalette.coral, onTap: () { s['att'] = att + 1; onChanged(); }),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

// ---------------- 5. VAULT (MONEY + SHIELD + AI KEY + BACKUP) ----------------
class _VaultView extends StatelessWidget {
  final KronivData data;
  final Map<String, dynamic> usage;
  final VoidCallback onChanged;
  final VoidCallback onGrantUsage;
  final Future<void> Function() onRefreshUsage;
  final ValueChanged<String> onToast;

  const _VaultView({
    super.key,
    required this.data,
    required this.usage,
    required this.onChanged,
    required this.onGrantUsage,
    required this.onRefreshUsage,
    required this.onToast,
  });

  @override
  Widget build(BuildContext context) {
    final balance = data.totalIncome - data.totalExpense;
    final hasPerm = usage['hasPermission'] == true;
    final apps = (usage['apps'] as List?) ?? [];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
      children: [
        const Text('Vault & Shield', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),

        // Money Summary
        Row(
          children: [
            Expanded(
              child: LiquidGlassCard(
                accent: KronivPalette.green,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('INCOME', style: TextStyle(color: KronivPalette.textMuted, fontSize: 10, fontWeight: FontWeight.bold)),
                    Text('₹${data.totalIncome}', style: const TextStyle(color: KronivPalette.green, fontSize: 22, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: LiquidGlassCard(
                accent: KronivPalette.coral,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('EXPENSE', style: TextStyle(color: KronivPalette.textMuted, fontSize: 10, fontWeight: FontWeight.bold)),
                    Text('₹${data.totalExpense}', style: const TextStyle(color: KronivPalette.coral, fontSize: 22, fontWeight: FontWeight.w900)),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LiquidGlassCard(
          accent: KronivPalette.cyan,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('NET BALANCE', style: TextStyle(color: KronivPalette.textMuted, fontSize: 11, fontWeight: FontWeight.bold)),
                  Text('₹$balance', style: const TextStyle(color: KronivPalette.cyan, fontSize: 26, fontWeight: FontWeight.w900)),
                ],
              ),
              LiquidButton(label: '+ Entry', filled: true, color: KronivPalette.cyan, onTap: () => _addMoney(context)),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Phone Usage Monitor
        LiquidGlassCard(
          accent: KronivPalette.amber,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Phone Usage Monitor', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 4),
              Text('Warning Limit: ${UsageBridge.formatMinutes(data.dailyPhoneLimitMinutes)}',
                  style: const TextStyle(color: KronivPalette.cyan, fontWeight: FontWeight.bold)),
              Slider(
                value: (data.dailyPhoneLimitMinutes / 60).clamp(1, 8).toDouble(),
                min: 1,
                max: 8,
                divisions: 7,
                activeColor: KronivPalette.cyan,
                onChanged: (v) {
                  data.dailyPhoneLimitMinutes = v.round() * 60;
                  onChanged();
                },
              ),
              Wrap(
                spacing: 8,
                children: [
                  LiquidButton(label: hasPerm ? 'Usage Settings' : 'Enable Monitor', filled: true, onTap: onGrantUsage),
                  LiquidButton(label: 'Refresh', icon: Icons.refresh_rounded, color: KronivPalette.green, onTap: () async {
                    await onRefreshUsage();
                    onToast('Usage refreshed!');
                  }),
                ],
              ),
              if (hasPerm && apps.isNotEmpty) ...[
                const SizedBox(height: 10),
                ...apps.map((a) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(a['label'].toString(), style: const TextStyle(color: Colors.white, fontSize: 12)),
                          Text(UsageBridge.formatMinutes(a['minutes'] as int),
                              style: const TextStyle(color: KronivPalette.cyan, fontWeight: FontWeight.bold, fontSize: 12)),
                        ],
                      ),
                    )),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Gemini API Key & Backup
        LiquidGlassCard(
          accent: KronivPalette.violet,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Live Gemini AI & Backup', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  LiquidButton(
                    label: 'Set Gemini Key',
                    icon: Icons.key_rounded,
                    color: KronivPalette.violet,
                    onTap: () => _editGeminiKey(context),
                  ),
                  LiquidButton(
                    label: 'Copy JSON Backup',
                    icon: Icons.copy_rounded,
                    color: KronivPalette.green,
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: jsonEncode(data.toJson())));
                      onToast('Backup JSON copied!');
                    },
                  ),
                  LiquidButton(
                    label: 'Reset Today',
                    icon: Icons.restart_alt_rounded,
                    color: KronivPalette.coral,
                    onTap: () {
                      data.focusedMinutesToday = 0;
                      for (final g in data.goals) {
                        g['done'] = false;
                      }
                      for (final t in data.tasks) {
                        t['status'] = 0;
                      }
                      data.habits = List<bool>.filled(8, false);
                      onChanged();
                      onToast('Today reset.');
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _addMoney(BuildContext context) {
    final tCtrl = TextEditingController();
    final aCtrl = TextEditingController();
    bool income = false;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: const Color(0xFF101C2E),
          title: const Text('Add Money Entry', style: TextStyle(color: Colors.white)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(label: const Text('Expense'), selected: !income, onSelected: (_) => setS(() => income = false)),
                  ChoiceChip(label: const Text('Income'), selected: income, onSelected: (_) => setS(() => income = true)),
                ],
              ),
              TextField(controller: tCtrl, decoration: const InputDecoration(labelText: 'Title')),
              TextField(controller: aCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount (₹)')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            LiquidButton(
              label: 'Save',
              filled: true,
              onTap: () {
                final amt = int.tryParse(aCtrl.text) ?? 0;
                if (tCtrl.text.trim().isNotEmpty && amt > 0) {
                  data.moneyEntries.insert(0, {'title': tCtrl.text.trim(), 'amount': amt, 'income': income, 'cat': income ? 'Income' : 'Misc'});
                  onChanged();
                  Navigator.pop(ctx);
                  onToast('Entry saved!');
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  void _editGeminiKey(BuildContext context) {
    final ctrl = TextEditingController(text: data.geminiApiKey);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF101C2E),
        title: const Text('Gemini API Key (Optional)', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          decoration: const InputDecoration(hintText: 'AIza... (stored locally only)'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          LiquidButton(
            label: 'Save',
            filled: true,
            color: KronivPalette.green,
            onTap: () {
              data.geminiApiKey = ctrl.text.trim();
              onChanged();
              Navigator.pop(ctx);
              onToast(data.geminiApiKey.isEmpty ? 'Offline AI active.' : 'Live Gemini AI enabled!');
            },
          ),
        ],
      ),
    );
  }
}

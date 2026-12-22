import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class UsageBridge {
  static const _channel = MethodChannel('com.kroniv.app/usage');

  static Future<Map<String, dynamic>> getTodayUsage() async {
    try {
      final res = await _channel.invokeMethod('getTodayUsage');
      if (res is Map) {
        return {
          'hasPermission': res['hasPermission'] == true,
          'totalMinutes': (res['totalMinutes'] as num?)?.toInt() ?? 0,
          'apps': (res['apps'] as List?)
                  ?.map((e) => {
                        'label': e['label']?.toString() ?? 'App',
                        'minutes': (e['minutes'] as num?)?.toInt() ?? 0,
                      })
                  .toList() ??
              [],
        };
      }
    } catch (_) {}
    return {'hasPermission': false, 'totalMinutes': 0, 'apps': <Map<String, dynamic>>[]};
  }

  static Future<void> openSettings() async {
    try {
      await _channel.invokeMethod('openSettings');
    } catch (_) {}
  }

  static String formatMinutes(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return h > 0 ? '${h}h ${m}m' : '${m}m';
  }
}

class ChatMsg {
  final bool isUser;
  final String text;
  ChatMsg({required this.isUser, required this.text});
}

class KronivData {
  String lastDate;
  String userName;
  String geminiApiKey;
  int dailyPhoneLimitMinutes;
  int focusedMinutesToday;
  int monthlySavingsGoal;
  String todayMood;
  String todayNote;
  List<Map<String, dynamic>> goals;
  List<Map<String, dynamic>> tasks;
  List<Map<String, dynamic>> timeBlocks;
  List<Map<String, dynamic>> rrbSubjects;
  List<Map<String, dynamic>> diplomaSubjects;
  List<Map<String, dynamic>> moneyEntries;
  List<bool> habits;
  List<Map<String, dynamic>> history;

  KronivData({
    required this.lastDate,
    required this.userName,
    required this.geminiApiKey,
    required this.dailyPhoneLimitMinutes,
    required this.focusedMinutesToday,
    required this.monthlySavingsGoal,
    required this.todayMood,
    required this.todayNote,
    required this.goals,
    required this.tasks,
    required this.timeBlocks,
    required this.rrbSubjects,
    required this.diplomaSubjects,
    required this.moneyEntries,
    required this.habits,
    required this.history,
  });

  static String todayKey() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  static KronivData initial() => KronivData(
        lastDate: todayKey(),
        userName: 'Aman',
        geminiApiKey: '',
        dailyPhoneLimitMinutes: 300,
        focusedMinutesToday: 0,
        monthlySavingsGoal: 1500,
        todayMood: 'Good',
        todayNote: '',
        goals: [
          {'title': 'Diploma notes & 1 hr revision', 'done': false},
          {'title': 'RRB 20 MCQs + error notebook', 'done': false},
          {'title': 'AMAN VOICE AI coding sprint (1h)', 'done': false},
        ],
        tasks: [
          {'title': 'Hostel bodyweight workout', 'cat': 'Fitness', 'priority': 'Important', 'min': 30, 'status': 0, 'reason': ''},
          {'title': 'RRB Math / Science PYQs', 'cat': 'RRB', 'priority': 'Urgent', 'min': 45, 'status': 0, 'reason': ''},
          {'title': 'English speaking practice', 'cat': 'English', 'priority': 'Important', 'min': 30, 'status': 0, 'reason': ''},
          {'title': 'Part-time work / client outreach', 'cat': 'Income', 'priority': 'Urgent', 'min': 120, 'status': 0, 'reason': ''},
          {'title': 'AMAN VOICE AI sprint', 'cat': 'Coding', 'priority': 'Important', 'min': 60, 'status': 0, 'reason': ''},
          {'title': 'Diploma Sem-2 revision', 'cat': 'Diploma', 'priority': 'Urgent', 'min': 60, 'status': 0, 'reason': ''},
        ],
        timeBlocks: [
          {'time': '07:00 - 07:25', 'title': 'Morning Lock-In + Setup', 'done': false},
          {'time': '07:25 - 07:55', 'title': 'Hostel Workout', 'done': false},
          {'time': '08:00 - 08:45', 'title': 'RRB Prep + 20 Qs', 'done': false},
          {'time': '08:45 - 09:15', 'title': 'English Speaking', 'done': false},
          {'time': '10:00 - 17:00', 'title': 'College (GPJ)', 'done': false},
          {'time': '17:30 - 20:00', 'title': 'Part-Time Work', 'done': false},
          {'time': '20:45 - 22:00', 'title': 'Coding & AI Build', 'done': false},
          {'time': '22:00 - 23:00', 'title': 'Diploma Self-Study', 'done': false},
        ],
        rrbSubjects: [
          {'name': 'Mathematics', 'pyq': 0, 'att': 0, 'cor': 0},
          {'name': 'Reasoning', 'pyq': 0, 'att': 0, 'cor': 0},
          {'name': 'General Science', 'pyq': 0, 'att': 0, 'cor': 0},
          {'name': 'GA & Current Affairs', 'pyq': 0, 'att': 0, 'cor': 0},
        ],
        diplomaSubjects: [
          {'name': 'Applied Physics II', 'prac': false, 'rev': 0},
          {'name': 'Applied Maths II', 'prac': false, 'rev': 0},
          {'name': 'Electronics Core', 'prac': false, 'rev': 0},
          {'name': 'IT & Programming Lab', 'prac': false, 'rev': 0},
        ],
        moneyEntries: [
          {'title': 'Family Support', 'amount': 4500, 'income': true, 'cat': 'Family'},
          {'title': 'Mess Fee', 'amount': 3000, 'income': false, 'cat': 'Mess'},
          {'title': 'Local Travel', 'amount': 500, 'income': false, 'cat': 'Travel'},
        ],
        habits: List<bool>.filled(8, false),
        history: [],
      );

  int get scorePercent {
    final total = goals.length + tasks.length + habits.length;
    if (total == 0) return 0;
    final done = goals.where((g) => g['done'] == true).length +
        tasks.where((t) => t['status'] == 2).length +
        habits.where((h) => h).length;
    return ((done * 100) / total).round().clamp(0, 100);
  }

  int get streakDays {
    var s = scorePercent >= 50 ? 1 : 0;
    for (final h in history.reversed) {
      if ((h['score'] as int? ?? 0) >= 50) {
        s++;
      } else {
        break;
      }
    }
    return s;
  }

  int get totalIncome => moneyEntries
      .where((e) => e['income'] == true)
      .fold(0, (a, b) => a + (b['amount'] as int));

  int get totalExpense => moneyEntries
      .where((e) => e['income'] == false)
      .fold(0, (a, b) => a + (b['amount'] as int));

  Map<String, dynamic> toJson() => {
        'lastDate': lastDate,
        'userName': userName,
        'geminiApiKey': geminiApiKey,
        'dailyPhoneLimitMinutes': dailyPhoneLimitMinutes,
        'focusedMinutesToday': focusedMinutesToday,
        'monthlySavingsGoal': monthlySavingsGoal,
        'todayMood': todayMood,
        'todayNote': todayNote,
        'goals': goals,
        'tasks': tasks,
        'timeBlocks': timeBlocks,
        'rrbSubjects': rrbSubjects,
        'diplomaSubjects': diplomaSubjects,
        'moneyEntries': moneyEntries,
        'habits': habits,
        'history': history,
      };

  static KronivData fromJson(Map<String, dynamic> m) {
    final base = initial();
    List<Map<String, dynamic>> castList(dynamic v, List<Map<String, dynamic>> fallback) {
      if (v is List) {
        return v.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      }
      return fallback;
    }

    return KronivData(
      lastDate: m['lastDate']?.toString() ?? base.lastDate,
      userName: m['userName']?.toString() ?? 'Aman',
      geminiApiKey: m['geminiApiKey']?.toString() ?? '',
      dailyPhoneLimitMinutes: (m['dailyPhoneLimitMinutes'] as num?)?.toInt() ?? 300,
      focusedMinutesToday: (m['focusedMinutesToday'] as num?)?.toInt() ?? 0,
      monthlySavingsGoal: (m['monthlySavingsGoal'] as num?)?.toInt() ?? 1500,
      todayMood: m['todayMood']?.toString() ?? 'Good',
      todayNote: m['todayNote']?.toString() ?? '',
      goals: castList(m['goals'], base.goals),
      tasks: castList(m['tasks'], base.tasks),
      timeBlocks: castList(m['timeBlocks'], base.timeBlocks),
      rrbSubjects: castList(m['rrbSubjects'], base.rrbSubjects),
      diplomaSubjects: castList(m['diplomaSubjects'], base.diplomaSubjects),
      moneyEntries: castList(m['moneyEntries'], base.moneyEntries),
      habits: (m['habits'] is List && (m['habits'] as List).length == 8)
          ? (m['habits'] as List).map((e) => e == true).toList()
          : base.habits,
      history: castList(m['history'], []),
    );
  }

  static Future<KronivData> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('kroniv_v3_state');
    if (raw == null || raw.isEmpty) {
      final fresh = initial();
      await fresh.save();
      return fresh;
    }
    try {
      final data = fromJson(jsonDecode(raw) as Map<String, dynamic>);
      final today = todayKey();
      if (data.lastDate != today) {
        data.history.add({
          'date': data.lastDate,
          'score': data.scorePercent,
          'focus': data.focusedMinutesToday,
        });
        if (data.history.length > 45) {
          data.history = data.history.sublist(data.history.length - 45);
        }
        data.lastDate = today;
        data.focusedMinutesToday = 0;
        data.todayNote = '';
        for (final g in data.goals) {
          g['done'] = false;
        }
        for (final t in data.tasks) {
          t['status'] = 0;
          t['reason'] = '';
        }
        for (final b in data.timeBlocks) {
          b['done'] = false;
        }
        data.habits = List<bool>.filled(8, false);
        await data.save();
      }
      return data;
    } catch (_) {
      final fresh = initial();
      await fresh.save();
      return fresh;
    }
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('kroniv_v3_state', jsonEncode(toJson()));
  }
}

/// Dual-mode AI Coach: live Gemini API if key provided, else smart offline engine.
class KronivAI {
  static Future<String> ask({
    required String prompt,
    required KronivData data,
    required int phoneMinutes,
  }) async {
    final key = data.geminiApiKey.trim();
    if (key.isNotEmpty) {
      try {
        final contextStr =
            'User: ${data.userName}. Daily Score: ${data.scorePercent}%. Streak: ${data.streakDays}d. '
            'Focus today: ${data.focusedMinutesToday}m. Phone screen time: ${phoneMinutes}m / ${data.dailyPhoneLimitMinutes}m. '
            'Income: ₹${data.totalIncome}, Expense: ₹${data.totalExpense}. '
            'Tasks pending: ${data.tasks.where((t) => t['status'] != 2).map((t) => t['title']).join(', ')}. '
            'Reply in short, sharp, practical Hinglish (max 4 lines, no generic fluff).';

        final url = Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent');
        final res = await http.post(
          url,
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': key,
          },
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': '$contextStr\n\nUser asks: $prompt'}
                ]
              }
            ]
          }),
        );
        if (res.statusCode == 200) {
          final json = jsonDecode(res.body) as Map<String, dynamic>;
          final text = json['candidates']?[0]?['content']?['parts']?[0]?['text'];
          if (text is String && text.trim().isNotEmpty) {
            return text.trim();
          }
        }
        final snippet = res.body.length > 220 ? res.body.substring(0, 220) : res.body;
        return 'Gemini Error ${res.statusCode}: $snippet\n\n' +
            _offlineBrain(prompt.toLowerCase(), data, phoneMinutes);
      } catch (e) {
        return 'Connection Error: $e\n\n' +
            _offlineBrain(prompt.toLowerCase(), data, phoneMinutes);
      }
    }

    return _offlineBrain(prompt.toLowerCase(), data, phoneMinutes);
  }

  static String _offlineBrain(String q, KronivData data, int phoneMinutes) {
    final pending = data.tasks.where((t) => t['status'] != 2).toList();
    final urgent = pending.where((t) => t['priority'] == 'Urgent').toList();
    final balance = data.totalIncome - data.totalExpense;
    final overLimit = phoneMinutes >= data.dailyPhoneLimitMinutes;

    if (q.contains('focus') || q.contains('distract') || q.contains('phone') || q.contains('scroll')) {
      return overLimit
          ? 'ALERT: Phone usage ${UsageBridge.formatMinutes(phoneMinutes)} cross kar chuka hai (limit ${UsageBridge.formatMinutes(data.dailyPhoneLimitMinutes)}). Abhi mobile silent par daalo aur Focus tab me 25m block start karo. First target: "${pending.isNotEmpty ? pending.first['title'] : 'Diploma revision'}".'
          : 'Phone abhi safe zone me hai (${UsageBridge.formatMinutes(phoneMinutes)} / ${UsageBridge.formatMinutes(data.dailyPhoneLimitMinutes)}). Distraction rokne ke liye abhi 1 urgent task uthao aur 50m deep focus timer chalu karo.';
    }
    if (q.contains('rrb') || q.contains('exam') || q.contains('study')) {
      final totalPyq = data.rrbSubjects.fold<int>(0, (a, b) => a + (b['pyq'] as int));
      return 'Abhi tak total $totalPyq RRB PYQs log hue hain. Aaj subah 20 mixed MCQs solve karo aur wrong questions ka alag notebook maintain karo. Accuracy < 80% ho to pehle basics revise karo.';
    }
    if (q.contains('money') || q.contains('income') || q.contains('paise') || q.contains('kharcha')) {
      return 'Current balance: ₹$balance (Income ₹${data.totalIncome} − Expense ₹${data.totalExpense}). Savings goal ₹${data.monthlySavingsGoal} ke liye is hafte 3 local Jhansi businesses ya coaching centers se website/operator work ke liye seedha baat karo.';
    }
    if (q.contains('roast') || q.contains('lazy') || q.contains('mann nahi')) {
      return 'Score abhi ${data.scorePercent}% hai aur ${pending.length} tasks bache hain. Phone scrolling se na Diploma clear hoga na ₹4,000/month gap bharega. Chup-chaap Focus tab kholo aur 15 minute ka chhota sprint maro — bas shuru karo.';
    }
    final nextTask = urgent.isNotEmpty
        ? urgent.first['title']
        : (pending.isNotEmpty ? pending.first['title'] : 'Weekly review & rest');
    return 'Score: ${data.scorePercent}% | Streak: ${data.streakDays}d | Focus: ${UsageBridge.formatMinutes(data.focusedMinutesToday)}.\nAbhi sabse important move: "$nextTask".\n(Tip: Vault tab me Gemini API key paste karke live AI mode bhi ON kar sakte ho.)';
  }
}

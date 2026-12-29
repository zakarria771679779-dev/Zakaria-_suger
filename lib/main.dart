// ============================================================
// Sugar - Zakaria ALAzANi 776568642 - خدمة تطوير البرامج
// تطبيق لأصحاب السكر المجاني + مساحة إعلانات أدوية
// الإصدار 3.0
// ============================================================

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:fl_chart/fl_chart.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';

const String kAppName = 'Sugar - Zakaria ALAzANi';
const String kBrand = 'Zakaria ALAzANi 776568642';
const String kService = 'خدمة تطوير البرامج';
const String kCommunity = 'لخدمات أصحاب السكر المجاني';
const String kPhone = '776568642';
const String kWhatsApp = '967776568642';
const String kVerse = '﴿ وَإِذَا مَرِضْتُ فَهُوَ يَشْفِينِ ﴾';
const String kDefaultPin = '776568642';

const String kDefaultGroupMessage =
    '﴿ وَإِذَا مَرِضْتُ فَهُوَ يَشْفِينِ ﴾\n'
    'تذكير لأصحاب السكر: لا تنسَ قياس السكر وتناول دوائك.\n'
    '— Sugar | Zakaria ALAzANi 776568642';

const String kDefaultDua =
    'اللهم وفق Zakaria ALAzANi لكل خير وبارك في عمله';

// ============================================================
// النماذج
// ============================================================

class Reading {
  final String id;
  final int value;
  final DateTime time;
  final String? tag;
  final String? note;

  Reading({
    required this.id,
    required this.value,
    required this.time,
    this.tag,
    this.note,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'value': value,
        'time': time.toIso8601String(),
        'tag': tag,
        'note': note,
      };

  factory Reading.fromJson(Map<String, dynamic> j) => Reading(
        id: j['id'] as String,
        value: j['value'] as int,
        time: DateTime.parse(j['time'] as String),
        tag: j['tag'] as String?,
        note: j['note'] as String?,
      );
}

class Reminder {
  final String id;
  final String title;
  final int hour;
  final int minute;
  final bool enabled;
  final int notificationId;

  Reminder({
    required this.id,
    required this.title,
    required this.hour,
    required this.minute,
    required this.enabled,
    required this.notificationId,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'hour': hour,
        'minute': minute,
        'enabled': enabled,
        'notificationId': notificationId,
      };

  factory Reminder.fromJson(Map<String, dynamic> j) => Reminder(
        id: j['id'] as String,
        title: j['title'] as String,
        hour: j['hour'] as int,
        minute: j['minute'] as int,
        enabled: j['enabled'] as bool,
        notificationId: j['notificationId'] as int,
      );

  Reminder copyWith({bool? enabled}) => Reminder(
        id: id,
        title: title,
        hour: hour,
        minute: minute,
        enabled: enabled ?? this.enabled,
        notificationId: notificationId,
      );
}

class Broadcast {
  final String id;
  final String message;
  final int hour;
  final int minute;
  final bool enabled;
  final int notificationId;

  Broadcast({
    required this.id,
    required this.message,
    required this.hour,
    required this.minute,
    required this.enabled,
    required this.notificationId,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'message': message,
        'hour': hour,
        'minute': minute,
        'enabled': enabled,
        'notificationId': notificationId,
      };

  factory Broadcast.fromJson(Map<String, dynamic> j) => Broadcast(
        id: j['id'] as String,
        message: j['message'] as String,
        hour: j['hour'] as int,
        minute: j['minute'] as int,
        enabled: j['enabled'] as bool,
        notificationId: j['notificationId'] as int,
      );

  Broadcast copyWith({bool? enabled}) => Broadcast(
        id: id,
        message: message,
        hour: hour,
        minute: minute,
        enabled: enabled ?? this.enabled,
        notificationId: notificationId,
      );
}

class DhikrState {
  final String phrase;
  final int hour;
  final int minute;
  final bool enabled;
  final int count;
  final int notificationId;

  const DhikrState({
    required this.phrase,
    required this.hour,
    required this.minute,
    required this.enabled,
    required this.count,
    required this.notificationId,
  });

  static const List<String> presets = [
    'أستغفر الله العظيم',
    'اللهم صل وسلم على نبينا محمد',
    'لا إله إلا الله وحده لا شريك له',
    'سبحان الله وبحمده سبحان الله العظيم',
    'لا حول ولا قوة إلا بالله',
    'حسبي الله ونعم الوكيل',
  ];

  static const DhikrState defaultState = DhikrState(
    phrase: 'أستغفر الله العظيم',
    hour: 9,
    minute: 0,
    enabled: false,
    count: 0,
    notificationId: 91001,
  );

  Map<String, dynamic> toJson() => {
        'phrase': phrase,
        'hour': hour,
        'minute': minute,
        'enabled': enabled,
        'count': count,
        'notificationId': notificationId,
      };

  factory DhikrState.fromJson(Map<String, dynamic> j) {
    final p = (j['phrase'] as String?) ?? defaultState.phrase;
    return DhikrState(
      phrase: p.trim().isEmpty ? defaultState.phrase : p,
      hour: j['hour'] as int? ?? 9,
      minute: j['minute'] as int? ?? 0,
      enabled: j['enabled'] as bool? ?? false,
      count: j['count'] as int? ?? 0,
      notificationId: j['notificationId'] as int? ?? 91001,
    );
  }

  DhikrState copyWith({
    String? phrase,
    int? hour,
    int? minute,
    bool? enabled,
    int? count,
    int? notificationId,
  }) =>
      DhikrState(
        phrase: phrase ?? this.phrase,
        hour: hour ?? this.hour,
        minute: minute ?? this.minute,
        enabled: enabled ?? this.enabled,
        count: count ?? this.count,
        notificationId: notificationId ?? this.notificationId,
      );
}

class DuaEntry {
  final String id;
  final String text;
  final DateTime time;

  DuaEntry({required this.id, required this.text, required this.time});

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'time': time.toIso8601String(),
      };

  factory DuaEntry.fromJson(Map<String, dynamic> j) => DuaEntry(
        id: j['id'] as String,
        text: j['text'] as String,
        time: DateTime.parse(j['time'] as String),
      );
}

class AdItem {
  final String id;
  final String title;
  final String company;
  final String description;
  final String phone;
  final String whatsapp;
  final String link;
  final bool active;
  final bool remote;

  const AdItem({
    required this.id,
    required this.title,
    required this.company,
    required this.description,
    required this.phone,
    required this.whatsapp,
    required this.link,
    required this.active,
    this.remote = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'company': company,
        'description': description,
        'phone': phone,
        'whatsapp': whatsapp,
        'link': link,
        'active': active,
      };

  factory AdItem.fromJson(Map<String, dynamic> j, {bool remote = false}) {
    return AdItem(
      id: (j['id'] ?? DateTime.now().microsecondsSinceEpoch).toString(),
      title: (j['title'] ?? 'إعلان').toString(),
      company: (j['company'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      phone: (j['phone'] ?? '').toString(),
      whatsapp: (j['whatsapp'] ?? j['phone'] ?? '').toString(),
      link: (j['link'] ?? '').toString(),
      active: j['active'] is bool ? j['active'] as bool : true,
      remote: remote,
    );
  }
}

class Hospital {
  final String name;
  final String gov;
  final String area;
  final String? note;

  const Hospital({
    required this.name,
    required this.gov,
    required this.area,
    this.note,
  });
}

// ============================================================
// التخزين
// ============================================================

class Storage {
  static const _readingsKey = 'readings_v1';
  static const _remindersKey = 'reminders_v1';
  static const _broadcastsKey = 'broadcasts_v1';
  static const _dhikrKey = 'dhikr_v1';
  static const _duasKey = 'duas_v1';
  static const _localAdsKey = 'ads_local_v1';
  static const _remoteAdsKey = 'ads_remote_v1';
  static const _pinKey = 'admin_pin_v1';

  static Future<List<Reading>> loadReadings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_readingsKey);
    if (raw == null) return [];
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    return list.map(Reading.fromJson).toList()
      ..sort((a, b) => a.time.compareTo(b.time));
  }

  static Future<void> saveReadings(List<Reading> readings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _readingsKey,
      jsonEncode(readings.map((e) => e.toJson()).toList()),
    );
  }

  static Future<List<Reminder>> loadReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_remindersKey);
    if (raw == null) return [];
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    return list.map(Reminder.fromJson).toList();
  }

  static Future<void> saveReminders(List<Reminder> reminders) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _remindersKey,
      jsonEncode(reminders.map((e) => e.toJson()).toList()),
    );
  }

  static Future<List<Broadcast>> loadBroadcasts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_broadcastsKey);
    if (raw == null) return [];
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    return list.map(Broadcast.fromJson).toList();
  }

  static Future<void> saveBroadcasts(List<Broadcast> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _broadcastsKey,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  static Future<DhikrState> loadDhikr() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_dhikrKey);
    if (raw == null) return DhikrState.defaultState;
    try {
      return DhikrState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return DhikrState.defaultState;
    }
  }

  static Future<void> saveDhikr(DhikrState s) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dhikrKey, jsonEncode(s.toJson()));
  }

  static Future<List<DuaEntry>> loadDuas() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_duasKey);
    if (raw == null) return [];
    final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
    return list.map(DuaEntry.fromJson).toList()
      ..sort((a, b) => a.time.compareTo(b.time));
  }

  static Future<void> saveDuas(List<DuaEntry> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _duasKey,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  static Future<List<AdItem>> loadLocalAds() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_localAdsKey);
    if (raw == null) return [];
    try {
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      return list.map((e) => AdItem.fromJson(e)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveLocalAds(List<AdItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _localAdsKey,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  static Future<List<AdItem>> loadRemoteAdsCache() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_remoteAdsKey);
    if (raw == null) return [];
    try {
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      return list.map((e) => AdItem.fromJson(e, remote: true)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveRemoteAdsCache(List<AdItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _remoteAdsKey,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  static Future<String> loadAdminPin() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_pinKey) ?? kDefaultPin;
  }

  static Future<void> saveAdminPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pinKey, pin);
  }
}

// ============================================================
// الإعلانات (محلي + GitHub ads.json)
// ============================================================

class AdsRepo {
  static const String remoteUrl =
      'https://raw.githubusercontent.com/zakarria771679779-dev/Zakaria-_suger/main/ads.json';
  static const String editUrl =
      'https://github.com/zakarria771679779-dev/Zakaria-_suger/edit/main/ads.json';
  static const String newUrl =
      'https://github.com/zakarria771679779-dev/Zakaria-_suger/new/main?filename=ads.json';

  static Future<List<AdItem>> loadCached() async {
    final local = await Storage.loadLocalAds();
    final remote = await Storage.loadRemoteAdsCache();
    return [...remote, ...local].where((a) => a.active).toList();
  }

  static Future<List<AdItem>> fetchRemote() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final req = await client.getUrl(Uri.parse(remoteUrl));
      final res = await req.close().timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return [];
      final body = await res.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      List raw = [];
      if (decoded is List) {
        raw = decoded;
      } else if (decoded is Map && decoded['ads'] is List) {
        raw = decoded['ads'] as List;
      }
      final items = raw
          .whereType<Map>()
          .map((m) => AdItem.fromJson(Map<String, dynamic>.from(m), remote: true))
          .toList();
      await Storage.saveRemoteAdsCache(items);
      return items.where((a) => a.active).toList();
    } catch (_) {
      return [];
    } finally {
      client.close(force: true);
    }
  }

  static Future<List<AdItem>> refreshAndLoad() async {
    await fetchRemote();
    return loadCached();
  }
}

// ============================================================
// الإشعارات
// ============================================================

class Notif {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    if (_ready) return;

    tzdata.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Asia/Aden'));
    } catch (_) {}

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();

    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );

    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      try {
        await androidImpl.requestNotificationsPermission();
      } catch (_) {}
      try {
        await androidImpl.requestExactAlarmsPermission();
      } catch (_) {}
    }

    _ready = true;
  }

  static Future<void> scheduleDaily({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
    String channelId = 'meds_channel',
    String channelName = 'تذكيرات الأدوية',
  }) async {
    await init();

    final now = tz.TZDateTime.now(tz.local);
    var when =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (when.isBefore(now)) when = when.add(const Duration(days: 1));

    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelName,
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        category: AndroidNotificationCategory.alarm,
      ),
      iOS: const DarwinNotificationDetails(
        sound: 'default',
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        when,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (_) {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        when,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }
  }

  static Future<void> cancel(int id) async {
    await _plugin.cancel(id);
  }

  static Future<void> showNow({
    required int id,
    required String title,
    required String body,
    String channelId = 'meds_channel',
    String channelName = 'تذكيرات الأدوية',
  }) async {
    await init();
    await _plugin.show(
      id,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: channelName,
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
        ),
        iOS: const DarwinNotificationDetails(
          sound: 'default',
          presentAlert: true,
          presentSound: true,
        ),
      ),
    );
  }

  static Future<void> testNow() async {
    await showNow(
      id: 9999,
      title: 'تجربة تنبيه',
      body: 'التنبيهات تعمل بنجاح ✅',
    );
  }
}

// ============================================================
// أدوات مساعدة
// ============================================================

Color readingColor(int v) {
  if (v < 70) return Colors.blue;
  if (v > 180) return Colors.red;
  if (v > 140) return Colors.orange;
  return Colors.teal;
}

String readingStatus(int v) {
  if (v < 70) return 'منخفض — قد تحتاج إلى متابعة';
  if (v > 250) return 'مرتفع جدًا — راجع الطبيب فورًا';
  if (v > 180) return 'مرتفع — راجع طبيبك';
  if (v > 140) return 'أعلى بقليل من المعتاد';
  return 'داخل النطاق المعتاد';
}

String fmtDate(DateTime d) {
  final y = d.year.toString();
  final m = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  final h = d.hour.toString().padLeft(2, '0');
  final mn = d.minute.toString().padLeft(2, '0');
  return '$y/$m/$day  $h:$mn';
}

String fmtTime(int h, int m) =>
    '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';

String cleanDigits(String s) => s.replaceAll(RegExp(r'[^0-9]'), '');

String waDigits(String raw) {
  var d = cleanDigits(raw);
  if (d.isEmpty) return '';
  if (d.startsWith('00')) d = d.substring(2);
  if (d.startsWith('0')) return '967${d.substring(1)}';
  if (d.startsWith('967')) return d;
  if (d.length == 9 && d.startsWith('7')) return '967$d';
  return d;
}

Future<void> openWhatsApp(BuildContext context, String text) async {
  final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}');
  try {
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (ok) return;
  } catch (_) {}
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم نسخ الرسالة — الصقها في واتساب أو أي تطبيق'),
        backgroundColor: Colors.teal,
      ),
    );
  }
}

Future<void> openWhatsAppNumber(
  BuildContext context,
  String rawNumber,
  String text,
) async {
  final n = waDigits(rawNumber);
  final url = n.isEmpty
      ? 'https://wa.me/?text=${Uri.encodeComponent(text)}'
      : 'https://wa.me/$n?text=${Uri.encodeComponent(text)}';
  try {
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (ok) return;
  } catch (_) {}
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم نسخ الرسالة — الصقها في واتساب'),
        backgroundColor: Colors.teal,
      ),
    );
  }
}

Future<void> openDial(BuildContext context, String rawNumber) async {
  final d = cleanDigits(rawNumber);
  if (d.isEmpty) return;
  try {
    await launchUrl(Uri.parse('tel:$d'), mode: LaunchMode.externalApplication);
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: d));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تم نسخ الرقم: $d')),
      );
    }
  }
}

Future<void> openExternalLink(BuildContext context, String url) async {
  final u = url.trim();
  if (u.isEmpty) return;
  final fixed = u.startsWith('http') ? u : 'https://$u';
  try {
    await launchUrl(Uri.parse(fixed), mode: LaunchMode.externalApplication);
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح الرابط')),
      );
    }
  }
}

pw.Widget _pdfCell(String text, pw.Font font) => pw.Padding(
      padding: const pw.EdgeInsets.all(5),
      child: pw.Text(
        text,
        style: pw.TextStyle(font: font, fontSize: 11),
      ),
    );

// ============================================================
// نقطة الدخول
// ============================================================

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Notif.init();
  runApp(const ZakariaApp());
}

class ZakariaApp extends StatelessWidget {
  const ZakariaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: kAppName,
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00796B),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        fontFamily: 'Amiri',
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.teal.shade50,
          foregroundColor: Colors.teal.shade900,
          centerTitle: true,
        ),
      ),
      home: const Home(),
    );
  }
}

// ============================================================
// الشعار
// ============================================================

class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({super.key, this.size = 110});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFF004D40), Color(0xFF00897B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: const Color(0xFFD4AF37), width: 3),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.15),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/images/logo.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _fallback(size),
        ),
      ),
    );
  }

  Widget _fallback(double size) {
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Padding(
          padding: EdgeInsets.all(size * 0.1),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.water_drop, color: Colors.white, size: size * 0.2),
              Text(
                'SUGAR',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: size * 0.15,
                ),
              ),
              Text(
                'وَإِذَا مَرِضْتُ',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: size * 0.095,
                ),
              ),
              Text(
                'فَهُوَ يَشْفِينِ',
                style: TextStyle(
                  fontFamily: 'Amiri',
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: size * 0.095,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// الرئيسية + التنقل
// ============================================================

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      const DashboardScreen(),
      const ReadingsScreen(),
      const ChartScreen(),
      const RemindersScreen(),
      const MoreScreen(),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: screens[_index],
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'الرئيسية',
            ),
            NavigationDestination(
              icon: Icon(Icons.list_alt_outlined),
              selectedIcon: Icon(Icons.list_alt),
              label: 'السجل',
            ),
            NavigationDestination(
              icon: Icon(Icons.show_chart),
              label: 'الرسم',
            ),
            NavigationDestination(
              icon: Icon(Icons.alarm_outlined),
              selectedIcon: Icon(Icons.alarm),
              label: 'التذكير',
            ),
            NavigationDestination(
              icon: Icon(Icons.apps),
              label: 'المزيد',
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// لوحة الرئيسية + الإعلانات
// ============================================================

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<Reading> readings = [];
  List<AdItem> ads = [];
  DhikrState dhikr = DhikrState.defaultState;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await Storage.loadReadings();
    final d = await Storage.loadDhikr();
    final a = await AdsRepo.loadCached();
    if (!mounted) return;
    setState(() {
      readings = r;
      dhikr = d;
      ads = a;
    });
    _refreshRemoteAds();
  }

  Future<void> _refreshRemoteAds() async {
    final remote = await AdsRepo.fetchRemote();
    if (!mounted) return;
    if (remote.isNotEmpty) {
      final local = await Storage.loadLocalAds();
      if (!mounted) return;
      setState(() {
        ads = [...remote, ...local].where((e) => e.active).toList();
      });
    }
  }

  int? _avg() {
    if (readings.isEmpty) return null;
    final sum = readings.fold<int>(0, (s, r) => s + r.value);
    return (sum / readings.length).round();
  }

  int _countInRange() =>
      readings.where((r) => r.value >= 70 && r.value <= 140).length;
  int _countHigh() => readings.where((r) => r.value > 140).length;
  int _countLow() => readings.where((r) => r.value < 70).length;

  Future<void> _incrementDhikr() async {
    final s = dhikr.copyWith(count: dhikr.count + 1);
    await Storage.saveDhikr(s);
    if (mounted) setState(() => dhikr = s);
  }

  Future<void> _openDhikr() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DhikrScreen()),
    );
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final latest = readings.isNotEmpty ? readings.last : null;
    final avg = _avg();

    return Scaffold(
      appBar: AppBar(title: const Text(kAppName)),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            // الهوية
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const AppLogo(size: 112),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: const [
                          Text(
                            'SUGAR',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF004D40),
                              letterSpacing: 1.5,
                            ),
                          ),
                          Text(
                            kBrand,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.teal,
                            ),
                          ),
                          Text(
                            kService,
                            style: TextStyle(fontSize: 12, color: Colors.teal),
                          ),
                          Text(
                            kCommunity,
                            style: TextStyle(fontSize: 12, color: Colors.teal),
                          ),
                          SizedBox(height: 6),
                          Text(
                            kVerse,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: 'Amiri',
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF00796B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // الإعلانات أول ما يفتح التطبيق
            if (ads.isNotEmpty)
              _AdsCarousel(ads: ads)
            else
              Card(
                color: Colors.amber.shade50,
                child: ListTile(
                  leading: const Icon(Icons.campaign, color: Colors.orange),
                  title: const Text(
                    'مساحة إعلانية متاحة لشركات الأدوية',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text(
                    'لإضافة إعلان دواء مناسب لمرضى السكر يظهر فورًا في التطبيق تواصل مع المطور: $kBrand',
                  ),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => openWhatsAppNumber(
                    context,
                    kPhone,
                    'أرغب في حجز مساحة إعلانية داخل تطبيق Sugar لأصحاب السكر',
                  ),
                ),
              ),
            const SizedBox(height: 10),

            // تحذير طبي
            Card(
              color: Colors.red.shade50,
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: Colors.red),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'هذا التطبيق للتوعية وتسجيل القراءات والتنبيه فقط، ولا يقيس السكر ولا يغني عن الطبيب.',
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // ذكر اليوم
            Card(
              color: Colors.teal.shade50,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.auto_awesome, color: Colors.teal),
                        const SizedBox(width: 8),
                        const Text(
                          'ذكر اليوم',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: 'إعداد الذكر',
                          icon: const Icon(Icons.settings, color: Colors.teal),
                          onPressed: _openDhikr,
                        ),
                      ],
                    ),
                    Text(
                      dhikr.phrase,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF004D40),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        FilledButton.icon(
                          onPressed: _incrementDhikr,
                          icon: const Icon(Icons.add),
                          label: const Text('اذكر الله (+1)'),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.teal,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'العدد: ${dhikr.count}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: 'إرسال الذكر لمجموعة',
                          icon: const Icon(Icons.share, color: Colors.teal),
                          onPressed: () => openWhatsApp(
                            context,
                            '${dhikr.phrase}\n— Sugar | $kBrand',
                          ),
                        ),
                      ],
                    ),
                    if (dhikr.enabled)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'تذكير يومي الساعة ${fmtTime(dhikr.hour, dhikr.minute)}',
                          style: const TextStyle(fontSize: 12, color: Colors.teal),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            // آخر قراءة
            if (latest != null)
              Card(
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'آخر قراءة',
                        style: TextStyle(fontSize: 13, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${latest.value}',
                            style: TextStyle(
                              fontSize: 54,
                              fontWeight: FontWeight.bold,
                              color: readingColor(latest.value),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: Text(
                              'mg/dL',
                              style: TextStyle(fontSize: 16),
                            ),
                          ),
                        ],
                      ),
                      if (latest.tag != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Chip(
                            label: Text(latest.tag!),
                            backgroundColor: Colors.teal.shade50,
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        fmtDate(latest.time),
                        style: const TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        readingStatus(latest.value),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.water_drop_outlined,
                        size: 60,
                        color: Colors.teal,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'لا توجد قراءات بعد',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'اذهب إلى تبويب «السجل» ثم اضغط زر + لإضافة أول قراءة',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),

            // الإحصائيات
            if (readings.isNotEmpty) ...[
              const Text(
                'إحصائياتك',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'المتوسط',
                      value: '${avg ?? 0}',
                      color: Colors.teal,
                      icon: Icons.trending_flat,
                    ),
                  ),
                  Expanded(
                    child: _StatCard(
                      label: 'داخل النطاق',
                      value: '${_countInRange()}',
                      color: Colors.green,
                      icon: Icons.check_circle_outline,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'مرتفعة',
                      value: '${_countHigh()}',
                      color: Colors.red,
                      icon: Icons.arrow_upward,
                    ),
                  ),
                  Expanded(
                    child: _StatCard(
                      label: 'منخفضة',
                      value: '${_countLow()}',
                      color: Colors.blue,
                      icon: Icons.arrow_downward,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),

            // معلومة سريعة
            Card(
              color: Colors.teal.shade50,
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.lightbulb_outline, color: Colors.teal),
                        SizedBox(width: 8),
                        Text(
                          'معلومة سريعة',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    SizedBox(height: 6),
                    Text(
                      '• صائم: 70–100 mg/dL عادةً\n'
                      '• بعد الأكل: حتى 140 mg/dL غالبًا مقبول\n'
                      '• أقل من 70: انخفاض يستدعي متابعة\n'
                      '• أكثر من 180: مرتفع',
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

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdsCarousel extends StatelessWidget {
  final List<AdItem> ads;
  const _AdsCarousel({required this.ads});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.campaign, color: Colors.orange),
            const SizedBox(width: 6),
            const Text(
              'إعلانات وعروض طبية',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const Spacer(),
            TextButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AdsScreen()),
                );
              },
              child: const Text('كل الإعلانات'),
            ),
          ],
        ),
        SizedBox(
          height: 196,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: ads.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) => _AdCard(ad: ads[i], compact: true),
          ),
        ),
      ],
    );
  }
}

class _AdCard extends StatelessWidget {
  final AdItem ad;
  final bool compact;
  const _AdCard({required this.ad, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  ad.remote ? 'إعلان مدفوع' : 'إعلان',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.orange.shade900,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              if (ad.company.isNotEmpty)
                Expanded(
                  child: Text(
                    ad.company,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            ad.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          if (ad.description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Expanded(
              child: Text(
                ad.description,
                maxLines: compact ? 2 : 4,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Colors.black87),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Row(
            children: [
              if (ad.whatsapp.isNotEmpty)
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => openWhatsAppNumber(
                      context,
                      ad.whatsapp,
                      'استفسار عن إعلان: ${ad.title}\n${ad.description}',
                    ),
                    icon: const Icon(Icons.chat, size: 16),
                    label: const Text('واتساب'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.green.shade700,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              if (ad.phone.isNotEmpty) ...[
                const SizedBox(width: 6),
                IconButton(
                  tooltip: 'اتصال',
                  icon: const Icon(Icons.call, color: Colors.teal),
                  onPressed: () => openDial(context, ad.phone),
                ),
              ],
              if (ad.link.isNotEmpty)
                IconButton(
                  tooltip: 'تفاصيل',
                  icon: const Icon(Icons.open_in_new, color: Colors.teal),
                  onPressed: () => openExternalLink(context, ad.link),
                ),
            ],
          ),
        ],
      ),
    );

    if (compact) {
      return SizedBox(
        width: 290,
        child: Card(
          elevation: 2,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                colors: [Colors.amber.shade50, Colors.teal.shade50],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
            ),
            child: content,
          ),
        ),
      );
    }

    return Card(
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            colors: [Colors.amber.shade50, Colors.teal.shade50],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
        ),
        child: content,
      ),
    );
  }
}

// ============================================================
// سجل القراءات
// ============================================================

class ReadingsScreen extends StatefulWidget {
  const ReadingsScreen({super.key});

  @override
  State<ReadingsScreen> createState() => _ReadingsScreenState();
}

class _ReadingsScreenState extends State<ReadingsScreen> {
  List<Reading> readings = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await Storage.loadReadings();
    if (!mounted) return;
    setState(() => readings = r);
  }

  Future<void> _add() async {
    final valueCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    String? tag;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('إضافة قراءة'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: valueCtrl,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'القراءة mg/dL',
                    hintText: 'مثال: 110',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: ['صائم', 'قبل الأكل', 'بعد الأكل', 'عشوائي']
                      .map(
                        (t) => ChoiceChip(
                          label: Text(t),
                          selected: tag == t,
                          onSelected: (_) => setDialogState(() => tag = t),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'ملاحظة (اختياري)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );

    if (ok != true) return;

    final value = int.tryParse(valueCtrl.text.trim());
    if (value == null || value < 20 || value > 600) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('أدخل قراءة بين 20 و600 mg/dL')),
        );
      }
      return;
    }

    final r = Reading(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      value: value,
      time: DateTime.now(),
      tag: tag,
      note: noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim(),
    );
    final updated = [...readings, r];
    await Storage.saveReadings(updated);
    if (!mounted) return;
    setState(() => readings = updated);
  }

  Future<void> _delete(Reading r) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف القراءة؟'),
        content: const Text('لا يمكن التراجع عن الحذف'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    final updated = readings.where((e) => e.id != r.id).toList();
    await Storage.saveReadings(updated);
    if (!mounted) return;
    setState(() => readings = updated);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سجل القراءات')),
      body: readings.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.list_alt, size: 60, color: Colors.grey),
                    SizedBox(height: 12),
                    Text(
                      'لا توجد قراءات',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'اضغط زر + لإضافة قراءة من جهازك',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: readings.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final r = readings[readings.length - 1 - i];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: readingColor(r.value),
                    child: Text(
                      '${r.value}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    '${r.value} mg/dL${r.tag != null ? ' · ${r.tag}' : ''}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    fmtDate(r.time) + (r.note != null ? '\n${r.note}' : ''),
                  ),
                  isThreeLine: r.note != null,
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => _delete(r),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: const Text('إضافة'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
    );
  }
}

// ============================================================
// الرسم البياني
// ============================================================

class ChartScreen extends StatefulWidget {
  const ChartScreen({super.key});

  @override
  State<ChartScreen> createState() => _ChartScreenState();
}

class _ChartScreenState extends State<ChartScreen> {
  List<Reading> readings = [];
  String _range = '7';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await Storage.loadReadings();
    if (!mounted) return;
    setState(() => readings = r);
  }

  List<Reading> get _filtered {
    if (_range == 'all') return readings;
    final days = int.parse(_range);
    final cutoff = DateTime.now().subtract(Duration(days: days));
    return readings.where((r) => r.time.isAfter(cutoff)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final data = _filtered;

    return Scaffold(
      appBar: AppBar(title: const Text('الرسم البياني')),
      body: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: '7', label: Text('7 أيام')),
                ButtonSegment(value: '30', label: Text('30 يوم')),
                ButtonSegment(value: 'all', label: Text('الكل')),
              ],
              selected: {_range},
              onSelectionChanged: (s) => setState(() => _range = s.first),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: data.isEmpty
                  ? const Center(
                      child: Text(
                        'لا توجد قراءات ضمن هذه الفترة',
                        style: TextStyle(color: Colors.grey),
                      ),
                    )
                  : LineChart(
                      LineChartData(
                        minY: 40,
                        maxY: 300,
                        gridData: const FlGridData(
                          show: true,
                          drawVerticalLine: false,
                        ),
                        borderData: FlBorderData(
                          show: true,
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        titlesData: const FlTitlesData(
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 40,
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          topTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                        ),
                        extraLinesData: ExtraLinesData(
                          horizontalLines: [
                            HorizontalLine(
                              y: 70,
                              color: Colors.blue,
                              strokeWidth: 1.5,
                              dashArray: [5, 4],
                            ),
                            HorizontalLine(
                              y: 140,
                              color: Colors.orange,
                              strokeWidth: 1.5,
                              dashArray: [5, 4],
                            ),
                            HorizontalLine(
                              y: 180,
                              color: Colors.red,
                              strokeWidth: 1.5,
                              dashArray: [5, 4],
                            ),
                          ],
                        ),
                        lineBarsData: [
                          LineChartBarData(
                            spots: List.generate(
                              data.length,
                              (i) => FlSpot(
                                i.toDouble(),
                                data[i].value.toDouble(),
                              ),
                            ),
                            isCurved: false,
                            dotData: FlDotData(
                              show: true,
                              getDotPainter: (spot, percent, bar, index) =>
                                  FlDotCirclePainter(
                                radius: 5,
                                color: readingColor(spot.y.round()),
                                strokeWidth: 0,
                              ),
                            ),
                            color: Colors.teal,
                            barWidth: 3,
                            belowBarData: BarAreaData(
                              show: true,
                              color: Colors.teal.withOpacity(0.12),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 8),
            const Text(
              'الخطوط: 🔵 70  |  🟠 140  |  🔴 180 mg/dL',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// التذكيرات
// ============================================================

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  List<Reminder> reminders = [];
  DhikrState dhikr = DhikrState.defaultState;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await Storage.loadReminders();
    final d = await Storage.loadDhikr();
    if (!mounted) return;
    setState(() {
      reminders = r;
      dhikr = d;
    });
  }

  Future<void> _openDhikr() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DhikrScreen()),
    );
    _load();
  }

  Future<void> _add() async {
    final titleCtrl = TextEditingController();
    TimeOfDay time = const TimeOfDay(hour: 8, minute: 0);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('إضافة تذكير دواء'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'اسم الدواء',
                  hintText: 'مثال: ميتفورمين',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('الوقت', style: TextStyle(fontSize: 15)),
                  TextButton.icon(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: ctx,
                        initialTime: time,
                      );
                      if (picked != null) {
                        setDialogState(() => time = picked);
                      }
                    },
                    icon: const Icon(Icons.access_time),
                    label: Text(
                      fmtTime(time.hour, time.minute),
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );

    if (ok != true || titleCtrl.text.trim().isEmpty) return;

    final ts = DateTime.now().microsecondsSinceEpoch;
    final notifId = 1000 + (ts % 100000);
    final r = Reminder(
      id: ts.toString(),
      title: titleCtrl.text.trim(),
      hour: time.hour,
      minute: time.minute,
      enabled: true,
      notificationId: notifId,
    );

    await Notif.scheduleDaily(
      id: notifId,
      hour: r.hour,
      minute: r.minute,
      title: '💊 موعد دواء: ${r.title}',
      body: 'حان وقت تناول ${r.title}',
    );

    final updated = [...reminders, r];
    await Storage.saveReminders(updated);
    if (!mounted) return;
    setState(() => reminders = updated);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تم حفظ التذكير — سينبهك يوميًا الساعة ${fmtTime(r.hour, r.minute)}',
        ),
        backgroundColor: Colors.teal,
      ),
    );
  }

  Future<void> _toggle(Reminder r) async {
    final nowEnabled = !r.enabled;
    final updated = reminders
        .map((e) => e.id == r.id ? e.copyWith(enabled: nowEnabled) : e)
        .toList();
    await Storage.saveReminders(updated);

    if (nowEnabled) {
      await Notif.scheduleDaily(
        id: r.notificationId,
        hour: r.hour,
        minute: r.minute,
        title: '💊 موعد دواء: ${r.title}',
        body: 'حان وقت تناول ${r.title}',
      );
    } else {
      await Notif.cancel(r.notificationId);
    }
    if (!mounted) return;
    setState(() => reminders = updated);
  }

  Future<void> _delete(Reminder r) async {
    await Notif.cancel(r.notificationId);
    final updated = reminders.where((e) => e.id != r.id).toList();
    await Storage.saveReminders(updated);
    if (!mounted) return;
    setState(() => reminders = updated);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('التذكيرات'),
        actions: [
          IconButton(
            tooltip: 'اختبار التنبيه',
            icon: const Icon(Icons.notifications_active),
            onPressed: () async {
              await Notif.testNow();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('إن ظهر إشعار الآن فالتنبيهات تعمل ✅'),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            color: Colors.teal.shade50,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome, color: Colors.teal),
                      const SizedBox(width: 8),
                      const Text(
                        'تذكير بالذكر',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: _openDhikr,
                        child: const Text('تعديل'),
                      ),
                    ],
                  ),
                  Text(
                    dhikr.phrase,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF004D40),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    dhikr.enabled
                        ? 'مفعّل يوميًا الساعة ${fmtTime(dhikr.hour, dhikr.minute)}'
                        : 'التذكير بالذكر متوقف حاليًا',
                    style: const TextStyle(fontSize: 13, color: Colors.teal),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text(
                'تذكيرات الأدوية',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const Spacer(),
              Text(
                '${reminders.length}',
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (reminders.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(Icons.alarm, size: 50, color: Colors.grey),
                    SizedBox(height: 8),
                    Text(
                      'لا توجد تذكيرات أدوية',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'اضغط زر + لإضافة دواء وموعده',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            )
          else
            ...reminders.map(
              (r) => Card(
                child: ListTile(
                  leading: Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: r.enabled
                          ? Colors.teal.shade50
                          : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          fmtTime(r.hour, r.minute),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: r.enabled ? Colors.teal : Colors.grey,
                          ),
                        ),
                        Icon(
                          r.enabled ? Icons.alarm_on : Icons.alarm_off,
                          size: 18,
                          color: r.enabled ? Colors.teal : Colors.grey,
                        ),
                      ],
                    ),
                  ),
                  title: Text(
                    r.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    r.enabled ? 'مفعّل — ينبهك يوميًا' : 'متوقف',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Switch(
                        value: r.enabled,
                        onChanged: (_) => _toggle(r),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                        onPressed: () => _delete(r),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add_alarm),
        label: const Text('تذكير جديد'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
    );
  }
}

// ============================================================
// شاشة الذكر
// ============================================================

class DhikrScreen extends StatefulWidget {
  const DhikrScreen({super.key});

  @override
  State<DhikrScreen> createState() => _DhikrScreenState();
}

class _DhikrScreenState extends State<DhikrScreen> {
  DhikrState _state = DhikrState.defaultState;
  final TextEditingController _phraseCtrl = TextEditingController();
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 0);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await Storage.loadDhikr();
    if (!mounted) return;
    setState(() {
      _state = s;
      _phraseCtrl.text = s.phrase;
      _time = TimeOfDay(hour: s.hour, minute: s.minute);
    });
  }

  Future<void> _increment() async {
    final s = _state.copyWith(count: _state.count + 1);
    await Storage.saveDhikr(s);
    if (!mounted) return;
    setState(() => _state = s);
  }

  Future<void> _reset() async {
    final s = _state.copyWith(count: 0);
    await Storage.saveDhikr(s);
    if (!mounted) return;
    setState(() => _state = s);
  }

  Future<void> _save({bool? enabledOverride}) async {
    final phrase = _phraseCtrl.text.trim().isEmpty
        ? DhikrState.defaultState.phrase
        : _phraseCtrl.text.trim();
    final enabled = enabledOverride ?? _state.enabled;
    final s = DhikrState(
      phrase: phrase,
      hour: _time.hour,
      minute: _time.minute,
      enabled: enabled,
      count: _state.count,
      notificationId: _state.notificationId,
    );
    await Storage.saveDhikr(s);
    if (enabled) {
      await Notif.scheduleDaily(
        id: s.notificationId,
        hour: s.hour,
        minute: s.minute,
        title: 'ذكر اليوم',
        body: s.phrase,
        channelId: 'dhikr_channel',
        channelName: 'تذكير بالأذكار',
      );
    } else {
      await Notif.cancel(s.notificationId);
    }
    if (!mounted) return;
    setState(() => _state = s);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          enabled
              ? 'تم الحفظ — سينبهك يوميًا الساعة ${fmtTime(s.hour, s.minute)}'
              : 'تم الحفظ — التذكير متوقف',
        ),
        backgroundColor: Colors.teal,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تذكير بالأذكار')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            color: Colors.teal.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text(
                    'عدد الأذكار المسجلة',
                    style: TextStyle(color: Colors.teal),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${_state.count}',
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF004D40),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: _increment,
                        icon: const Icon(Icons.add),
                        label: const Text('سبّح / استغفر (+1)'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.teal,
                        ),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: _reset,
                        icon: const Icon(Icons.refresh),
                        label: const Text('تصفير'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'اختر الذكر الذي تريده',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: DhikrState.presets
                        .map(
                          (p) => ChoiceChip(
                            label: Text(p),
                            selected: _phraseCtrl.text.trim() == p,
                            onSelected: (_) {
                              setState(() {
                                _phraseCtrl.text = p;
                              });
                            },
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _phraseCtrl,
                    decoration: const InputDecoration(
                      labelText: 'أو اكتب ذكرًا خاصًا',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('وقت التذكير اليومي'),
                      TextButton.icon(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: _time,
                          );
                          if (picked != null) {
                            setState(() => _time = picked);
                          }
                        },
                        icon: const Icon(Icons.access_time),
                        label: Text(fmtTime(_time.hour, _time.minute)),
                      ),
                    ],
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('تشغيل التذكير اليومي بالذكر'),
                    value: _state.enabled,
                    onChanged: (v) => _save(enabledOverride: v),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _save(),
                          icon: const Icon(Icons.save),
                          label: const Text('حفظ'),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.teal,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            await Notif.showNow(
                              id: 91002,
                              title: 'ذكر اليوم',
                              body: _phraseCtrl.text.trim().isEmpty
                                  ? DhikrState.defaultState.phrase
                                  : _phraseCtrl.text.trim(),
                              channelId: 'dhikr_channel',
                              channelName: 'تذكير بالأذكار',
                            );
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('تم إرسال تنبيه تجريبي ✅'),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.notifications_active),
                          label: const Text('اختبار'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// الإشعارات الجماعية
// ============================================================

class BroadcastsScreen extends StatefulWidget {
  const BroadcastsScreen({super.key});

  @override
  State<BroadcastsScreen> createState() => _BroadcastsScreenState();
}

class _BroadcastsScreenState extends State<BroadcastsScreen> {
  List<Broadcast> items = [];
  final TextEditingController _msgCtrl =
      TextEditingController(text: kDefaultGroupMessage);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await Storage.loadBroadcasts();
    if (!mounted) return;
    setState(() => items = list);
  }

  Future<void> _schedule() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب الرسالة أولًا')),
      );
      return;
    }

    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 10, minute: 0),
    );
    if (picked == null) return;

    final ts = DateTime.now().microsecondsSinceEpoch;
    final notifId = 200000 + (ts % 100000);
    final b = Broadcast(
      id: ts.toString(),
      message: text,
      hour: picked.hour,
      minute: picked.minute,
      enabled: true,
      notificationId: notifId,
    );

    final updated = [...items, b];
    await Storage.saveBroadcasts(updated);
    await Notif.scheduleDaily(
      id: notifId,
      hour: b.hour,
      minute: b.minute,
      title: 'رسالة جماعية لأصحاب السكر',
      body: b.message,
      channelId: 'broadcast_channel',
      channelName: 'إشعارات جماعية',
    );

    if (!mounted) return;
    setState(() => items = updated);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'تمت جدولة الرسالة يوميًا الساعة ${fmtTime(b.hour, b.minute)}',
        ),
        backgroundColor: Colors.teal,
      ),
    );
  }

  Future<void> _toggle(Broadcast b) async {
    final nowEnabled = !b.enabled;
    final updated = items
        .map((e) => e.id == b.id ? e.copyWith(enabled: nowEnabled) : e)
        .toList();
    await Storage.saveBroadcasts(updated);
    if (nowEnabled) {
      await Notif.scheduleDaily(
        id: b.notificationId,
        hour: b.hour,
        minute: b.minute,
        title: 'رسالة جماعية لأصحاب السكر',
        body: b.message,
        channelId: 'broadcast_channel',
        channelName: 'إشعارات جماعية',
      );
    } else {
      await Notif.cancel(b.notificationId);
    }
    if (!mounted) return;
    setState(() => items = updated);
  }

  Future<void> _delete(Broadcast b) async {
    await Notif.cancel(b.notificationId);
    final updated = items.where((e) => e.id != b.id).toList();
    await Storage.saveBroadcasts(updated);
    if (!mounted) return;
    setState(() => items = updated);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإشعارات الجماعية')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'رسالة جماعية لأصحاب السكر',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _msgCtrl,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: 'اكتب رسالتك هنا...',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () =>
                              openWhatsApp(context, _msgCtrl.text.trim()),
                          icon: const Icon(Icons.send),
                          label: const Text('إرسال واتساب الآن'),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.green.shade700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _schedule,
                          icon: const Icon(Icons.alarm_add),
                          label: const Text('جدولة يومية'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: _msgCtrl.text.trim()),
                        );
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('تم نسخ الرسالة')),
                          );
                        }
                      },
                      icon: const Icon(Icons.copy, size: 18),
                      label: const Text('نسخ النص'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'الرسائل المجدولة يوميًا',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 6),
          if (items.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'لا توجد رسائل مجدولة بعد.\nاكتب رسالة واضغط «جدولة يومية».',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
          else
            ...items.map(
              (b) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: b.enabled
                                  ? Colors.teal.shade50
                                  : Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              fmtTime(b.hour, b.minute),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: b.enabled ? Colors.teal : Colors.grey,
                              ),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            tooltip: 'إرسال الآن',
                            icon: const Icon(
                              Icons.send,
                              color: Colors.green,
                            ),
                            onPressed: () => openWhatsApp(context, b.message),
                          ),
                          Switch(
                            value: b.enabled,
                            onChanged: (_) => _toggle(b),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                            onPressed: () => _delete(b),
                          ),
                        ],
                      ),
                      Text(
                        b.message,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================
// سجل دعواتكم
// ============================================================

class DuaScreen extends StatefulWidget {
  const DuaScreen({super.key});

  @override
  State<DuaScreen> createState() => _DuaScreenState();
}

class _DuaScreenState extends State<DuaScreen> {
  List<DuaEntry> entries = [];
  final TextEditingController _ctrl = TextEditingController(text: kDefaultDua);

  static const List<String> presets = [
    'اللهم وفق Zakaria ALAzANi لكل خير',
    'جزاك الله خيرًا يا زكريا',
    'اللهم اجعل عمله في ميزان حسناتك',
    'اللهم اشفِ مرضى المسلمين',
    'وفقك الله وسدد خطاك',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await Storage.loadDuas();
    if (!mounted) return;
    setState(() => entries = list);
  }

  Future<void> _add() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب الدعوة أولًا')),
      );
      return;
    }
    final e = DuaEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      text: text,
      time: DateTime.now(),
    );
    final updated = [...entries, e];
    await Storage.saveDuas(updated);
    if (!mounted) return;
    setState(() {
      entries = updated;
      _ctrl.text = kDefaultDua;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('جزاك الله خيرًا — تم تسجيل دعوتك 💚'),
        backgroundColor: Colors.teal,
      ),
    );
  }

  Future<void> _delete(DuaEntry e) async {
    final updated = entries.where((x) => x.id != e.id).toList();
    await Storage.saveDuas(updated);
    if (!mounted) return;
    setState(() => entries = updated);
  }

  @override
  Widget build(BuildContext context) {
    final reversed = entries.reversed.toList();
    return Scaffold(
      appBar: AppBar(title: const Text('سجل دعواتكم لي بالتوفيق')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            color: Colors.teal.shade50,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: const [
                  AppLogo(size: 86),
                  SizedBox(height: 8),
                  Text(
                    'تطبيق Sugar مجاني لخدمة مرضى السكر.\nتطوير: Zakaria ALAzANi 776568642 — خدمة تطوير البرامج.\nأسألك دعوة صادقة بالتوفيق 💚',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    kVerse,
                    style: TextStyle(
                      fontFamily: 'Amiri',
                      fontSize: 16,
                      color: Color(0xFF00796B),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'عدد الدعوات المسجلة: ${entries.length}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.teal),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'اكتب دعوتك',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: presets
                        .map(
                          (p) => ChoiceChip(
                            label: Text(p),
                            selected: _ctrl.text.trim() == p,
                            onSelected: (_) {
                              setState(() => _ctrl.text = p);
                            },
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _ctrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'نص الدعوة',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _add,
                          icon: const Icon(Icons.favorite),
                          label: const Text('سجّل الدعوة'),
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.teal,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              openWhatsApp(context, _ctrl.text.trim()),
                          icon: const Icon(Icons.send),
                          label: const Text('إرسال واتساب'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'الدعوات المسجلة',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 6),
          if (reversed.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Text(
                  'لا توجد دعوات مسجلة بعد — كن أول من يدعو 💚',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            )
          else
            ...reversed.map(
              (e) => Card(
                child: ListTile(
                  leading: const Icon(Icons.favorite, color: Colors.teal),
                  title: Text(
                    e.text,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(fmtDate(e.time)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'مشاركة',
                        icon: const Icon(Icons.share, color: Colors.teal),
                        onPressed: () => openWhatsApp(
                          context,
                          '${e.text}\n— Sugar | $kBrand',
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                        ),
                        onPressed: () => _delete(e),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================
// الإعلانات: العرض + الإدارة
// ============================================================

class AdsScreen extends StatefulWidget {
  const AdsScreen({super.key});

  @override
  State<AdsScreen> createState() => _AdsScreenState();
}

class _AdsScreenState extends State<AdsScreen> {
  List<AdItem> ads = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final cached = await AdsRepo.loadCached();
    if (!mounted) return;
    setState(() {
      ads = cached;
      loading = false;
    });
    final fresh = await AdsRepo.refreshAndLoad();
    if (!mounted) return;
    setState(() => ads = fresh);
  }

  Future<void> _openAdmin() async {
    final pinCtrl = TextEditingController();
    final stored = await Storage.loadAdminPin();
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('دخول المطور'),
        content: TextField(
          controller: pinCtrl,
          keyboardType: TextInputType.number,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'رمز PIN',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(pinCtrl.text.trim() == stored),
            child: const Text('دخول'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const AdsAdminScreen()),
      );
      _load();
    } else if (ok == false && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('رمز PIN غير صحيح')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إعلانات الأدوية والعروض'),
        actions: [
          IconButton(
            tooltip: 'إدارة الإعلانات (للمطور)',
            icon: const Icon(Icons.lock_outline),
            onPressed: _openAdmin,
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  const Card(
                    color: Colors.amber,
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        'الإعلانات معروضة من شركات/جهات معلنة. استشر طبيبك قبل استخدام أي دواء، ولا تعتمد على الإعلان كوصفة علاجية.',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (ads.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          children: [
                            const Icon(Icons.campaign, size: 52, color: Colors.orange),
                            const SizedBox(height: 8),
                            const Text(
                              'لا توجد إعلانات منشورة حاليًا',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'لإضافة إعلان دواء أو منتج صحي لمرضى السكر يظهر فورًا في التطبيق:',
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            FilledButton.icon(
                              onPressed: () => openWhatsAppNumber(
                                context,
                                kPhone,
                                'أرغب في نشر إعلان دواء داخل تطبيق Sugar',
                              ),
                              icon: const Icon(Icons.chat),
                              label: const Text('تواصل مع المطور $kPhone'),
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.teal,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...ads.map((ad) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _AdCard(ad: ad),
                        )),
                ],
              ),
            ),
    );
  }
}

class AdsAdminScreen extends StatefulWidget {
  const AdsAdminScreen({super.key});

  @override
  State<AdsAdminScreen> createState() => _AdsAdminScreenState();
}

class _AdsAdminScreenState extends State<AdsAdminScreen> {
  List<AdItem> localAds = [];
  List<AdItem> remoteAds = [];
  bool loading = true;

  static const String sampleJson = '''{
  "ads": [
    {
      "id": "ad-1",
      "title": "اسم الدواء أو المنتج",
      "company": "اسم الشركة الدوائية",
      "description": "وصف مختصر مناسب لمرضى السكر",
      "phone": "776568642",
      "whatsapp": "967776568642",
      "link": "",
      "active": true
    }
  ]
}''';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await Storage.loadLocalAds();
    final r = await Storage.loadRemoteAdsCache();
    if (!mounted) return;
    setState(() {
      localAds = l;
      remoteAds = r;
      loading = false;
    });
    _refreshRemote();
  }

  Future<void> _refreshRemote() async {
    final remote = await AdsRepo.fetchRemote();
    if (!mounted) return;
    setState(() {
      remoteAds = remote;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم تحديث الإعلانات من الإنترنت ✅'),
        backgroundColor: Colors.teal,
      ),
    );
  }

  Future<void> _saveLocal(List<AdItem> list) async {
    await Storage.saveLocalAds(list);
    if (!mounted) return;
    setState(() => localAds = list);
  }

  Future<void> _editAd([AdItem? existing]) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final companyCtrl = TextEditingController(text: existing?.company ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? kPhone);
    final waCtrl = TextEditingController(text: existing?.whatsapp ?? kWhatsApp);
    final linkCtrl = TextEditingController(text: existing?.link ?? '');
    bool active = existing?.active ?? true;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'إعلان جديد' : 'تعديل الإعلان'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم الدواء / المنتج',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: companyCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم الشركة / الجهة',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: descCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'وصف الإعلان',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'رقم الهاتف',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: waCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'رقم واتساب',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: linkCtrl,
                  decoration: const InputDecoration(
                    labelText: 'رابط (اختياري)',
                    border: OutlineInputBorder(),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('إعلان نشط ويظهر في التطبيق'),
                  value: active,
                  onChanged: (v) => setDialogState(() => active = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );

    if (ok != true) return;
    if (titleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب عنوان الإعلان أولًا')),
      );
      return;
    }

    final ad = AdItem(
      id: existing?.id ?? 'ad-${DateTime.now().microsecondsSinceEpoch}',
      title: titleCtrl.text.trim(),
      company: companyCtrl.text.trim(),
      description: descCtrl.text.trim(),
      phone: phoneCtrl.text.trim(),
      whatsapp: waCtrl.text.trim(),
      link: linkCtrl.text.trim(),
      active: active,
      remote: false,
    );

    if (existing == null) {
      await _saveLocal([...localAds, ad]);
    } else {
      await _saveLocal(
        localAds.map((e) => e.id == existing.id ? ad : e).toList(),
      );
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم حفظ الإعلان — سيظهر فورًا في الرئيسية ✅'),
          backgroundColor: Colors.teal,
        ),
      );
    }
  }

  Future<void> _toggleLocal(AdItem ad) async {
    final updated = localAds
        .map(
          (e) => e.id == ad.id
              ? AdItem(
                  id: e.id,
                  title: e.title,
                  company: e.company,
                  description: e.description,
                  phone: e.phone,
                  whatsapp: e.whatsapp,
                  link: e.link,
                  active: !e.active,
                  remote: false,
                )
              : e,
        )
        .toList();
    await _saveLocal(updated);
  }

  Future<void> _deleteLocal(AdItem ad) async {
    final updated = localAds.where((e) => e.id != ad.id).toList();
    await _saveLocal(updated);
  }

  Future<void> _changePin() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تغيير رمز الدخول (PIN)'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'رمز جديد',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      await Storage.saveAdminPin(ctrl.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تغيير رمز PIN ✅')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة الإعلانات'),
        actions: [
          IconButton(
            tooltip: 'تغيير رمز PIN',
            icon: const Icon(Icons.password),
            onPressed: _changePin,
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Card(
                  color: Colors.teal.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'كيف يظهر الإعلان فورًا؟',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          '1) من هنا: اضغط زر «إعلان جديد» وأضف الإعلان — سيظهر فورًا في الرئيسية على هذا الجهاز.\n'
                          '2) لجميع المستخدمين بدون إعادة بناء التطبيق: عدّل ملف ads.json في GitHub بنفس الصيغة، وسيصل لكل الأجهزة عند فتح التطبيق مع الإنترنت.',
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: () =>
                                  openExternalLink(context, AdsRepo.newUrl),
                              icon: const Icon(Icons.add_link),
                              label: const Text('إنشاء ads.json'),
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.teal,
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  openExternalLink(context, AdsRepo.editUrl),
                              icon: const Icon(Icons.edit),
                              label: const Text('تعديل ads.json'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () async {
                                await Clipboard.setData(
                                  const ClipboardData(text: sampleJson),
                                );
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('تم نسخ نموذج JSON ✅'),
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(Icons.copy),
                              label: const Text('نسخ نموذج JSON'),
                            ),
                            OutlinedButton.icon(
                              onPressed: _refreshRemote,
                              icon: const Icon(Icons.sync),
                              label: const Text('تحديث من الإنترنت'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text(
                      'إعلانات ads.json (لجميع المستخدمين)',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const Spacer(),
                    Text('${remoteAds.length}',
                        style: const TextStyle(color: Colors.grey)),
                  ],
                ),
                const SizedBox(height: 6),
                if (remoteAds.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        'لا توجد إعلانات محمّلة من ads.json حاليًا.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  )
                else
                  ...remoteAds.map(
                    (ad) => Card(
                      child: ListTile(
                        leading: const Icon(Icons.public, color: Colors.teal),
                        title: Text(
                          ad.title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${ad.company}\n${ad.description}',
                        ),
                        isThreeLine: true,
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Text(
                      'إعلانات محلية (هذا الجهاز)',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const Spacer(),
                    Text('${localAds.length}',
                        style: const TextStyle(color: Colors.grey)),
                  ],
                ),
                const SizedBox(height: 6),
                if (localAds.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(14),
                      child: Text(
                        'لا توجد إعلانات محلية. اضغط زر + لإضافة إعلان.',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  )
                else
                  ...localAds.map(
                    (ad) => Card(
                      child: ListTile(
                        leading: Icon(
                          ad.active ? Icons.campaign : Icons.campaign_outlined,
                          color: ad.active ? Colors.orange : Colors.grey,
                        ),
                        title: Text(
                          ad.title,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${ad.company}\n${ad.active ? "نشط" : "متوقف"}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Switch(
                              value: ad.active,
                              onChanged: (_) => _toggleLocal(ad),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.teal),
                              onPressed: () => _editAd(ad),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                              ),
                              onPressed: () => _deleteLocal(ad),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editAd(),
        icon: const Icon(Icons.add),
        label: const Text('إعلان جديد'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
      ),
    );
  }
}

// ============================================================
// المزيد + تقرير PDF
// ============================================================

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  Future<void> _exportPdf(BuildContext ctx) async {
    final readings = await Storage.loadReadings();
    if (readings.isEmpty) {
      ScaffoldMessenger.of(ctx).showSnackBar(
        const SnackBar(content: Text('لا توجد قراءات لتصديرها')),
      );
      return;
    }

    try {
      pw.Font regular = pw.Font.helvetica();
      pw.Font bold = pw.Font.helveticaBold();
      try {
        final r = await rootBundle.load('assets/fonts/Amiri-Regular.ttf');
        final b = await rootBundle.load('assets/fonts/Amiri-Bold.ttf');
        regular = pw.Font.ttf(r);
        bold = pw.Font.ttf(b);
      } catch (_) {}

      pw.MemoryImage? logo;
      try {
        final l = await rootBundle.load('assets/images/logo.png');
        logo = pw.MemoryImage(l.buffer.asUint8List());
      } catch (_) {}

      final values = readings.map((e) => e.value).toList();
      final avg = (values.reduce((a, b) => a + b) / values.length).round();
      final high = values.where((v) => v > 140).length;
      final low = values.where((v) => v < 70).length;
      final inRange = values.where((v) => v >= 70 && v <= 140).length;

      final doc = pw.Document(
        theme: pw.ThemeData.withFont(base: regular, bold: bold),
      );

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(28),
          textDirection: pw.TextDirection.rtl,
          build: (context) => [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                if (logo != null) pw.Image(logo, width: 78, height: 78),
                pw.SizedBox(width: 14),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text(
                      'SUGAR',
                      style: pw.TextStyle(
                        font: bold,
                        fontSize: 24,
                        color: PdfColors.teal800,
                      ),
                    ),
                    pw.Text(
                      'تقرير لأصحاب السكر',
                      style: pw.TextStyle(
                        font: bold,
                        fontSize: 22,
                        color: PdfColors.teal900,
                      ),
                    ),
                    pw.Text(
                      'Zakaria ALAzANi 776568642 — خدمة تطوير البرامج',
                      style: pw.TextStyle(
                        font: regular,
                        fontSize: 11,
                        color: PdfColors.teal700,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 6),
            pw.Center(
              child: pw.Text(
                '﴿ وَإِذَا مَرِضْتُ فَهُوَ يَشْفِينِ ﴾',
                style: pw.TextStyle(
                  font: bold,
                  fontSize: 16,
                  color: PdfColors.teal700,
                ),
              ),
            ),
            pw.Center(
              child: pw.Text(
                'سورة الشعراء - الآية 80',
                style: pw.TextStyle(
                  font: regular,
                  fontSize: 10,
                  color: PdfColors.grey700,
                ),
              ),
            ),
            pw.SizedBox(height: 10),
            pw.Divider(color: PdfColors.teal300),
            pw.SizedBox(height: 8),
            pw.Text(
              'تاريخ التقرير: ${fmtDate(DateTime.now())}',
              style: pw.TextStyle(font: regular, fontSize: 12),
            ),
            pw.SizedBox(height: 6),
            pw.Text(
              'عدد القراءات: ${readings.length}   |   المتوسط: $avg   |   داخل النطاق: $inRange   |   مرتفعة: $high   |   منخفضة: $low',
              style: pw.TextStyle(font: regular, fontSize: 12),
            ),
            pw.SizedBox(height: 10),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey400),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.teal100),
                  children: [
                    _pdfCell('التاريخ', bold),
                    _pdfCell('القراءة mg/dL', bold),
                    _pdfCell('النوع', bold),
                    _pdfCell('ملاحظة', bold),
                  ],
                ),
                ...readings.map(
                  (r) => pw.TableRow(
                    children: [
                      _pdfCell(fmtDate(r.time), regular),
                      _pdfCell('${r.value}', regular),
                      _pdfCell(r.tag ?? '-', regular),
                      _pdfCell(r.note ?? '-', regular),
                    ],
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 12),
            pw.Text(
              'تنبيه: هذا التقرير للتوعية والمتابعة فقط، ولا يُستخدم كبديل عن استشارة الطبيب.',
              style: pw.TextStyle(
                font: regular,
                fontSize: 11,
                color: PdfColors.red700,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Text(
              'إعداد وتطوير: Zakaria ALAzANi 776568642 — خدمة تطوير البرامج\nنسألكم الدعاء بالتوفيق 💚',
              style: pw.TextStyle(
                font: bold,
                fontSize: 12,
                color: PdfColors.teal800,
              ),
            ),
          ],
        ),
      );

      await Printing.layoutPdf(
        onLayout: (format) async => doc.save(),
        name: 'تقرير_لأصحاب_السكر_Zakaria_ALAzANi',
      );
    } catch (e) {
      ScaffoldMessenger.of(ctx).showSnackBar(
        SnackBar(
          content: Text('تعذر التصدير: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _shareApp(BuildContext ctx) async {
    const text = '📱 تطبيق «Sugar — Zakaria ALAzANi 776568642»\n'
        'خدمة تطوير البرامج | لخدمات أصحاب السكر المجاني\n'
        '✅ مجاني ويعمل بدون إنترنت\n'
        '✅ تسجيل قراءات السكر + رسم بياني وإحصائيات\n'
        '✅ منبه يومي للأدوية والأذكار\n'
        '✅ إشعارات جماعية ورسائل واتساب\n'
        '✅ تقرير PDF عربي للطبيب\n'
        '✅ دليل مستشفيات يمنية (الحديدة، تعز/خدير، وبقية المحافظات)\n'
        '✅ مساحة إعلانات لشركات الأدوية\n'
        '✅ سجل دعواتكم بالتوفيق 💚\n\n'
        'للتواصل وتطوير التطبيقات: 776568642\n'
        'حمّله الآن وساعد غيرك 💚';
    await openWhatsApp(ctx, text);
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المزيد')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
            title: const Text('تصدير تقرير PDF'),
            subtitle: const Text(
              'Sugar — تقرير لأصحاب السكر | Zakaria ALAzANi',
            ),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => _exportPdf(context),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.campaign, color: Colors.orange),
            title: const Text('الإعلانات والعروض الطبية'),
            subtitle: const Text('إعلانات الأدوية والشركات المناسبة لمرضى السكر'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => _push(context, const AdsScreen()),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.lock_outline, color: Colors.deepOrange),
            title: const Text('إدارة الإعلانات (للمطور)'),
            subtitle: const Text('إضافة إعلان فورًا + ربط ads.json'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => _push(context, const AdsAdminScreen()),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.campaign, color: Colors.teal),
            title: const Text('الإشعارات الجماعية'),
            subtitle: const Text('إرسال رسالة لمجموعة واتساب أو جدولتها يوميًا'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => _push(context, const BroadcastsScreen()),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.auto_awesome, color: Colors.teal),
            title: const Text('تذكير بالأذكار'),
            subtitle: const Text('استغفر الله / اللهم صل وسلم على نبينا محمد...'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => _push(context, const DhikrScreen()),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.favorite, color: Colors.pink),
            title: const Text('سجل دعواتكم لي بالتوفيق'),
            subtitle: const Text('اكتب دعوة وسجّلها'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => _push(context, const DuaScreen()),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.share, color: Colors.teal),
            title: const Text('شارك التطبيق مع أصدقائك'),
            subtitle: const Text('ساعد غيرك على متابعة مرضه'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => _shareApp(context),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.local_hospital, color: Colors.red),
            title: const Text('دليل المستشفيات اليمنية'),
            subtitle: const Text('الحديدة، تعز/خدير، وبقية المحافظات'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => _push(context, const CampsScreen()),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.lightbulb, color: Colors.orange),
            title: const Text('نصائح صحية'),
            subtitle: const Text('نصائح عامة لمرضى السكري'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => _push(context, const TipsScreen()),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline, color: Colors.blue),
            title: const Text('عن التطبيق'),
            subtitle: const Text('الإصدار 3.0 — Sugar'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => _push(context, const AboutScreen()),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// دليل المستشفيات (الحديدة + تعز/خدير + بقية المحافظات)
// ============================================================

class CampsScreen extends StatefulWidget {
  const CampsScreen({super.key});

  @override
  State<CampsScreen> createState() => _CampsScreenState();
}

class _CampsScreenState extends State<CampsScreen> {
  String _selectedGov = 'الكل';
  String _query = '';

  static const List<Hospital> hospitals = [
    // الحديدة (المطلوبة)
    Hospital(
      name: 'مستشفى الأمل العربي',
      gov: 'الحديدة',
      area: 'شارع صنعاء - الحديدة',
      note: 'مخيمات فحص سكر دورية — اتصل للتأكد',
    ),
    Hospital(
      name: 'مستشفى الثورة العام',
      gov: 'الحديدة',
      area: 'شارع صنعاء - الحديدة',
      note: 'طوارئ وباطنية',
    ),
    Hospital(
      name: 'مستشفى الأقصى التخصصي',
      gov: 'الحديدة',
      area: 'مدينة الحديدة',
      note: 'تخصصي — باطنية/غدد صماء',
    ),
    Hospital(
      name: 'مستشفى الأنهار',
      gov: 'الحديدة',
      area: 'مدينة الحديدة',
    ),
    Hospital(
      name: 'مستشفى 22 مايو',
      gov: 'الحديدة',
      area: 'مدينة الحديدة',
    ),

    // تعز وخدير (المطلوبة)
    Hospital(
      name: 'مستشفى الريادة',
      gov: 'تعز وخدير',
      area: 'مديرية خدير - تعز',
      note: 'مستشفى الريادة - خدير',
    ),
    Hospital(
      name: 'مستشفى خدير المركزي',
      gov: 'تعز وخدير',
      area: 'مديرية خدير - تعز',
    ),
    Hospital(
      name: 'مستشفى الثورة العام',
      gov: 'تعز وخدير',
      area: 'شارع التحرير - تعز',
    ),
    Hospital(
      name: 'المستشفى الجمهوري',
      gov: 'تعز وخدير',
      area: 'وسط المدينة - تعز',
    ),
    Hospital(
      name: 'مستشفى البرح',
      gov: 'تعز وخدير',
      area: 'مديرية البرح - تعز',
    ),
    Hospital(
      name: 'مستشفى الراهدة',
      gov: 'تعز وخدير',
      area: 'مديرية الراهدة - تعز',
    ),

    // صنعاء
    Hospital(
      name: 'مستشفى الثورة العام',
      gov: 'صنعاء',
      area: 'شارع الزبيري',
    ),
    Hospital(
      name: 'المستشفى الجمهوري',
      gov: 'صنعاء',
      area: 'شارع علي عبدالمغني',
    ),
    Hospital(
      name: 'مستشفى الكويت',
      gov: 'صنعاء',
      area: 'شارع القيادة',
    ),
    Hospital(
      name: 'مستشفى السبعين',
      gov: 'صنعاء',
      area: 'مديرية السبعين',
    ),
    Hospital(
      name: 'مستشفى 48 النموذجي',
      gov: 'صنعاء',
      area: 'حدة',
    ),

    // عدن
    Hospital(
      name: 'مستشفى الجمهورية',
      gov: 'عدن',
      area: 'خورمكسر',
    ),
    Hospital(
      name: 'مستشفى الصداقة',
      gov: 'عدن',
      area: 'الشيخ عثمان',
    ),
    Hospital(
      name: 'مستشفى عدن العام',
      gov: 'عدن',
      area: 'المنصورة',
    ),
    Hospital(
      name: 'مستشفى البريقة',
      gov: 'عدن',
      area: 'مديرية البريقة',
    ),

    // إب
    Hospital(name: 'مستشفى إب العام', gov: 'إب', area: 'وسط المدينة'),
    Hospital(name: 'مستشفى الثورة العام', gov: 'إب', area: 'شارع الثورة'),
    Hospital(name: 'مستشفى القاعدة النموذجي', gov: 'إب', area: 'القاعدة'),
    Hospital(name: 'مستشفى العدين', gov: 'إب', area: 'مديرية العدين'),

    // ذمار
    Hospital(name: 'مستشفى ذمار العام', gov: 'ذمار', area: 'شارع صنعاء'),
    Hospital(name: 'مستشفى معبر', gov: 'ذمار', area: 'مديرية معبر'),

    // حجة
    Hospital(name: 'مستشفى حجة العام', gov: 'حجة', area: 'وسط المدينة'),
    Hospital(name: 'مستشفى عبس', gov: 'حجة', area: 'مديرية عبس'),

    // حضرموت
    Hospital(
      name: 'مستشفى المكلا (ابن سيناء)',
      gov: 'حضرموت',
      area: 'شارع الميناء - المكلا',
    ),
    Hospital(
      name: 'مستشفى سيئون العام',
      gov: 'حضرموت',
      area: 'وسط مدينة سيئون',
    ),
    Hospital(name: 'مستشفى الشحر', gov: 'حضرموت', area: 'مدينة الشحر'),

    // مأرب
    Hospital(name: 'مستشفى مأرب العام', gov: 'مأرب', area: 'وسط المدينة'),
    Hospital(name: 'مستشفى كوفل', gov: 'مأرب', area: 'مديرية كوفل'),

    // البيضاء
    Hospital(name: 'مستشفى البيضاء العام', gov: 'البيضاء', area: 'وسط المدينة'),
    Hospital(name: 'مستشفى رداع العام', gov: 'البيضاء', area: 'مدينة رداع'),

    // الضالع
    Hospital(name: 'مستشفى الضالع العام', gov: 'الضالع', area: 'وسط المدينة'),

    // لحج
    Hospital(
      name: 'مستشفى ابن خلدون',
      gov: 'لحج',
      area: 'الحوطة - لحج',
    ),

    // أبين
    Hospital(
      name: 'مستشفى زنجبار العام',
      gov: 'أبين',
      area: 'زنجبار - أبين',
    ),
    Hospital(name: 'مستشفى جعار', gov: 'أبين', area: 'جعار - أبين'),

    // شبوة
    Hospital(name: 'مستشفى عتق العام', gov: 'شبوة', area: 'عتق - شبوة'),
    Hospital(name: 'مستشفى بيحان', gov: 'شبوة', area: 'بيحان - شبوة'),

    // بقية المحافظات
    Hospital(name: 'مستشفى عمران العام', gov: 'عمران', area: 'وسط المدينة'),
    Hospital(name: 'مستشفى صعدة العام', gov: 'صعدة', area: 'وسط المدينة'),
    Hospital(name: 'مستشفى الحزم العام', gov: 'الجوف', area: 'الحزم - الجوف'),
    Hospital(name: 'مستشفى المحويت العام', gov: 'المحويت', area: 'وسط المدينة'),
    Hospital(name: 'مستشفى الجبين العام', gov: 'ريمة', area: 'الجبين - ريمة'),
    Hospital(name: 'مستشفى خليفة', gov: 'سقطرى', area: 'حديبو - سقطرى'),
  ];

  static const List<String> govs = [
    'الكل',
    'الحديدة',
    'تعز وخدير',
    'صنعاء',
    'عدن',
    'إب',
    'ذمار',
    'حجة',
    'حضرموت',
    'مأرب',
    'البيضاء',
    'الضالع',
    'لحج',
    'أبين',
    'شبوة',
    'عمران',
    'صعدة',
    'الجوف',
    'المحويت',
    'ريمة',
    'سقطرى',
  ];

  List<Hospital> get _filtered {
    final q = _query.trim();
    return hospitals.where((h) {
      final govOk = _selectedGov == 'الكل' || h.gov == _selectedGov;
      final qOk = q.isEmpty ||
          h.name.contains(q) ||
          h.gov.contains(q) ||
          h.area.contains(q);
      return govOk && qOk;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;

    return Scaffold(
      appBar: AppBar(title: const Text('دليل المستشفيات اليمنية')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'ابحث باسم المستشفى أو المنطقة...',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          SizedBox(
            height: 50,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              scrollDirection: Axis.horizontal,
              itemCount: govs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                final g = govs[i];
                return ChoiceChip(
                  label: Text(g),
                  selected: _selectedGov == g,
                  onSelected: (_) => setState(() => _selectedGov = g),
                );
              },
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Card(
                  color: Colors.amber.shade50,
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'قائمة إرشادية — اتصل بالمستشفى قبل الذهاب للتأكد من وجود مخيم فحص سكر مجاني، وتابع إعلانات وزارة الصحة والمحافظة.',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (list.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'لا توجد نتائج مطابقة',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ),
                  )
                else
                  ...list.map(
                    (h) => Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.location_on,
                          color: Colors.teal,
                        ),
                        title: Text(
                          h.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          '${h.gov} — ${h.area}'
                          '${h.note != null ? '\n${h.note}' : ''}',
                        ),
                        isThreeLine: h.note != null,
                        trailing: IconButton(
                          icon: const Icon(Icons.map, color: Colors.teal),
                          tooltip: 'فتح الخريطة',
                          onPressed: () async {
                            final q = Uri.encodeComponent(
                              '${h.name} ${h.area} ${h.gov} اليمن',
                            );
                            final uri = Uri.parse(
                              'https://www.google.com/maps/search/?api=1&query=$q',
                            );
                            try {
                              await launchUrl(
                                uri,
                                mode: LaunchMode.externalApplication,
                              );
                            } catch (_) {}
                          },
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// نصائح صحية
// ============================================================

class TipsScreen extends StatelessWidget {
  const TipsScreen({super.key});

  static const List<Map<String, String>> tips = [
    {
      'title': 'الفحص المنتظم',
      'body': 'افحص سكرك بانتظام حسب توصية طبيبك. الصيام عادة 8 ساعات.',
    },
    {
      'title': 'التغذية الصحية',
      'body': 'قلل السكريات والنشويات البيضاء. أكثر من الخضروات والبروتين.',
    },
    {
      'title': 'الرياضة',
      'body': '30 دقيقة مشي يوميًا تقلل السكر بشكل ملحوظ.',
    },
    {
      'title': 'الأدوية',
      'body': 'لا تتوقف عن الدواء دون استشارة الطبيب، حتى لو تحسنت قراءاتك.',
    },
    {
      'title': 'القدمين',
      'body': 'افحص قدميك يوميًا. أي جرح يحتاج علاجًا فوريًا.',
    },
    {
      'title': 'علامات الخطر',
      'body': 'دوخة شديدة، تعرق، ارتجاف، تشوش الرؤية = اذهب للمستشفى فورًا.',
    },
    {
      'title': 'الماء',
      'body': 'اشرب ماءً كافيًا يوميًا (8 أكواب) إلا إذا منعك طبيبك.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('نصائح صحية')),
      body: ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: tips.length,
        itemBuilder: (_, i) => Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.teal.shade100,
                      child: Text(
                        '${i + 1}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.teal,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      tips[i]['title']!,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(tips[i]['body']!),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// عن التطبيق
// ============================================================

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('عن التطبيق')),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            color: Colors.teal,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const AppLogo(size: 96),
                  const SizedBox(height: 10),
                  const Text(
                    'SUGAR',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 26,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const Text(
                    'Zakaria ALAzANi 776568642',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const Text(
                    'خدمة تطوير البرامج',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const Text(
                    kCommunity,
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    kVerse,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Amiri',
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'الإصدار 3.0',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      FilledButton.icon(
                        onPressed: () => openWhatsAppNumber(
                          context,
                          kPhone,
                          'استفسار بخصوص تطبيق Sugar',
                        ),
                        icon: const Icon(Icons.chat),
                        label: const Text('واتساب'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.green.shade600,
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => openDial(context, kPhone),
                        icon: const Icon(Icons.call, color: Colors.white),
                        label: const Text(
                          kPhone,
                          style: TextStyle(color: Colors.white),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.white70),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            color: Colors.red,
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                '⚠️ تحذير طبي مهم\n\n'
                'هذا التطبيق لا يقيس السكر في الدم ولا يحتوي على أي مستشعر أو تحليل. '
                'وظيفته تسجيل القراءات من جهازك الحقيقي، تذكيرك بالأدوية والأذكار، '
                'الإشعارات الجماعية، عرض إعلانات الأدوية المعلنة، والمعلومات التوعوية.\n\n'
                'لا تستخدم أي قراءة أو إعلان لاتخاذ قرار علاجي. استشر طبيبك دائمًا.',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ما الذي يقدّمه التطبيق؟',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text('✅ تسجيل قراءات السكر + رسم بياني وإحصائيات'),
                  Text('✅ منبه يومي لمواعيد الأدوية'),
                  Text('✅ تذكير بالأذكار حسب اختيارك'),
                  Text('✅ إشعارات جماعية ورسائل واتساب'),
                  Text('✅ إعلانات أدوية للشركات + تحديث فوري من ads.json'),
                  Text('✅ تقرير PDF عربي للطبيب'),
                  Text('✅ دليل مستشفيات يمنية (الحديدة، تعز/خدير، وبقية المحافظات)'),
                  Text('✅ سجل دعواتكم بالتوفيق'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'عن المطوّر',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text('Zakaria ALAzANi 776568642'),
                  Text('خدمة تطوير البرامج — تطبيقات أندرويد ويب'),
                  Text('تطبيق Sugar مجاني لخدمة مرضى السكري في اليمن'),
                  Text('يعمل بدون إنترنت — بياناتك على جهازك فقط'),
                  SizedBox(height: 8),
                  Text(
                    'نسألكم الدعاء بالتوفيق 💚',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF00796B),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

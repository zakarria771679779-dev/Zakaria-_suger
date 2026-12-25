// ============================================================
// تطبيق: زكريا العزاني لخدمات أصحاب السكر المجاني
// ============================================================

import 'dart:convert';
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

// 1) البيانات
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

// 2) التخزين المحلي
class Storage {
  static const _readingsKey = 'readings_v1';
  static const _remindersKey = 'reminders_v1';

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
}

// 3) التنبيهات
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
  }) async {
    await init();

    final now = tz.TZDateTime.now(tz.local);
    var when = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (when.isBefore(now)) when = when.add(const Duration(days: 1));

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'meds_channel',
        'تذكيرات الأدوية',
        channelDescription: 'تنبيهات مواعيد الأدوية',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        category: AndroidNotificationCategory.alarm,
      ),
      iOS: DarwinNotificationDetails(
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
    } catch (e) {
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

  static Future<void> testNow() async {
    await init();
    await _plugin.show(
      9999,
      'تجربة تنبيه',
      'التنبيهات تعمل بنجاح ✅',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'meds_channel',
          'تذكيرات الأدوية',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
        ),
      ),
    );
  }
}

// 4) أدوات مساعدة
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

// 5) نقطة الدخول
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
      title: 'زكريا العزاني للسكر',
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
      ),
      home: const Home(),
    );
  }
}

// 6) الشاشة الرئيسية + التنقل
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
                label: 'الرئيسية'),
            NavigationDestination(
                icon: Icon(Icons.list_alt_outlined),
                selectedIcon: Icon(Icons.list_alt),
                label: 'السجل'),
            NavigationDestination(
                icon: Icon(Icons.show_chart),
                label: 'الرسم'),
            NavigationDestination(
                icon: Icon(Icons.alarm_outlined),
                selectedIcon: Icon(Icons.alarm),
                label: 'التذكير'),
            NavigationDestination(
                icon: Icon(Icons.apps), label: 'المزيد'),
          ],
        ),
      ),
    );
  }
}

// 7) لوحة الرئيسية
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<Reading> readings = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await Storage.loadReadings();
    setState(() => readings = r);
  }

  int? _avg() {
    if (readings.isEmpty) return null;
    final sum = readings.fold<int>(0, (s, r) => s + r.value);
    return (sum / readings.length).round();
  }

  int _countInRange() => readings.where((r) => r.value >= 70 && r.value <= 140).length;
  int _countHigh() => readings.where((r) => r.value > 140).length;
  int _countLow() => readings.where((r) => r.value < 70).length;

  @override
  Widget build(BuildContext context) {
    final latest = readings.isNotEmpty ? readings.last : null;
    final avg = _avg();

    return Scaffold(
      appBar: AppBar(
        title: const Text('زكريا العزاني للسكر'),
        backgroundColor: Colors.teal.shade50,
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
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
                        'هذا التطبيق للتوعية وتسجيل القراءات فقط، ولا يقيس السكر ولا يغني عن الطبيب.',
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
            const SizedBox(height: 12),
            if (latest != null)
              Card(
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('آخر قراءة',
                          style: TextStyle(fontSize: 13, color: Colors.grey)),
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
                            child: Text('mg/dL',
                                style: TextStyle(fontSize: 16)),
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
                      Text(fmtDate(latest.time),
                          style: const TextStyle(color: Colors.grey)),
                      const SizedBox(height: 8),
                      Text(
                        readingStatus(latest.value),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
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
                      Icon(Icons.water_drop_outlined,
                          size: 60, color: Colors.teal),
                      SizedBox(height: 12),
                      Text(
                        'لا توجد قراءات بعد',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
            if (readings.isNotEmpty) ...[
              const Text('إحصائياتك',
                  style:
                      TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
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
                        Text('معلومة سريعة',
                            style: TextStyle(fontWeight: FontWeight.bold)),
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
            Text(value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: color,
                )),
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}

// 8) سجل القراءات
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
                      .map((t) => ChoiceChip(
                            label: Text(t),
                            selected: tag == t,
                            onSelected: (_) => setDialogState(() => tag = t),
                          ))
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
    setState(() => readings = updated);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('سجل القراءات'),
        backgroundColor: Colors.teal.shade50,
      ),
      body: readings.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.list_alt, size: 60, color: Colors.grey),
                    SizedBox(height: 12),
                    Text('لا توجد قراءات',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    SizedBox(height: 6),
                    Text('اضغط زر + لإضافة قراءة من جهازك',
                        style: TextStyle(color: Colors.grey)),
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
                          fontWeight: FontWeight.bold),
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

// 9) الرسم البياني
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
      appBar: AppBar(
        title: const Text('الرسم البياني'),
        backgroundColor: Colors.teal.shade50,
      ),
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
                      child: Text('لا توجد قراءات ضمن هذه الفترة',
                          style: TextStyle(color: Colors.grey)),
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
                                showTitles: true, reservedSize: 40),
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

// 10) التذكيرات (منبه الأدوية)
class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  List<Reminder> reminders = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await Storage.loadReminders();
    setState(() => reminders = r);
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
                      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}',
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

    final notifId = (DateTime.now().microsecondsSinceEpoch % 100000).toInt();
    final r = Reminder(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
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
    setState(() => reminders = updated);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'تم حفظ التذكير — سينبهك يوميًا الساعة ${r.hour.toString().padLeft(2, '0')}:${r.minute.toString().padLeft(2, '0')}'),
          backgroundColor: Colors.teal,
        ),
      );
    }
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
    setState(() => reminders = updated);
  }

  Future<void> _delete(Reminder r) async {
    await Notif.cancel(r.notificationId);
    final updated = reminders.where((e) => e.id != r.id).toList();
    await Storage.saveReminders(updated);
    setState(() => reminders = updated);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تذكيرات الأدوية'),
        backgroundColor: Colors.teal.shade50,
        actions: [
          IconButton(
            tooltip: 'اختبار التنبيه',
            icon: const Icon(Icons.notifications_active),
            onPressed: () async {
              await Notif.testNow();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content:
                        Text('إن ظهر إشعار الآن، فالتنبيهات تعمل ✅'),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: reminders.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.alarm, size: 60, color: Colors.grey),
                    SizedBox(height: 12),
                    Text('لا توجد تذكيرات',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    SizedBox(height: 6),
                    Text(
                      'اضغط + لإضافة دواء وموعده\nوسينبهك التطبيق يوميًا في ذلك الوقت',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: reminders.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final r = reminders[i];
                return ListTile(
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
                          '${r.hour.toString().padLeft(2, '0')}:${r.minute.toString().padLeft(2, '0')}',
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
                  title: Text(r.title,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(r.enabled ? 'مفعّل — ينبهك يوميًا' : 'متوقف'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Switch(
                        value: r.enabled,
                        onChanged: (_) => _toggle(r),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        onPressed: () => _delete(r),
                      ),
                    ],
                  ),
                );
              },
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

// 11) تبويب المزيد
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
      final font = await PdfGoogleFonts.cairoRegular();
      final doc = pw.Document(
        theme: pw.ThemeData.withFont(base: font, bold: font),
      );

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          build: (context) => [
            pw.Header(
              level: 0,
              text: 'تقرير قراءات السكر',
            ),
            pw.Text('تطبيق زكريا العزاني لخدمات أصحاب السكر المجاني'),
            pw.Text('تاريخ التقرير: ${fmtDate(DateTime.now())}'),
            pw.SizedBox(height: 12),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey),
              children: [
                pw.TableRow(
                  decoration:
                      const pw.BoxDecoration(color: PdfColors.teal100),
                  children: [
                    pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text('التاريخ')),
                    pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text('القراءة')),
                    pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text('النوع')),
                    pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text('ملاحظة')),
                  ],
                ),
                ...readings.map(
                  (r) => pw.TableRow(
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(fmtDate(r.time)),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text('${r.value} mg/dL'),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(r.tag ?? '-'),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(5),
                        child: pw.Text(r.note ?? '-'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 14),
            pw.Text(
              'تنبيه: هذا التقرير للتوعية فقط ولا يُستخدم كبديل عن استشارة الطبيب.',
              style: const pw.TextStyle(color: PdfColors.red),
            ),
          ],
        ),
      );

      await Printing.layoutPdf(
        onLayout: (format) async => doc.save(),
        name: 'تقرير_السكر_${DateTime.now().millisecondsSinceEpoch}',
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
    const text = '📱 تطبيق «زكريا العزاني لخدمات أصحاب السكر المجاني»\n'
        '✅ مجاني بالكامل\n'
        '✅ يعمل بدون إنترنت\n'
        '✅ يسجل قراءات السكر + رسم بياني\n'
        '✅ ينبهك بمواعيد الأدوية يوميًا\n'
        '✅ يصدّر تقرير PDF لطبيبك\n'
        '✅ دليل مستشفيات يمنية\n\n'
        'حمّله الآن وساعد غيرك 💚';

    await Clipboard.setData(const ClipboardData(text: text));
    if (ctx.mounted) {
      ScaffoldMessenger.of(ctx).showSnackBar(
        const SnackBar(
          content: Text('تم نسخ رسالة المشاركة — الصقها في واتساب أو أي تطبيق'),
          backgroundColor: Colors.teal,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('المزيد'),
        backgroundColor: Colors.teal.shade50,
      ),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.picture_as_pdf, color: Colors.red),
            title: const Text('تصدير تقرير PDF'),
            subtitle: const Text('شارك تقرير قراءاتك مع طبيبك'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => _exportPdf(context),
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
            subtitle: const Text('افتح الخريطة لأقرب مستشفى'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CampsScreen()),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.lightbulb, color: Colors.orange),
            title: const Text('نصائح صحية'),
            subtitle: const Text('نصائح عامة لمرضى السكري'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TipsScreen()),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.info_outline, color: Colors.blue),
            title: const Text('عن التطبيق'),
            subtitle: const Text('الإصدار 1.0'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const AboutScreen()),
              );
            },
          ),
        ],
      ),
    );
  }
}

// 12) دليل المستشفيات
class CampsScreen extends StatelessWidget {
  const CampsScreen({super.key});

  static const List<Map<String, String>> hospitals = [
    {'name': 'مستشفى الثورة العام', 'city': 'صنعاء', 'area': 'شارع الزبيري'},
    {'name': 'مستشفى الجمهورية', 'city': 'عدن', 'area': 'المنصورة'},
    {'name': 'مستشفى ذمار العام', 'city': 'ذمار', 'area': 'شارع صنعاء'},
    {'name': 'مستشفى الثورة - تعز', 'city': 'تعز', 'area': 'شارع التحرير'},
    {'name': 'مستشفى المكلا', 'city': 'المكلا', 'area': 'شارع الميناء'},
    {'name': 'مستشفى حجة العام', 'city': 'حجة', 'area': 'وسط المدينة'},
    {'name': 'مستشفى إب العام', 'city': 'إب', 'area': 'شارع العدين'},
    {'name': 'مستشفى الحديدة العام', 'city': 'الحديدة', 'area': 'شارع صنعاء'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('دليل المستشفيات'),
        backgroundColor: Colors.teal.shade50,
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            color: Colors.amber.shade50,
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'قائمة إرشادية — اتصل بالمستشفى قبل الذهاب للتأكد من وجود مخيم فحص مجاني.',
                style: TextStyle(fontSize: 13),
              ),
            ),
          ),
          const SizedBox(height: 8),
          ...hospitals.map(
            (h) => Card(
              child: ListTile(
                leading: const Icon(Icons.location_on, color: Colors.teal),
                title: Text(h['name']!,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${h['city']} — ${h['area']}'),
                trailing: IconButton(
                  icon: const Icon(Icons.map, color: Colors.teal),
                  tooltip: 'فتح الخريطة',
                  onPressed: () async {
                    final q = Uri.encodeComponent(
                        '${h['name']} ${h['city']} اليمن');
                    final uri = Uri.parse(
                        'https://www.google.com/maps/search/?api=1&query=$q');
                    try {
                      await launchUrl(uri,
                          mode: LaunchMode.externalApplication);
                    } catch (_) {}
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// 13) النصائح الصحية
class TipsScreen extends StatelessWidget {
  const TipsScreen({super.key});

  static const List<Map<String, String>> tips = [
    {
      'title': 'الفحص المنتظم',
      'body': 'افحص سكرك بانتظام حسب توصية طبيبك. الصيام عادة 8 ساعات.'
    },
    {
      'title': 'التغذية الصحية',
      'body': 'قلل السكريات والنشويات البيضاء. أكثر من الخضروات والبروتين.'
    },
    {
      'title': 'الرياضة',
      'body': '30 دقيقة مشي يوميًا تقلل السكر بشكل ملحوظ.'
    },
    {
      'title': 'الأدوية',
      'body': 'لا تتوقف عن الدواء دون استشارة الطبيب، حتى لو تحسنت قراءاتك.'
    },
    {
      'title': 'القدمين',
      'body': 'افحص قدميك يوميًا. أي جرح يحتاج علاجًا فوريًا.'
    },
    {
      'title': 'علامات الخطر',
      'body': 'دوخة شديدة، تعرق، ارتجاف، تشوش الرؤية = اذهب للمستشفى فورًا.'
    },
    {
      'title': 'الماء',
      'body': 'اشرب ماءً كافيًا يوميًا (8 أكواب) إلا إذا منعك طبيبك.'
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('نصائح صحية'),
        backgroundColor: Colors.teal.shade50,
      ),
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
                      child: Text('${i + 1}',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.teal)),
                    ),
                    const SizedBox(width: 10),
                    Text(tips[i]['title']!,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16)),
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

// 14) عن التطبيق
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('عن التطبيق'),
        backgroundColor: Colors.teal.shade50,
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Card(
            color: Colors.teal,
            child: const Padding(
              padding: EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(Icons.favorite, color: Colors.white, size: 48),
                  SizedBox(height: 10),
                  Text(
                    'زكريا العزاني\nلخدمات أصحاب السكر المجاني',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'الإصدار 1.0',
                    style: TextStyle(color: Colors.white70),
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
                'هذا التطبيق لا يقيس السكر في الدم. '
                'لا يحتوي على أي مستشعر أو تحليل. '
                'وظيفته تسجيل القراءات التي تحصل عليها من جهاز حقيقي، '
                'وتذكيرك بمواعيد أدويتك، وعرض معلومات توعوية.\n\n'
                'لا تستخدم أي قراءة في التطبيق لاتخاذ قرار علاجي. '
                'استشر طبيبك دائمًا.',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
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
                  Text('ما الذي يقدّمه التطبيق؟',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text('✅ تسجيل قراءات السكر وتاريخها'),
                  Text('✅ رسم بياني ملوّن لتتبع الحالة'),
                  Text('✅ تذكيرات يومية للأدوية مع تنبيه'),
                  Text('✅ إحصائيات ذكية'),
                  Text('✅ تصدير تقرير PDF'),
                  Text('✅ دليل مستشفيات يمنية'),
                  Text('✅ نصائح صحية عامة'),
                  Text('✅ مشاركة التطبيق مع الأصدقاء'),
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
                  Text('عن المطوّر',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text('زكريا العزاني'),
                  Text('تطبيق مجاني لخدمة مرضى السكري في اليمن'),
                  Text('يعمل بدون إنترنت — بياناتك على جهازك فقط'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

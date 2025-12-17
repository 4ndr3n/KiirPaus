import 'dart:async';
import 'package:flutter/material.dart';
import 'package:vibration/vibration.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

void main() {
runApp(const KiirPausApp());
}

class KiirPausApp extends StatelessWidget {
const KiirPausApp({super.key});

@override
Widget build(BuildContext context) {
return MaterialApp(
title: 'KiirPaus',
debugShowCheckedModeBanner: false,
theme: ThemeData(
useMaterial3: true,
colorSchemeSeed: Colors.blue,
brightness: Brightness.light,
),
home: const KiirPausHome(),
);
}
}

enum Mode { study, breakTime }

class KiirPausHome extends StatefulWidget {
const KiirPausHome({super.key});

@override
State<KiirPausHome> createState() => _KiirPausHomeState();
}

class _KiirPausHomeState extends State<KiirPausHome> {
// Presets (lihtne koolitöö jaoks)
final List<int> _studyOptions = const [10, 15, 20, 25, 30, 45, 60];
final List<int> _breakOptions = const [3, 5, 7, 10, 15];

int _studyMinutes = 25;
int _breakMinutes = 5;

Mode _mode = Mode.study;
bool _isRunning = false;

Timer? _timer;
int _remainingSeconds = 25 * 60;

int _sessionsToday = 0;

late FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin;

@override
void initState() {
super.initState();
flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
const AndroidInitializationSettings initializationSettingsAndroid =
AndroidInitializationSettings('@mipmap/ic_launcher');
const InitializationSettings initializationSettings =
InitializationSettings(android: initializationSettingsAndroid);
flutterLocalNotificationsPlugin.initialize(initializationSettings);
}

@override
void dispose() {
_timer?.cancel();
super.dispose();
}

Future<void> _showNotification(String message) async {
const AndroidNotificationDetails androidPlatformChannelSpecifics =
AndroidNotificationDetails(
'kiirpaus_channel', 'KiirPaus Notifications',
importance: Importance.max,
priority: Priority.high,
showWhen: false);
const NotificationDetails platformChannelSpecifics =
NotificationDetails(android: androidPlatformChannelSpecifics);
await flutterLocalNotificationsPlugin.show(
0, 'KiirPaus', message, platformChannelSpecifics);
}

void _applySelectedTimes() {
// Kui taimer ei jookse, uuendame kohe ekraanil aega
if (!_isRunning) {
setState(() {
_mode = Mode.study;
_remainingSeconds = _studyMinutes * 60;
});
}
}

void _start() {
if (_isRunning) return;

setState(() => _isRunning = true);

_timer = Timer.periodic(const Duration(seconds: 1), (_) {
if (!mounted) return;

if (_remainingSeconds > 0) {
setState(() => _remainingSeconds--);
return;
}

// Kui aeg sai otsa: vaheta režiimi
if (_mode == Mode.study) {
// lõpetas õppimise sessiooni
setState(() {
_sessionsToday++;
_mode = Mode.breakTime;
_remainingSeconds = _breakMinutes * 60;
});
Vibration.vibrate();
_showNotification('Õppimise aeg läbi! Alusta pausi.');
} else {
// lõpetas pausi, tagasi õppimisele
setState(() {
_mode = Mode.study;
_remainingSeconds = _studyMinutes * 60;
});
Vibration.vibrate();
_showNotification('Pausi aeg läbi! Alusta õppimist.');
}
});
}

void _pause() {
if (!_isRunning) return;
_timer?.cancel();
_timer = null;
setState(() => _isRunning = false);
}

void _reset() {
_timer?.cancel();
_timer = null;
setState(() {
_isRunning = false;
_mode = Mode.study;
_remainingSeconds = _studyMinutes * 60;
});
}

String _formatTime(int totalSeconds) {
final int m = totalSeconds ~/ 60;
final int s = totalSeconds % 60;
final String mm = m.toString().padLeft(2, '0');
final String ss = s.toString().padLeft(2, '0');
return '$mm:$ss';
}

@override
Widget build(BuildContext context) {
final bool isStudy = _mode == Mode.study;

return Scaffold(
appBar: AppBar(
title: const Text('KiirPaus – Õppimise taimer'),
centerTitle: true,
),
body: SafeArea(
child: Padding(
padding: const EdgeInsets.all(16),
child: Column(
children: [
// Timer card
Container(
width: double.infinity,
padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
decoration: BoxDecoration(
color: Colors.grey.shade900,
borderRadius: BorderRadius.circular(20),
boxShadow: [
BoxShadow(
color: Colors.black.withValues(alpha: 0.18),
blurRadius: 18,
offset: const Offset(0, 10),
),
],
),
child: Column(
children: [
Text(
_formatTime(_remainingSeconds),
style: const TextStyle(
fontSize: 64,
fontWeight: FontWeight.w700,
color: Colors.white,
letterSpacing: 1.5,
),
),
const SizedBox(height: 10),
Text(
isStudy ? 'Õppimine' : 'Paus',
style: TextStyle(
fontSize: 20,
fontWeight: FontWeight.w600,
color: Colors.white.withValues(alpha: 0.75),
),
),
],
),
),

const SizedBox(height: 22),

// Dropdowns row
Row(
children: [
Expanded(
child: _LabeledDropdown(
label: 'Õppimise aeg (min)',
value: _studyMinutes,
items: _studyOptions,
enabled: !_isRunning,
onChanged: (v) {
setState(() => _studyMinutes = v);
_applySelectedTimes();
},
),
),
const SizedBox(width: 12),
Expanded(
child: _LabeledDropdown(
label: 'Pausi aeg (min)',
value: _breakMinutes,
items: _breakOptions,
enabled: !_isRunning,
onChanged: (v) {
setState(() => _breakMinutes = v);
_applySelectedTimes();
},
),
),
],
),

const SizedBox(height: 20),

// Start button
SizedBox(
width: double.infinity,
height: 56,
child: FilledButton(
onPressed: _isRunning ? null : _start,
child: const Text(
'START',
style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
),
),
),

const SizedBox(height: 14),

// Pause + Reset
Row(
children: [
Expanded(
child: SizedBox(
height: 52,
child: OutlinedButton(
onPressed: _isRunning ? _pause : null,
child: const Text(
'Paus',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
),
),
),
),
const SizedBox(width: 12),
Expanded(
child: SizedBox(
height: 52,
child: OutlinedButton(
onPressed: _reset,
style: OutlinedButton.styleFrom(
foregroundColor: Colors.red,
side: const BorderSide(color: Colors.red),
),
child: const Text(
'Reset',
style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
),
),
),
),
],
),

const Spacer(),

Divider(color: Colors.grey.shade300),
const SizedBox(height: 8),
Text(
'Sessioone täna: $_sessionsToday',
style: TextStyle(
fontSize: 18,
fontWeight: FontWeight.w600,
color: Colors.grey.shade800,
),
),
const SizedBox(height: 8),
],
),
),
),
);
}
}

class _LabeledDropdown extends StatelessWidget {
final String label;
final int value;
final List<int> items;
final bool enabled;
final ValueChanged<int> onChanged;

const _LabeledDropdown({
required this.label,
required this.value,
required this.items,
required this.enabled,
required this.onChanged,
});

@override
Widget build(BuildContext context) {
return Column(
crossAxisAlignment: CrossAxisAlignment.start,
children: [
Text(label, style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w600)),
const SizedBox(height: 8),
InputDecorator(
decoration: InputDecoration(
filled: true,
fillColor: enabled ? Colors.white : Colors.grey.shade100,
border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
),
child: DropdownButtonHideUnderline(
child: DropdownButton<int>(
value: value,
isExpanded: true,
onChanged: enabled ? (v) => onChanged(v!) : null,
items: items
.map((m) => DropdownMenuItem<int>(
value: m,
child: Text('$m'),
))
.toList(),
),
),
),
],
);
}
}
// main.dart // A simple Flutter app: Personal Journal + Day Scheduler // - Daily journal entries // - Daily task planner // - Local encrypted storage (AES) // NOTE: This is a minimal but complete foundation app.

import 'dart:convert'; import 'package:flutter/material.dart'; import 'package:flutter_secure_storage/flutter_secure_storage.dart'; import 'package:encrypt/encrypt.dart' as enc;

void main() { runApp(const JournalApp()); }

class JournalApp extends StatelessWidget { const JournalApp({super.key});

@override Widget build(BuildContext context) { return MaterialApp( title: 'Encrypted Journal & Scheduler', theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.indigo), home: const HomePage(), ); } }

class HomePage extends StatefulWidget { const HomePage({super.key});

@override State<HomePage> createState() => _HomePageState(); }

class _HomePageState extends State<HomePage> { final storage = const FlutterSecureStorage(); final journalController = TextEditingController(); final taskController = TextEditingController();

List<String> tasks = []; late enc.Encrypter encrypter; late enc.IV iv;

String get todayKey => DateTime.now().toIso8601String().substring(0, 10);

@override void initState() { super.initState(); _initEncryption(); }

Future<void> _initEncryption() async { String? keyString = await storage.read(key: 'secret_key'); if (keyString == null) { final key = enc.Key.fromSecureRandom(32); keyString = base64Encode(key.bytes); await storage.write(key: 'secret_key', value: keyString); } final key = enc.Key(base64Decode(keyString)); iv = enc.IV.fromLength(16); encrypter = enc.Encrypter(enc.AES(key)); await _loadData(); }

Future<void> _loadData() async { final encrypted = await storage.read(key: todayKey); if (encrypted != null) { final decrypted = encrypter.decrypt64(encrypted, iv: iv); final data = jsonDecode(decrypted); setState(() { journalController.text = data['journal'] ?? ''; tasks = List<String>.from(data['tasks'] ?? []); }); } }

Future<void> _saveData() async { final data = { 'journal': journalController.text, 'tasks': tasks, }; final encrypted = encrypter.encrypt(jsonEncode(data), iv: iv); await storage.write(key: todayKey, value: encrypted.base64); }

@override Widget build(BuildContext context) { return Scaffold( appBar: AppBar(title: const Text('Daily Journal & Planner')), body: Padding( padding: const EdgeInsets.all(16), child: ListView( children: [ Text('Journal (${todayKey})', style: Theme.of(context).textTheme.titleLarge), const SizedBox(height: 8), TextField( controller: journalController, maxLines: 6, decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Write your thoughts...'), onChanged: (_) => _saveData(), ), const SizedBox(height: 24), Text('Tasks', style: Theme.of(context).textTheme.titleLarge), Row( children: [ Expanded( child: TextField( controller: taskController, decoration: const InputDecoration(hintText: 'New task'), ), ), IconButton( icon: const Icon(Icons.add), onPressed: () { if (taskController.text.isNotEmpty) { setState(() { tasks.add(taskController.text); taskController.clear(); }); saveData(); } }, ) ], ), ...tasks.asMap().entries.map((e) => CheckboxListTile( title: Text(e.value), value: false, onChanged: () { setState(() { tasks.removeAt(e.key); }); _saveData(); }, )) ], ), ), ); } }

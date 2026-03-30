import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/daily_log.dart';

/// Stores daily logs locally using SharedPreferences.
class LogService {
  static const _key = 'daily_logs';

  Future<List<DailyLog>> fetchLogs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_key) ?? [];
    return raw
        .map((e) => DailyLog.fromJson(json.decode(e) as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveLog(DailyLog log) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getStringList(_key) ?? [];
    existing.add(json.encode(log.toJson()));
    await prefs.setStringList(_key, existing);
  }
}

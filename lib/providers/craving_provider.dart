import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/craving_entry.dart';
import '../services/craving_service.dart';

class CravingNotifier extends StateNotifier<List<CravingEntry>> {
  final CravingService _service;

  CravingNotifier(this._service) : super([]) {
    _load();
  }

  Future<void> _load() async {
    state = await _service.fetchEntries();
  }

  Future<void> addEntry(CravingEntry entry) async {
    await _service.addEntry(entry);
    state = [...state, entry];
  }
}

final cravingProvider =
    StateNotifierProvider<CravingNotifier, List<CravingEntry>>(
      (ref) => CravingNotifier(CravingService()),
    );

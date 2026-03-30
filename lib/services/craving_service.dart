import '../models/craving_entry.dart';

/// Handles storage and retrieval of craving entries.
class CravingService {
  final List<CravingEntry> _entries = [];

  Future<List<CravingEntry>> fetchEntries() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _entries;
  }

  Future<void> addEntry(CravingEntry entry) async {
    _entries.add(entry);
  }
}

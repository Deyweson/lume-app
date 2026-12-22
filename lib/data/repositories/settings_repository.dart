import 'dart:convert';

import '../database/database.dart';

/// Pasta onde o app busca livros.
class LibraryFolder {
  const LibraryFolder({required this.uri, required this.name});

  final String uri;
  final String name;
}

/// Lembrete diário da meta de leitura. Dias de 0 (domingo) a 6 (sábado).
class ReminderSettings {
  const ReminderSettings({
    this.enabled = false,
    this.hour = 20,
    this.minute = 0,
    this.days = const {0, 1, 2, 3, 4, 5, 6},
  });

  final bool enabled;
  final int hour;
  final int minute;
  final Set<int> days;

  String get timeLabel => '${hour.toString().padLeft(2, '0')}h${minute.toString().padLeft(2, '0')}';

  static ReminderSettings from(Map<String, String> values) {
    final time = (values['reminderTime'] ?? '20:00').split(':');
    final days = values['reminderDays'];
    return ReminderSettings(
      enabled: values['reminderEnabled'] == '1',
      hour: (int.tryParse(time.first) ?? 20).clamp(0, 23),
      minute: (int.tryParse(time.last) ?? 0).clamp(0, 59),
      days: days == null ? const {0, 1, 2, 3, 4, 5, 6} : {for (final c in days.split('')) ?int.tryParse(c)},
    );
  }
}

class SettingsRepository {
  SettingsRepository(this._db);

  static const defaultDailyMinutes = 30;
  static const defaultAnnualBooks = 12;

  final AppDatabase _db;

  Stream<Map<String, String>> watch() =>
      _db.select(_db.settings).watch().map((rows) => {for (final row in rows) row.key: row.value});

  Future<String?> get(String key) async =>
      (await (_db.select(_db.settings)..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> set(String key, String value) =>
      _db.into(_db.settings).insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

  /// Pastas da biblioteca, na ordem em que foram adicionadas. Lê também a pasta
  /// única das versões antigas (`folderUri`/`folderName`) enquanto `folders` não existe.
  static List<LibraryFolder> foldersFrom(Map<String, String> values) {
    final raw = values['folders'];
    if (raw != null) {
      return [
        for (final item in jsonDecode(raw) as List)
          LibraryFolder(uri: (item as Map)['uri'] as String, name: item['name'] as String),
      ];
    }
    final uri = values['folderUri'];
    if (uri == null || uri.isEmpty) return const [];
    return [LibraryFolder(uri: uri, name: values['folderName'] ?? uri)];
  }

  Future<List<LibraryFolder>> folders() async {
    final rows = await _db.select(_db.settings).get();
    return foldersFrom({for (final row in rows) row.key: row.value});
  }

  Future<void> _saveFolders(List<LibraryFolder> folders) => set(
    'folders',
    jsonEncode([
      for (final f in folders) {'uri': f.uri, 'name': f.name},
    ]),
  );

  Future<void> addFolder(String uri, String name) async {
    final current = await folders();
    if (current.any((f) => f.uri == uri)) return;
    await _saveFolders([...current, LibraryFolder(uri: uri, name: name)]);
  }

  Future<void> removeFolder(String uri) async => _saveFolders([
    for (final f in await folders())
      if (f.uri != uri) f,
  ]);

  /// As três chaves mudam juntas, com um aviso só para quem observa.
  Future<void> setReminder(ReminderSettings value) => _db.transaction(() async {
    await set('reminderEnabled', value.enabled ? '1' : '0');
    await set('reminderTime', '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}');
    await set('reminderDays', (value.days.toList()..sort()).join());
  });

  Future<void> setDailyMinutes(int minutes) => set('dailyMinutes', '${minutes.clamp(5, 600)}');

  Future<void> setAnnualBooks(int books) => set('annualBooks', '${books.clamp(1, 500)}');
}

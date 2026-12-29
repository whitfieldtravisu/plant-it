import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path_provider/path_provider.dart';
import 'package:plant_it/database/database.dart';

class LocalBackupService {
  final AppDatabase db;

  LocalBackupService({required this.db});

  Future<Directory> _resolveBackupDir() async {
    // 优先使用手机公共「下载/PlantItBackup」目录，方便电脑直连或文件管理直接查看
    final Directory publicDownload =
        Directory('/storage/emulated/0/Download/PlantItBackup');
    try {
      if (!await publicDownload.exists()) {
        await publicDownload.create(recursive: true);
      }
      final File probe = File('${publicDownload.path}/.probe');
      await probe.writeAsString('ok');
      await probe.delete();
      return publicDownload;
    } catch (_) {
      final Directory? extDir = await getExternalStorageDirectory();
      final Directory base = extDir ?? await getApplicationDocumentsDirectory();
      final Directory fallback = Directory('${base.path}/PlantItBackup');
      if (!await fallback.exists()) {
        await fallback.create(recursive: true);
      }
      return fallback;
    }
  }

  Future<String> exportBackup() async {
    final Directory dir = await _resolveBackupDir();
    final DateTime now = DateTime.now();
    String two(int n) => n.toString().padLeft(2, '0');
    final String stamp =
        '${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}${two(now.second)}';
    final File outFile = File('${dir.path}/plant_it_backup_$stamp.json');

    final eventTypesList = await db.select(db.eventTypes).get();
    final speciesList = await db.select(db.species).get();
    final speciesCareList = await db.select(db.speciesCare).get();
    final speciesSynonymsList = await db.select(db.speciesSynonyms).get();
    final plantsList = await db.select(db.plants).get();
    final eventsList = await db.select(db.events).get();
    final remindersList = await db.select(db.reminders).get();
    final settingsList = await db.select(db.userSettings).get();

    final Map<String, dynamic> payload = {
      'backupVersion': 1,
      'exportedAt': now.toIso8601String(),
      'eventTypes': eventTypesList
          .map((e) => {
                'id': e.id,
                'name': e.name,
                'description': e.description,
                'icon': e.icon,
                'color': e.color,
                'createdAt': e.createdAt?.toIso8601String(),
              })
          .toList(),
      'species': speciesList
          .map((s) => {
                'id': s.id,
                'scientificName': s.scientificName,
                'family': s.family,
                'genus': s.genus,
                'species': s.species,
                'author': s.author,
                'dataSource': s.dataSource.name,
                'externalId': s.externalId,
                'year': s.year,
                'bibliography': s.bibliography,
              })
          .toList(),
      'speciesCare': speciesCareList
          .map((c) => {
                'species': c.species,
                'light': c.light,
                'humidity': c.humidity,
                'tempMin': c.tempMin,
                'tempMax': c.tempMax,
                'phMin': c.phMin,
                'phMax': c.phMax,
              })
          .toList(),
      'speciesSynonyms': speciesSynonymsList
          .map((syn) => {
                'id': syn.id,
                'species': syn.species,
                'synonym': syn.synonym,
              })
          .toList(),
      'plants': plantsList
          .map((p) => {
                'id': p.id,
                'name': p.name,
                'startDate': p.startDate?.toIso8601String(),
                'note': p.note,
                'location': p.location,
                'price': p.price,
                'seller': p.seller,
                'createdAt': p.createdAt?.toIso8601String(),
                'species': p.species,
                'avatarMode': p.avatarMode.name,
              })
          .toList(),
      'events': eventsList
          .map((ev) => {
                'id': ev.id,
                'type': ev.type,
                'plant': ev.plant,
                'note': ev.note,
                'date': ev.date.toIso8601String(),
              })
          .toList(),
      'reminders': remindersList
          .map((r) => {
                'id': r.id,
                'type': r.type,
                'plant': r.plant,
                'startDate': r.startDate.toIso8601String(),
                'endDate': r.endDate?.toIso8601String(),
                'frequencyUnit': r.frequencyUnit.name,
                'frequencyQuantity': r.frequencyQuantity,
                'repeatAfterUnit': r.repeatAfterUnit.name,
                'repeatAfterQuantity': r.repeatAfterQuantity,
                'lastNotified': r.lastNotified?.toIso8601String(),
                'enabled': r.enabled,
              })
          .toList(),
      'userSettings': settingsList
          .map((u) => {
                'key': u.key,
                'value': u.value,
              })
          .toList(),
    };

    const encoder = JsonEncoder.withIndent('  ');
    await outFile.writeAsString(encoder.convert(payload), flush: true);
    return outFile.path;
  }

  Future<List<File>> listBackups() async {
    final List<File> results = [];
    final List<Directory> candidates = [
      Directory('/storage/emulated/0/Download/PlantItBackup'),
    ];
    final Directory? extDir = await getExternalStorageDirectory();
    if (extDir != null) {
      candidates.add(Directory('${extDir.path}/PlantItBackup'));
    }
    final Directory docDir = await getApplicationDocumentsDirectory();
    candidates.add(Directory('${docDir.path}/PlantItBackup'));

    final Set<String> seenPaths = {};
    for (final Directory dir in candidates) {
      try {
        if (!await dir.exists()) continue;
        await for (final entity in dir.list()) {
          if (entity is File &&
              entity.path.endsWith('.json') &&
              seenPaths.add(entity.path)) {
            results.add(entity);
          }
        }
      } catch (_) {}
    }

    results.sort((a, b) => b.path.compareTo(a.path));
    return results;
  }

  Future<int> restoreBackup(File file) async {
    final String raw = await file.readAsString();
    final Map<String, dynamic> data = jsonDecode(raw) as Map<String, dynamic>;

    await db.transaction(() async {
      await db.delete(db.reminders).go();
      await db.delete(db.events).go();
      await db.delete(db.speciesSynonyms).go();
      await db.delete(db.speciesCare).go();
      await db.delete(db.plants).go();
      await db.delete(db.species).go();
      await db.delete(db.eventTypes).go();

      for (final item in (data['eventTypes'] as List<dynamic>? ?? [])) {
        final m = item as Map<String, dynamic>;
        await db.into(db.eventTypes).insertOnConflictUpdate(
              EventTypesCompanion.insert(
                id: Value(m['id'] as int),
                name: m['name'] as String,
                description: Value(m['description'] as String?),
                icon: m['icon'] as String,
                color: m['color'] as String,
                createdAt: Value(m['createdAt'] != null
                    ? DateTime.parse(m['createdAt'] as String)
                    : null),
              ),
            );
      }

      for (final item in (data['species'] as List<dynamic>? ?? [])) {
        final m = item as Map<String, dynamic>;
        await db.into(db.species).insertOnConflictUpdate(
              SpeciesCompanion.insert(
                id: Value(m['id'] as int),
                scientificName: m['scientificName'] as String,
                family: Value(m['family'] as String?),
                genus: Value(m['genus'] as String?),
                species: m['species'] as String,
                author: Value(m['author'] as String?),
                dataSource: Value(SpeciesDataSource.values.firstWhere(
                  (e) => e.name == m['dataSource'],
                  orElse: () => SpeciesDataSource.custom,
                )),
                externalId: Value(m['externalId'] as String?),
                year: Value(m['year'] as int?),
                bibliography: Value(m['bibliography'] as String?),
              ),
            );
      }

      for (final item in (data['speciesCare'] as List<dynamic>? ?? [])) {
        final m = item as Map<String, dynamic>;
        await db.into(db.speciesCare).insertOnConflictUpdate(
              SpeciesCareCompanion(
                species: Value(m['species'] as int),
                light: Value(m['light'] as int?),
                humidity: Value(m['humidity'] as int?),
                tempMin: Value(m['tempMin'] as int?),
                tempMax: Value(m['tempMax'] as int?),
                phMin: Value(m['phMin'] as int?),
                phMax: Value(m['phMax'] as int?),
              ),
            );
      }

      for (final item in (data['speciesSynonyms'] as List<dynamic>? ?? [])) {
        final m = item as Map<String, dynamic>;
        await db.into(db.speciesSynonyms).insertOnConflictUpdate(
              SpeciesSynonymsCompanion(
                id: Value(m['id'] as int),
                species: Value(m['species'] as int),
                synonym: Value(m['synonym'] as String),
              ),
            );
      }

      for (final item in (data['plants'] as List<dynamic>? ?? [])) {
        final m = item as Map<String, dynamic>;
        await db.into(db.plants).insertOnConflictUpdate(
              PlantsCompanion.insert(
                id: Value(m['id'] as int),
                name: m['name'] as String,
                startDate: Value(m['startDate'] != null
                    ? DateTime.parse(m['startDate'] as String)
                    : null),
                note: Value(m['note'] as String?),
                location: Value(m['location'] as String?),
                price: Value((m['price'] as num?)?.toDouble()),
                seller: Value(m['seller'] as String?),
                createdAt: Value(m['createdAt'] != null
                    ? DateTime.parse(m['createdAt'] as String)
                    : null),
                species: m['species'] as int,
                avatarMode: Value(AvatarMode.values.firstWhere(
                  (e) => e.name == m['avatarMode'],
                  orElse: () => AvatarMode.none,
                )),
              ),
            );
      }

      for (final item in (data['events'] as List<dynamic>? ?? [])) {
        final m = item as Map<String, dynamic>;
        await db.into(db.events).insertOnConflictUpdate(
              EventsCompanion.insert(
                id: Value(m['id'] as int),
                type: m['type'] as int,
                plant: m['plant'] as int,
                note: Value(m['note'] as String?),
                date: DateTime.parse(m['date'] as String),
              ),
            );
      }

      for (final item in (data['reminders'] as List<dynamic>? ?? [])) {
        final m = item as Map<String, dynamic>;
        await db.into(db.reminders).insertOnConflictUpdate(
              RemindersCompanion.insert(
                id: Value(m['id'] as int),
                type: m['type'] as int,
                plant: m['plant'] as int,
                startDate: DateTime.parse(m['startDate'] as String),
                endDate: Value(m['endDate'] != null
                    ? DateTime.parse(m['endDate'] as String)
                    : null),
                frequencyUnit: FrequencyUnit.values.firstWhere(
                  (e) => e.name == m['frequencyUnit'],
                  orElse: () => FrequencyUnit.days,
                ),
                frequencyQuantity: m['frequencyQuantity'] as int,
                repeatAfterUnit: FrequencyUnit.values.firstWhere(
                  (e) => e.name == m['repeatAfterUnit'],
                  orElse: () => FrequencyUnit.days,
                ),
                repeatAfterQuantity: m['repeatAfterQuantity'] as int,
                lastNotified: Value(m['lastNotified'] != null
                    ? DateTime.parse(m['lastNotified'] as String)
                    : null),
                enabled: Value(m['enabled'] as bool? ?? true),
              ),
            );
      }

      for (final item in (data['userSettings'] as List<dynamic>? ?? [])) {
        final m = item as Map<String, dynamic>;
        await db.into(db.userSettings).insertOnConflictUpdate(
              UserSettingsCompanion(
                key: Value(m['key'] as String),
                value: Value(m['value'] as String),
              ),
            );
      }
    });

    await db.ensurePresetSpeciesImages();
    return (data['plants'] as List<dynamic>? ?? []).length;
  }
}

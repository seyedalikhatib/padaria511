import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_provider.dart';

const String kWeatherNormal = 'normal';
const String kWeatherChuva = 'chuva';
const String kWeatherTempestade = 'tempestade';
const String kWeatherCalorIntenso = 'calor_intenso';
const String kWeatherFerias = 'ferias';

const Map<String, String> kWeatherLabels = {
  kWeatherNormal: 'Normal',
  kWeatherChuva: 'Chuva',
  kWeatherTempestade: 'Tempestade',
  kWeatherCalorIntenso: 'Calor Intenso',
  kWeatherFerias: 'Férias',
};

const List<String> kAnomalyReasons = [
  'Equipamento essencial quebrado',
  'Falta de energia',
  'Outro',
];

final dailyContextServiceProvider = Provider<DailyContextService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return DailyContextService(db);
});

/// Stream de todos os contextos diários (usado em Análises e Planejador)
final allDailyContextsStreamProvider = StreamProvider<List<DailyContext>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.dailyContexts)
    ..orderBy([(t) => OrderingTerm.desc(t.dateIso)]);
  return query.watch();
});

/// Stream do contexto de uma data específica (YYYY-MM-DD)
final dailyContextByDateProvider = StreamProvider.family<DailyContext?, String>((ref, dateIso) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.dailyContexts)..where((t) => t.id.equals(dateIso));
  return query.watchSingleOrNull();
});

class DailyContextService {
  final AppDatabase db;

  DailyContextService(this.db);

  Future<DailyContext> _loadOrDefault(String dateIso) async {
    final existing =
        await (db.select(db.dailyContexts)..where((t) => t.id.equals(dateIso))).getSingleOrNull();
    if (existing != null) return existing;
    return DailyContext(
      id: dateIso,
      dateIso: dateIso,
      weather: kWeatherNormal,
      eveningSupervisorDiscount: false,
      isChurchEvent: false,
      isAnomaly: false,
      anomalyReason: null,
      labNote: null,
      updatedAt: DateTime.now(),
    );
  }

  Future<void> saveContext({
    required String dateIso,
    String? weather,
    bool? eveningDiscount,
    bool? isChurchEvent,
    bool? isAnomaly,
    String? anomalyReason,
    bool clearAnomalyReason = false,
    String? labNote,
    bool updateLabNote = false,
  }) async {
    final prev = await _loadOrDefault(dateIso);
    final nextAnomaly = isAnomaly ?? prev.isAnomaly;
    final nextReason = !nextAnomaly || clearAnomalyReason
        ? null
        : (anomalyReason ?? prev.anomalyReason);
    final nextNote = updateLabNote
        ? ((labNote == null || labNote.trim().isEmpty) ? null : labNote.trim())
        : prev.labNote;

    await db.into(db.dailyContexts).insertOnConflictUpdate(
          DailyContextsCompanion.insert(
            id: dateIso,
            dateIso: dateIso,
            weather: Value(weather ?? prev.weather),
            eveningSupervisorDiscount: Value(eveningDiscount ?? prev.eveningSupervisorDiscount),
            isChurchEvent: Value(isChurchEvent ?? prev.isChurchEvent),
            isAnomaly: Value(nextAnomaly),
            anomalyReason: Value(nextReason),
            labNote: Value(nextNote),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }
}
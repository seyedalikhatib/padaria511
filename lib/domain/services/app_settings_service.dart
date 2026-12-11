import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_provider.dart';
import 'notification_service.dart';

typedef AppSettingsMap = Map<String, String>;

const String kSettingWeekdayGuardrail = 'weekday_guardrail_enabled';
const String kSettingWeeklyAuditWeekday = 'weekly_audit_weekday'; // 1=Seg .. 7=Dom
const String kSettingWeeklyAuditHour = 'weekly_audit_hour'; // 0..23
const String kSettingLastAuditDate = 'last_inventory_audit_date'; // YYYY-MM-DD

const Map<int, String> kWeekdayNames = {
  1: 'Segunda-feira',
  2: 'Terça-feira',
  3: 'Quarta-feira',
  4: 'Quinta-feira',
  5: 'Sexta-feira',
  6: 'Sábado',
  7: 'Domingo',
};

final appSettingsServiceProvider = Provider<AppSettingsService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return AppSettingsService(db);
});

/// Mapa reativo de todas as configurações salvas
final appSettingsMapProvider = StreamProvider<AppSettingsMap>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return db.select(db.appSettings).watch().map((rows) => {for (final r in rows) r.key: r.value});
});

/// Feature flag com rollback instantâneo para o Aviso Silencioso de Dia da Semana na Fornada
final weekdayGuardrailEnabledProvider = Provider<bool>((ref) {
  final map = ref.watch(appSettingsMapProvider).valueOrNull ?? const {};
  final raw = map[kSettingWeekdayGuardrail];
  if (raw == null) return true; // Ativo por padrão para teste; desativável em 1 toque
  return raw.toLowerCase() == 'true';
});

/// Dia da semana (1..7) e hora (0..23) do lembrete semanal de Conferência de Inventário
final weeklyAuditScheduleProvider = Provider<({int weekday, int hour})>((ref) {
  final map = ref.watch(appSettingsMapProvider).valueOrNull ?? const {};
  final weekday = int.tryParse(map[kSettingWeeklyAuditWeekday] ?? '') ?? DateTime.monday;
  final hour = int.tryParse(map[kSettingWeeklyAuditHour] ?? '') ?? 9;
  return (weekday: weekday.clamp(1, 7), hour: hour.clamp(5, 21));
});

/// Última data (YYYY-MM-DD) em que a Conferência Semanal foi concluída
final lastInventoryAuditDateProvider = Provider<String?>((ref) {
  final map = ref.watch(appSettingsMapProvider).valueOrNull ?? const {};
  final raw = map[kSettingLastAuditDate];
  return (raw == null || raw.trim().isEmpty) ? null : raw.trim();
});

/// Verdadeiro se passaram 7 ou mais dias desde a última Conferência Semanal (ou se nunca foi feita)
final isWeeklyAuditOverdueProvider = Provider<bool>((ref) {
  final lastIso = ref.watch(lastInventoryAuditDateProvider);
  if (lastIso == null) return true;
  try {
    final parts = lastIso.split('-');
    final lastDt = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return today.difference(lastDt).inDays >= 7;
  } catch (_) {
    return true;
  }
});

class AppSettingsService {
  final AppDatabase db;

  AppSettingsService(this.db);

  Future<void> setValue(String key, String value) async {
    await db.into(db.appSettings).insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            key: key,
            value: value,
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  Future<void> setWeekdayGuardrailEnabled(bool enabled) {
    return setValue(kSettingWeekdayGuardrail, enabled ? 'true' : 'false');
  }

  Future<void> setWeeklyAuditSchedule({required int weekday, required int hour}) async {
    await setValue(kSettingWeeklyAuditWeekday, '${weekday.clamp(1, 7)}');
    await setValue(kSettingWeeklyAuditHour, '${hour.clamp(5, 21)}');
    await NotificationService.instance.rescheduleAll(db);
  }

  Future<void> markWeeklyAuditCompleted({String? dateIso}) async {
    final iso = dateIso ?? DateFormat('yyyy-MM-dd').format(DateTime.now());
    await setValue(kSettingLastAuditDate, iso);
    await NotificationService.instance.rescheduleAll(db);
  }
}
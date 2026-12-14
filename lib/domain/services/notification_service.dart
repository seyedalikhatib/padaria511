import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../../data/database/app_database.dart';
import 'industrial_bread_service.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const String _industrialChannelId = 'padaria511_industrial_dv';
  static const String _cleaningChannelId = 'padaria511_cleaning_pop14';
  static const String _inventoryAuditChannelId = 'padaria511_inventory_weekly';

  // Faixas fixas de IDs para cancelar e reagendar sem duplicatas
  static const int _industrialBaseId = 511060; // 511060..511066 (06:00 próximos 7 dias)
  static const int _cleaningBaseId = 511110; // 511110..511116 (11:00 próximos 7 dias)
  static const int _inventoryAuditBaseId = 511190; // 511190..511191 (próximas 2 semanas)
  static const int _scheduleHorizonDays = 7;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initAndReschedule(AppDatabase db) async {
    if (!Platform.isAndroid) return;
    await _ensureInitialized();
    await rescheduleAll(db);
  }

  Future<void> _ensureInitialized() async {
    if (_initialized || !Platform.isAndroid) return;

    try {
      tz_data.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
    } catch (_) {}

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(initSettings);

    final androidPlugin =
        _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();

    _initialized = true;
  }

  Future<void> _scheduleSafe({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime when,
    required NotificationDetails details,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        when,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } catch (_) {
      try {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          when,
          details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      } catch (e) {
        debugPrint('Padaria511 Notification schedule skipped ($id):$e');
      }
    }
  }

  DateTime _parseIso(String iso) {
    final parts = iso.split('-');
    return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
  }

  /// Reagenda todos os alarmes Android (v3.0.0):
  /// 1) 06:00 — Pães Industriais: Vencidos (48h), Críticos (≤1d) e Urgentes (≤3d sem etiqueta)
  /// 2) 11:00 — Tarefas diárias de Limpeza POP-14 pendentes
  /// 3) Semanal (padrão Seg 09:00) — Conferência Semanal de Inventário
  Future<void> rescheduleAll(AppDatabase db) async {
    if (!Platform.isAndroid) return;
    await _ensureInitialized();

    for (int i = 0; i < _scheduleHorizonDays; i++) {
      await _plugin.cancel(_industrialBaseId + i);
      await _plugin.cancel(_cleaningBaseId + i);
    }
    for (int w = 0; w < 2; w++) {
      await _plugin.cancel(_inventoryAuditBaseId + w);
    }

    final now = tz.TZDateTime.now(tz.local);
    final todayDate = DateTime(now.year, now.month, now.day);
    final isoFmt = DateFormat('yyyy-MM-dd');

    // -------------------------------------------------------------------------
    // 1. ALARME 06:00 — Pães Industriais: Vencidos (48h) + Crítico (≤1d) + Urgente (≤3d)
    // -------------------------------------------------------------------------
    final allIndustrial = await db.select(db.industrialBreads).get();
    final activeIndustrial = allIndustrial
        .where((b) => !isIndustrialBatchClosed(b.status) && b.quantity > 0)
        .toList();

    for (int i = 0; i < _scheduleHorizonDays; i++) {
      final targetDay = todayDate.add(Duration(days: i));
      final fireTime = tz.TZDateTime(tz.local, targetDay.year, targetDay.month, targetDay.day, 6, 0);
      if (!fireTime.isAfter(now)) continue;

      final expiredOnDay = <IndustrialBread>[];
      final critical1dOnDay = <IndustrialBread>[];
      final urgent3dOnDay = <IndustrialBread>[];

      for (final b in activeIndustrial) {
        final stage = classifyIndustrialWarning(b, now: targetDay);
        if (stage == IndustrialWarningStage.vencidoAguardando) {
          expiredOnDay.add(b);
        } else if (stage == IndustrialWarningStage.critico1d) {
          critical1dOnDay.add(b);
        } else if (stage == IndustrialWarningStage.urgente3d &&
            b.status != kIndustrialStatusEtiquetado) {
          urgent3dOnDay.add(b);
        }
      }

      if (expiredOnDay.isEmpty && critical1dOnDay.isEmpty && urgent3dOnDay.isEmpty) continue;

      final parts = <String>[];
      if (expiredOnDay.isNotEmpty) {
        final expUnits = expiredOnDay.fold<int>(0, (s, b) => s + b.quantity);
        final names = expiredOnDay.take(2).map((b) => b.name).join(', ');
        final extra = expiredOnDay.length > 2 ? ' +${expiredOnDay.length - 2}' : '';
        parts.add('Vencidos (${expiredOnDay.length} lote(s),$expUnits un.): $names$extra — baixar em 48h.');
      }
      if (critical1dOnDay.isNotEmpty) {
        final critUnits = critical1dOnDay.fold<int>(0, (s, b) => s + b.quantity);
        final names = critical1dOnDay.take(2).map((b) => b.name).join(', ');
        final extra = critical1dOnDay.length > 2 ? ' +${critical1dOnDay.length - 2}' : '';
        parts.add('Crítico ≤1d (${critical1dOnDay.length} lote(s),$critUnits un.): $names$extra.');
      }
      if (urgent3dOnDay.isNotEmpty) {
        final urgUnits = urgent3dOnDay.fold<int>(0, (s, b) => s + b.quantity);
        final names = urgent3dOnDay.take(2).map((b) => b.name).join(', ');
        final extra = urgent3dOnDay.length > 2 ? ' +${urgent3dOnDay.length - 2}' : '';
        parts.add('Etiquetar ≤3d (${urgent3dOnDay.length} lote(s),$urgUnits un.): $names$extra.');
      }

      final body = parts.join(' ');
      final title = expiredOnDay.isNotEmpty
          ? 'Padaria 511 • Industriais Vencidos (Baixa 48h)'
          : critical1dOnDay.isNotEmpty
              ? 'Padaria 511 • Industriais Crítico (≤1d)'
              : 'Padaria 511 • Industriais: Etiquetar Desconto (≤3d)';

      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          _industrialChannelId,
          'Pães Industriais — DV & Desconto (06:00)',
          channelDescription:
              'Aviso às 06:00 para pães industriais vencidos (48h), críticos (≤1d) ou urgentes (≤3d).',
          importance: Importance.high,
          priority: Priority.high,
          styleInformation: BigTextStyleInformation(body),
        ),
      );

      await _scheduleSafe(
        id: _industrialBaseId + i,
        title: title,
        body: body,
        when: fireTime,
        details: details,
      );
    }

    // -------------------------------------------------------------------------
    // 2. ALARME 11:00 — Tarefas de Limpeza POP-14 ainda não concluídas
    // -------------------------------------------------------------------------
    final allTasks = await db.select(db.cleaningTasks).get();
    final dailyTasks = allTasks.where((t) => t.isActive && t.frequency == 'diaria').toList();
    if (dailyTasks.isNotEmpty) {
      final allLogs = await db.select(db.cleaningLogs).get();

      for (int i = 0; i < _scheduleHorizonDays; i++) {
        final targetDay = todayDate.add(Duration(days: i));
        final fireTime = tz.TZDateTime(tz.local, targetDay.year, targetDay.month, targetDay.day, 11, 0);
        if (!fireTime.isAfter(now)) continue;

        final targetIso = isoFmt.format(targetDay);
        final pendingDaily = dailyTasks.where((task) {
          final dayLog = allLogs.where((l) => l.taskId == task.id && l.scheduledDate == targetIso);
          if (dayLog.isEmpty) return true;
          final status = dayLog.first.status;
          return status != 'concluido' && status != 'folga';
        }).toList();

        if (pendingDaily.isEmpty) continue;

        final body = i == 0
            ? '${pendingDaily.length} tarefa(s) POP-14 pendente(s) hoje: '
                '${pendingDaily.take(4).map((t) => t.equipment).join(", ")}'
                '${pendingDaily.length > 4 ? " +${pendingDaily.length - 4}" : ""}.'
            : 'Verifique e conclua as tarefas diárias de Limpeza POP-14 antes do fim do turno.';

        final details = NotificationDetails(
          android: AndroidNotificationDetails(
            _cleaningChannelId,
            'Limpeza POP-14 Pendente (11:00)',
            channelDescription: 'Lembrete às 11:00 para tarefas de limpeza ainda não concluídas.',
            importance: Importance.high,
            priority: Priority.high,
            styleInformation: BigTextStyleInformation(body),
          ),
        );

        await _scheduleSafe(
          id: _cleaningBaseId + i,
          title: 'Padaria 511 • Limpeza POP-14 Pendente',
          body: body,
          when: fireTime,
          details: details,
        );
      }
    }

    // -------------------------------------------------------------------------
    // 3. ALARME SEMANAL — Conferência Semanal de Inventário (padrão Seg 09:00)
    // -------------------------------------------------------------------------
    final settingsRows = await db.select(db.appSettings).get();
    final settingsMap = {for (final r in settingsRows) r.key: r.value};
    final auditWeekday = (int.tryParse(settingsMap['weekly_audit_weekday'] ?? '') ?? DateTime.monday).clamp(1, 7);
    final auditHour = (int.tryParse(settingsMap['weekly_audit_hour'] ?? '') ?? 9).clamp(5, 21);

    DateTime? lastAuditDate;
    final rawLastAudit = settingsMap['last_inventory_audit_date'];
    if (rawLastAudit != null && rawLastAudit.trim().isNotEmpty) {
      try {
        lastAuditDate = _parseIso(rawLastAudit.trim());
      } catch (_) {}
    }

    int daysUntilTarget = (auditWeekday - todayDate.weekday) % 7;
    if (daysUntilTarget < 0) daysUntilTarget += 7;
    var candidateDay = todayDate.add(Duration(days: daysUntilTarget));
    var candidateFire = tz.TZDateTime(tz.local, candidateDay.year, candidateDay.month, candidateDay.day, auditHour, 0);
    if (!candidateFire.isAfter(now)) {
      candidateDay = candidateDay.add(const Duration(days: 7));
      candidateFire = tz.TZDateTime(tz.local, candidateDay.year, candidateDay.month, candidateDay.day, auditHour, 0);
    }

    for (int w = 0; w < 2; w++) {
      final fireDay = candidateDay.add(Duration(days: w * 7));
      final fireTime = tz.TZDateTime(tz.local, fireDay.year, fireDay.month, fireDay.day, auditHour, 0);

      if (lastAuditDate != null && fireDay.difference(lastAuditDate).inDays < 6) {
        continue;
      }

      const body =
          'Hora da Conferência Semanal de Inventário: revise os 3 freezers e consumíveis para registrar diferenças.';
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _inventoryAuditChannelId,
          'Conferência Semanal de Inventário',
          channelDescription: 'Lembrete semanal para conferir o estoque e registrar divergências.',
          importance: Importance.high,
          priority: Priority.high,
          styleInformation: BigTextStyleInformation(body),
        ),
      );

      await _scheduleSafe(
        id: _inventoryAuditBaseId + w,
        title: 'Padaria 511 • Conferência Semanal',
        body: body,
        when: fireTime,
        details: details,
      );
    }
  }
}
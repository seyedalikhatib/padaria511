import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_provider.dart';
import 'cleaning_service.dart';
import 'industrial_bread_service.dart';
import 'inventory_service.dart';
import 'production_service.dart';

const _uuid = Uuid();

const String kAlertStatusAviso = 'aviso';
const String kAlertStatusPedido = 'pedido';
const String kAlertStatusRecebido = 'recebido'; // Auto-resolve para 'resolvido'
const String kAlertStatusResolvido = 'resolvido';

const int kConsumableFirstAlertDays = 14;
const int kProductFirstAlertDays = 10;

const Map<String, String> kAlertStatusLabels = {
  kAlertStatusAviso: 'Aviso',
  kAlertStatusPedido: 'Pedido',
  kAlertStatusRecebido: 'Recebido (Auto-resolve)',
  kAlertStatusResolvido: 'Resolvido',
};

bool isStockAlertType(String itemType) => itemType == 'product' || itemType == 'consumable';
bool isValidityAlertType(String itemType) => !isStockAlertType(itemType);

/// 4 Estágios de Alerta e Aviso (do mais grave para o inicial)
enum AlertSeverity { critico, urgente, atencao, aviso }

/// Domínio do alerta (pipelines distintos: Estoque/Pedidos vs Validades/Vencimento vs Rotina)
enum AlertDomain { inventory, expiration, routine }

extension AlertSeverityMeta on AlertSeverity {
  int get stageNumber => switch (this) {
        AlertSeverity.aviso => 1,
        AlertSeverity.atencao => 2,
        AlertSeverity.urgente => 3,
        AlertSeverity.critico => 4,
      };

  String get stageLabel => switch (this) {
        AlertSeverity.aviso => 'NÍVEL 1 • AVISO',
        AlertSeverity.atencao => 'NÍVEL 2 • ATENÇÃO',
        AlertSeverity.urgente => 'NÍVEL 3 • URGENTE',
        AlertSeverity.critico => 'NÍVEL 4 • CRÍTICO',
      };
}

AlertSeverity classifyConsumableStage(double daysRemaining) {
  if (daysRemaining <= 1.0) return AlertSeverity.critico;
  if (daysRemaining <= 4.0) return AlertSeverity.urgente;
  if (daysRemaining <= 9.0) return AlertSeverity.atencao;
  return AlertSeverity.aviso;
}

AlertSeverity classifyProductStage(double daysRemaining) {
  if (daysRemaining <= 1.0) return AlertSeverity.critico;
  if (daysRemaining <= 3.0) return AlertSeverity.urgente;
  if (daysRemaining <= 6.0) return AlertSeverity.atencao;
  return AlertSeverity.aviso;
}

/// Alerta calculado em tempo real a partir do SQLite (com categoria e estado do pipeline)
class DetectedAlert {
  final String itemId;
  final String itemType; // product, consumable, post_open, industrial, oil_wash
  final String title;
  final String detail;
  final AlertSeverity severity;
  final int priorityTier; // 1 ou 2
  final double? daysRemainingEst;
  final bool canSendToOrderPipeline;
  final String category;
  final String? pipelineStatus; // null, 'aviso', 'pedido'
  final String? pipelineAlertId;

  const DetectedAlert({
    required this.itemId,
    required this.itemType,
    required this.title,
    required this.detail,
    required this.severity,
    required this.priorityTier,
    this.daysRemainingEst,
    this.canSendToOrderPipeline = true,
    this.category = '',
    this.pipelineStatus,
    this.pipelineAlertId,
  });

  bool get isInventoryAlert => itemType == 'product' || itemType == 'consumable';
  bool get isExpirationAlert => itemType == 'industrial' || itemType == 'post_open';
  bool get isRoutineAlert => itemType == 'oil_wash';

  AlertDomain get domain {
    if (isInventoryAlert) return AlertDomain.inventory;
    if (isExpirationAlert) return AlertDomain.expiration;
    return AlertDomain.routine;
  }

  bool get isHandledInPipeline =>
      pipelineStatus == kAlertStatusPedido || pipelineStatus == kAlertStatusAviso;
}

final alertsServiceProvider = Provider<AlertsService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return AlertsService(db);
});

final consumableOpenLogsStreamProvider = StreamProvider<List<ConsumableOpenLog>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.consumableOpenLogs)
    ..orderBy([(t) => OrderingTerm.asc(t.openedAt)]);
  return query.watch();
});

final stockAlertsStreamProvider = StreamProvider<List<StockAlert>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.stockAlerts)
    ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)]);
  return query.watch();
});

/// Motor reativo unificado de Alertas (v3.0.0):
/// - Usa Rendimento empírico (productYieldMapProvider) para previsão real de ruptura de Produtos da Padaria
/// - Em Pães Industriais, apenas lotes <= 3d e vencidos (janela 48h) entram no contador global de Alertas;
///   avisos de 10d, 7d e 5d ficam organizados em Pães Industriais -> Perto de Vencimento sem poluir o badge
final liveAlertsProvider = Provider<AsyncValue<List<DetectedAlert>>>((ref) {
  final productsAsync = ref.watch(productsStreamProvider);
  final consumablesAsync = ref.watch(consumablesStreamProvider);
  final openPkgsAsync = ref.watch(activeOpenPackagesStreamProvider);
  final industrialAsync = ref.watch(industrialBreadsStreamProvider);
  final fornadasAsync = ref.watch(allFornadaStreamProvider);
  final openLogsAsync = ref.watch(consumableOpenLogsStreamProvider);
  final tasksAsync = ref.watch(cleaningTasksStreamProvider);
  final cleaningLogsAsync = ref.watch(allCleaningLogsStreamProvider);
  final savedAlertsAsync = ref.watch(stockAlertsStreamProvider);
  final yieldMap = ref.watch(productYieldMapProvider);

  if (productsAsync.isLoading ||
      consumablesAsync.isLoading ||
      openPkgsAsync.isLoading ||
      industrialAsync.isLoading) {
    return const AsyncValue.loading();
  }

  final products = productsAsync.valueOrNull ?? [];
  final consumables = consumablesAsync.valueOrNull ?? [];
  final openPkgs = openPkgsAsync.valueOrNull ?? [];
  final industrial = industrialAsync.valueOrNull ?? [];
  final fornadas = fornadasAsync.valueOrNull ?? [];
  final openLogs = openLogsAsync.valueOrNull ?? [];
  final cleaningTasks = tasksAsync.valueOrNull ?? [];
  final cleaningLogs = cleaningLogsAsync.valueOrNull ?? [];
  final savedAlerts = savedAlertsAsync.valueOrNull ?? [];

  final latestByKey = <String, StockAlert>{};
  for (final sa in savedAlerts) {
    final key = '${sa.itemType}|${sa.itemId}';
    latestByKey.putIfAbsent(key, () => sa);
  }

  bool isSuppressedByResolution(StockAlert? latest, DateTime itemUpdatedAt) {
    if (latest == null || latest.status != kAlertStatusResolvido) return false;
    final resolvedRef = latest.resolvedAt ?? latest.updatedAt;
    return !itemUpdatedAt.isAfter(resolvedRef.add(const Duration(seconds: 2)));
  }

  AlertSeverity effectiveSeverityForPipeline(AlertSeverity raw, StockAlert? latest) {
    if (latest == null) return raw;
    if (latest.status == kAlertStatusPedido) {
      return AlertSeverity.aviso;
    }
    if (latest.status == kAlertStatusAviso && raw == AlertSeverity.critico) {
      return AlertSeverity.atencao;
    }
    return raw;
  }

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final cutoff14 = today.subtract(const Duration(days: 14));
  final brFmt = DateFormat('dd/MM/yyyy');

  final prodMap = {for (final p in products) p.id: p};
  final recentFornadas = fornadas.where((f) => !parseIsoDate(f.entryDate).isBefore(cutoff14)).toList();

  final activeBakeDays = recentFornadas.map((f) => f.entryDate).toSet().length;
  final dayDivisor = activeBakeDays > 0 ? activeBakeDays.toDouble() : 14.0;

  final bakedProductIds = <String>{};
  final packagingUsedByType = <String, double>{};
  for (final f in recentFornadas) {
    bakedProductIds.add(f.productId);
    final p = prodMap[f.productId];
    if (p != null) {
      final used = f.retailPacksQty * p.packagingFraction;
      packagingUsedByType[p.packagingType] = (packagingUsedByType[p.packagingType] ?? 0.0) + used;
    }
  }

  final alerts = <DetectedAlert>[];

  // 1. Produtos da Padaria — Estoque / Pedido (usa Rendimento real quando disponível; fallback 1..4 pct)
  for (final p in products.where((e) => e.isActive)) {
    final latest = latestByKey['product|${p.id}'];
    if (isSuppressedByResolution(latest, p.updatedAt)) continue;

    final totalSealed = p.qtyPadariaFechados + p.qtyReservaBranco + p.qtyReservaVidro;
    final wasRecentlyBaked = bakedProductIds.contains(p.id);
    final activePipeStatus =
        (latest != null && latest.status != kAlertStatusResolvido) ? latest.status : null;
    final yInfo = yieldMap[p.id];

    if (totalSealed == 0 && wasRecentlyBaked) {
      alerts.add(
        DetectedAlert(
          itemId: p.id,
          itemType: 'product',
          title: '${p.scaleCode} • ${p.name} (${p.brand})',
          detail: 'Estoque fechado zerado nos 3 freezers (com produção recente).',
          severity: effectiveSeverityForPipeline(AlertSeverity.critico, latest),
          priorityTier: 1,
          daysRemainingEst: 0,
          category: p.category,
          pipelineStatus: activePipeStatus,
          pipelineAlertId: activePipeStatus != null ? latest?.id : null,
        ),
      );
    } else if (totalSealed > 0 &&
        yInfo != null &&
        yInfo.hasReliableYield &&
        yInfo.avgDailyPacksBaked > 0) {
      // Previsão empírica dinâmica: (pacotes fechados * rendimento real) / média diária assada
      final estDays = (totalSealed * yInfo.packsPerBag!) / yInfo.avgDailyPacksBaked;
      if (estDays <= kProductFirstAlertDays) {
        final daysTxt = estDays.toStringAsFixed(1).replaceAll('.', ',');
        final rendTxt = yInfo.packsPerBag!.toStringAsFixed(1).replaceAll('.', ',');
        alerts.add(
          DetectedAlert(
            itemId: p.id,
            itemType: 'product',
            title: '${p.scaleCode} • ${p.name} (${p.brand})',
            detail: 'Restam $totalSealed pct fechado(s) (~${daysTxt}d • Rend.: $rendTxt emb./pct) • '
                'Padaria: ${p.qtyPadariaFechados}, Branco: ${p.qtyReservaBranco}, Vidro: ${p.qtyReservaVidro}.',
            severity: effectiveSeverityForPipeline(classifyProductStage(estDays), latest),
            priorityTier: 1,
            daysRemainingEst: estDays,
            category: p.category,
            pipelineStatus: activePipeStatus,
            pipelineAlertId: activePipeStatus != null ? latest?.id : null,
          ),
        );
      }
    } else if (totalSealed > 0 && totalSealed <= 4) {
      // Fallback inicial enquanto acumula dados de rendimento
      final estDays = switch (totalSealed) {
        1 => 1.0,
        2 => 3.0,
        3 => 6.0,
        _ => 9.0,
      };
      if (estDays <= kProductFirstAlertDays) {
        alerts.add(
          DetectedAlert(
            itemId: p.id,
            itemType: 'product',
            title: '${p.scaleCode} • ${p.name} (${p.brand})',
            detail: 'Restam $totalSealed pacote(s) fechado(s) (~${estDays.toInt()}d) • '
                'Padaria: ${p.qtyPadariaFechados}, Branco: ${p.qtyReservaBranco}, Vidro: ${p.qtyReservaVidro}.',
            severity: effectiveSeverityForPipeline(classifyProductStage(estDays), latest),
            priorityTier: 1,
            daysRemainingEst: estDays,
            category: p.category,
            pipelineStatus: activePipeStatus,
            pipelineAlertId: activePipeStatus != null ? latest?.id : null,
          ),
        );
      }
    }
  }

  // 2. Pacotes Abertos — Validade Pós-Aberto (Domínio Validades)
  for (final pkg in openPkgs) {
    final p = prodMap[pkg.productId];
    final daysLeft = pkg.expiresAt.difference(today).inDays;
    if (pkg.expiresAt.isBefore(now)) {
      alerts.add(
        DetectedAlert(
          itemId: pkg.id,
          itemType: 'post_open',
          title: 'Pós Aberto Vencido — ${p?.name ?? "Produto"}',
          detail: 'Aberto em ${brFmt.format(pkg.openedAt)} • Venceu em ${brFmt.format(pkg.expiresAt)}.',
          severity: AlertSeverity.critico,
          priorityTier: 1,
          daysRemainingEst: 0,
          canSendToOrderPipeline: false,
          category: p?.category ?? 'Pós-Aberto',
        ),
      );
    } else if (daysLeft <= 5) {
      final sev = daysLeft <= 1
          ? AlertSeverity.critico
          : daysLeft <= 3
              ? AlertSeverity.urgente
              : AlertSeverity.atencao;
      alerts.add(
        DetectedAlert(
          itemId: pkg.id,
          itemType: 'post_open',
          title: 'Pós Aberto Vencendo — ${p?.name ?? "Produto"}',
          detail: 'Vence em ${brFmt.format(pkg.expiresAt)} ($daysLeft d restantes). Priorizar uso.',
          severity: sev,
          priorityTier: 1,
          daysRemainingEst: daysLeft.toDouble(),
          canSendToOrderPipeline: false,
          category: p?.category ?? 'Pós-Aberto',
        ),
      );
    }
  }

  // 3. Consumíveis & Embalagens — Estoque / Pedido (1º alerta em 14 dias • 4 estágios)
  final logsByConsumable = <String, List<ConsumableOpenLog>>{};
  for (final log in openLogs) {
    logsByConsumable.putIfAbsent(log.consumableId, () => []).add(log);
  }

  String? matchPackagingKey(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('pão francês')) return 'pao_frances';
    if (lower.contains('salgados') || lower.contains('kraft')) return 'salgados';
    if (lower.contains('celofane')) return 'celofane';
    if (lower.contains('donuts')) return 'donuts';
    if (lower.contains('embalagem bolo')) return 'bolo';
    return null;
  }

  for (final c in consumables) {
    final latest = latestByKey['consumable|${c.id}'];
    if (isSuppressedByResolution(latest, c.updatedAt)) continue;

    final activePipeStatus =
        (latest != null && latest.status != kAlertStatusResolvido) ? latest.status : null;
    final packKey = matchPackagingKey(c.name);
    final used14 = packKey != null ? (packagingUsedByType[packKey] ?? 0.0) : 0.0;
    final cLogs = logsByConsumable[c.id] ?? [];

    double? estDays;
    String rateNote = '';

    if (used14 > 0) {
      final dailyRate = used14 / dayDivisor;
      if (dailyRate > 0) {
        estDays = c.sealedQty / dailyRate;
        rateNote = 'Consumo médio: ${dailyRate.toStringAsFixed(1).replaceAll('.', ',')} ${c.unitLabel}/dia.';
      }
    } else if (cLogs.length >= 2) {
      final first = cLogs.first.openedAt;
      final last = cLogs.last.openedAt;
      final spanDays = last.difference(first).inHours / 24.0;
      if (spanDays > 0) {
        final avgDaysPerUnit = spanDays / (cLogs.length - 1);
        estDays = c.sealedQty * avgDaysPerUnit;
        rateNote = 'Média: 1 ${c.unitLabel} a cada ${avgDaysPerUnit.toStringAsFixed(1).replaceAll('.', ',')}d.';
      }
    }

    if (estDays != null) {
      if (estDays <= kConsumableFirstAlertDays) {
        final qtyTxt = c.sealedQty == c.sealedQty.roundToDouble()
            ? '${c.sealedQty.toInt()}'
            : c.sealedQty.toStringAsFixed(1).replaceAll('.', ',');

        alerts.add(
          DetectedAlert(
            itemId: c.id,
            itemType: 'consumable',
            title: c.name,
            detail:
                'Restam $qtyTxt ${c.unitLabel} (~${estDays.toStringAsFixed(1).replaceAll('.', ',')} dias). $rateNote',
            severity: effectiveSeverityForPipeline(classifyConsumableStage(estDays), latest),
            priorityTier: c.priorityTier,
            daysRemainingEst: estDays,
            category: c.category,
            pipelineStatus: activePipeStatus,
            pipelineAlertId: activePipeStatus != null ? latest?.id : null,
          ),
        );
      }
    } else if (c.sealedQty == 0 && (used14 > 0 || cLogs.isNotEmpty)) {
      alerts.add(
        DetectedAlert(
          itemId: c.id,
          itemType: 'consumable',
          title: c.name,
          detail: 'Estoque zerado após movimentação recente.',
          severity: effectiveSeverityForPipeline(AlertSeverity.critico, latest),
          priorityTier: c.priorityTier,
          daysRemainingEst: 0,
          category: c.category,
          pipelineStatus: activePipeStatus,
          pipelineAlertId: activePipeStatus != null ? latest?.id : null,
        ),
      );
    } else if (c.sealedQty > 0 && ((packKey != null && c.sealedQty <= 20) || (packKey == null && c.sealedQty <= 1))) {
      final qtyTxt = c.sealedQty == c.sealedQty.roundToDouble()
          ? '${c.sealedQty.toInt()}'
          : c.sealedQty.toStringAsFixed(1).replaceAll('.', ',');
      alerts.add(
        DetectedAlert(
          itemId: c.id,
          itemType: 'consumable',
          title: c.name,
          detail: 'Estoque baixo: $qtyTxt ${c.unitLabel} fechado(s).',
          severity: effectiveSeverityForPipeline(AlertSeverity.aviso, latest),
          priorityTier: c.priorityTier,
          category: c.category,
          pipelineStatus: activePipeStatus,
          pipelineAlertId: activePipeStatus != null ? latest?.id : null,
        ),
      );
    }
  }

  // 4. Pães Industriais — Somente Urgente (<=3d), Crítico (<=1d) e Vencidos (48h) sobem ao badge global
  for (final b in industrial.where((e) => !isIndustrialBatchClosed(e.status))) {
    final stage = classifyIndustrialWarning(b, now: now);
    if (!stage.incrementsGlobalAlertBadge) continue;

    final exp = parseIsoDate(b.expiryDate);
    final days = exp.difference(today).inDays;
    final sev = stage == IndustrialWarningStage.urgente3d ? AlertSeverity.urgente : AlertSeverity.critico;
    final stepName = kIndustrialPipelineLabels[b.status] ?? b.status;
    final whenTxt = days < 0
        ? 'Venceu há ${days.abs()}d (fecha auto em 48h)'
        : days == 0
            ? 'Vence hoje'
            : 'em ${days}d';

    alerts.add(
      DetectedAlert(
        itemId: b.id,
        itemType: 'industrial',
        title: days < 0 ? 'Pão Industrial VENCIDO — ${b.name}' : 'DV ${stage.shortLabel} — ${b.name}',
        detail: 'DV ${brFmt.format(exp)} ($whenTxt) • ${b.quantity} un. • Etapa: $stepName. ${stage.actionPrompt}.',
        severity: sev,
        priorityTier: 1,
        daysRemainingEst: days < 0 ? 0.0 : days.toDouble(),
        canSendToOrderPipeline: false,
        category: b.brand.isNotEmpty ? b.brand : 'Pães Industriais',
      ),
    );
  }

  // 5. Alarme Semanal Recorrente — Lavagem do Recipiente de Óleo (Domínio Rotina)
  CleaningTask? oilTask;
  for (final t in cleaningTasks) {
    if (t.equipment.toLowerCase().contains('óleo')) {
      oilTask = t;
      break;
    }
  }
  if (oilTask != null) {
    final weekCutoff = today.subtract(const Duration(days: 6));
    final doneRecently = cleaningLogs.any(
      (l) =>
          l.taskId == oilTask!.id &&
          l.status == kCleaningStatusDone &&
          !parseIsoDate(l.scheduledDate).isBefore(weekCutoff),
    );
    if (!doneRecently) {
      alerts.add(
        DetectedAlert(
          itemId: oilTask.id,
          itemType: 'oil_wash',
          title: 'Alarme Semanal — Recipiente de Óleo',
          detail: 'Lavar o recipiente de óleo do Pão Francês (POP-14 Semanal). Sem registro concluído nos últimos 7 dias.',
          severity: AlertSeverity.urgente,
          priorityTier: 1,
          daysRemainingEst: 0,
          canSendToOrderPipeline: false,
          category: 'Limpeza POP-14',
        ),
      );
    }
  }

  alerts.sort((a, b) {
    if (a.isHandledInPipeline != b.isHandledInPipeline) {
      return a.isHandledInPipeline ? 1 : -1;
    }
    final sevCmp = a.severity.index.compareTo(b.severity.index);
    if (sevCmp != 0) return sevCmp;
    final aDays = a.daysRemainingEst ?? 999.0;
    final bDays = b.daysRemainingEst ?? 999.0;
    return aDays.compareTo(bDays);
  });

  return AsyncValue.data(alerts);
});

final inventoryAlertsProvider = Provider<List<DetectedAlert>>((ref) {
  final all = ref.watch(liveAlertsProvider).valueOrNull ?? [];
  return all.where((a) => a.isInventoryAlert).toList();
});

final expirationAlertsProvider = Provider<List<DetectedAlert>>((ref) {
  final all = ref.watch(liveAlertsProvider).valueOrNull ?? [];
  return all.where((a) => a.isExpirationAlert).toList();
});

final routineAlertsProvider = Provider<List<DetectedAlert>>((ref) {
  final all = ref.watch(liveAlertsProvider).valueOrNull ?? [];
  return all.where((a) => a.isRoutineAlert).toList();
});

class AlertsService {
  final AppDatabase db;

  AlertsService(this.db);

  (String status, String? reason, DateTime? resolvedAt) _resolveStateTransition({
    required String selectedState,
    String? reason,
    required DateTime now,
  }) {
    final cleanReason = (reason == null || reason.trim().isEmpty) ? null : reason.trim();

    if (selectedState == kAlertStatusRecebido) {
      final autoMsg = cleanReason == null
          ? 'Recebido (mercadoria entregue — resolvido automaticamente)'
          : 'Recebido (auto-resolvido): $cleanReason';
      return (kAlertStatusResolvido, autoMsg, now);
    }

    if (selectedState == kAlertStatusResolvido) {
      if (cleanReason == null) {
        throw ArgumentError('Justificativa obrigatória para forçar resolução.');
      }
      final formatted = cleanReason.startsWith('Recebido') || cleanReason.startsWith('Forçado:')
          ? cleanReason
          : 'Forçado: $cleanReason';
      return (kAlertStatusResolvido, formatted, now);
    }

    return (selectedState, null, null);
  }

  Future<void> upsertPipelineAlert({
    required String itemId,
    required String itemType,
    required String message,
    double? daysRemainingEst,
    required String selectedState,
    String? resolutionReason,
  }) async {
    final now = DateTime.now();
    final (resolvedStatus, resolvedReason, resolvedAt) = _resolveStateTransition(
      selectedState: selectedState,
      reason: resolutionReason,
      now: now,
    );

    final existingList = await (db.select(db.stockAlerts)
          ..where((t) =>
              t.itemId.equals(itemId) &
              t.itemType.equals(itemType) &
              t.status.isNotValue(kAlertStatusResolvido)))
        .get();

    if (existingList.isNotEmpty) {
      await (db.update(db.stockAlerts)..where((t) => t.id.equals(existingList.first.id))).write(
        StockAlertsCompanion(
          status: Value(resolvedStatus),
          message: Value(message.trim()),
          daysRemainingEst: Value(daysRemainingEst),
          resolutionReason: Value(resolvedReason),
          resolvedAt: Value(resolvedAt),
          updatedAt: Value(now),
        ),
      );
      return;
    }

    await db.into(db.stockAlerts).insert(
          StockAlertsCompanion.insert(
            id: _uuid.v4(),
            itemId: itemId,
            itemType: itemType,
            status: Value(resolvedStatus),
            daysRemainingEst: Value(daysRemainingEst),
            message: message.trim(),
            resolutionReason: Value(resolvedReason),
            resolvedAt: Value(resolvedAt),
            updatedAt: Value(now),
          ),
        );
  }

  Future<void> updatePipelineEntry({
    required String alertId,
    required String selectedState,
    required String message,
    String? resolutionReason,
  }) async {
    final now = DateTime.now();
    final (resolvedStatus, resolvedReason, resolvedAt) = _resolveStateTransition(
      selectedState: selectedState,
      reason: resolutionReason,
      now: now,
    );

    await (db.update(db.stockAlerts)..where((t) => t.id.equals(alertId))).write(
      StockAlertsCompanion(
        status: Value(resolvedStatus),
        message: Value(message.trim()),
        resolutionReason: Value(resolvedReason),
        resolvedAt: Value(resolvedAt),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> reopenAlert(String alertId) async {
    await (db.update(db.stockAlerts)..where((t) => t.id.equals(alertId))).write(
      StockAlertsCompanion(
        status: const Value(kAlertStatusAviso),
        resolutionReason: const Value(null),
        resolvedAt: const Value(null),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> markReceivedAndResolve(String alertId, {String? note}) async {
    final now = DateTime.now();
    final (resolvedStatus, resolvedReason, resolvedAt) = _resolveStateTransition(
      selectedState: kAlertStatusRecebido,
      reason: note,
      now: now,
    );
    await (db.update(db.stockAlerts)..where((t) => t.id.equals(alertId))).write(
      StockAlertsCompanion(
        status: Value(resolvedStatus),
        resolutionReason: Value(resolvedReason),
        resolvedAt: Value(resolvedAt),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> forceResolve(String alertId, {required String reason}) async {
    final now = DateTime.now();
    final (resolvedStatus, resolvedReason, resolvedAt) = _resolveStateTransition(
      selectedState: kAlertStatusResolvido,
      reason: reason,
      now: now,
    );
    await (db.update(db.stockAlerts)..where((t) => t.id.equals(alertId))).write(
      StockAlertsCompanion(
        status: Value(resolvedStatus),
        resolutionReason: Value(resolvedReason),
        resolvedAt: Value(resolvedAt),
        updatedAt: Value(now),
      ),
    );
  }

  Future<void> deleteAlert(String alertId) async {
    await (db.delete(db.stockAlerts)..where((t) => t.id.equals(alertId))).go();
  }

  Future<void> clearResolved() async {
    await (db.delete(db.stockAlerts)..where((t) => t.status.equals(kAlertStatusResolvido))).go();
  }
}
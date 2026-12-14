import 'dart:io';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:uuid/uuid.dart';
import '../../data/database/app_database.dart';
import '../../data/database/database_provider.dart';
import 'notification_service.dart';

const _uuid = Uuid();

/// Origem do lote de Pães Industriais:
/// - recebimento: chegou no caminhão do CD (entra em % Perda, Venda Normal e Resgate)
/// - prateleira_inicial: já estava na vitrine antes do app (entra nos avisos e Perda Ind. em un., fora do % Perda)
const String kIndustrialOriginRecebimento = 'recebimento';
const String kIndustrialOriginPrateleiraInicial = 'prateleira_inicial';

/// Fluxo real de 4 etapas sincronizado com o app interno do DIA:
/// 0) ativo              -> Prateleira normal
/// 1) app_interno        -> Registrado "Perto de Vencimento" no app interno
/// 2) no_carrinho_pedido -> Movido ao carrinho de desconto + redução solicitada no app interno
/// 3) etiquetado         -> Novo preço recebido e etiquetas impressas/aplicadas
/// Fechamento:
///    vendido            -> Vendido (0 perda) ou encerrado após 48h sem perda
///    retirado           -> Retirado vencido / Perda Ind.
const String kIndustrialStatusAtivo = 'ativo';
const String kIndustrialStatusAppInterno = 'app_interno';
const String kIndustrialStatusCarrinhoPedido = 'no_carrinho_pedido';
const String kIndustrialStatusEtiquetado = 'etiquetado';
const String kIndustrialStatusVendido = 'vendido';
const String kIndustrialStatusRetirado = 'retirado';

/// Aliases de compatibilidade com telas legadas durante a migração
const String kIndustrialStatusCarrinho = kIndustrialStatusCarrinhoPedido;
const String kIndustrialStatusReduzido = kIndustrialStatusEtiquetado;

const Map<String, String> kIndustrialPipelineLabels = {
  kIndustrialStatusAtivo: 'Prateleira',
  kIndustrialStatusAppInterno: 'App Interno',
  kIndustrialStatusCarrinhoPedido: 'Carrinho + Desc.',
  kIndustrialStatusEtiquetado: 'Etiquetado',
  kIndustrialStatusVendido: 'Vendido (0 perda)',
  kIndustrialStatusRetirado: 'Retirado / Perda',
};

bool isIndustrialBatchClosed(String status) =>
    status == kIndustrialStatusRetirado || status == kIndustrialStatusVendido;

int industrialPipelineStepIndex(String status) => switch (status) {
      kIndustrialStatusAppInterno => 1,
      kIndustrialStatusCarrinhoPedido || 'no_carrinho' => 2,
      kIndustrialStatusEtiquetado || 'reduzido' => 3,
      _ => 0,
    };

String? nextIndustrialPipelineStatus(String current) => switch (current) {
      kIndustrialStatusAtivo => kIndustrialStatusAppInterno,
      kIndustrialStatusAppInterno => kIndustrialStatusCarrinhoPedido,
      kIndustrialStatusCarrinhoPedido || 'no_carrinho' => kIndustrialStatusEtiquetado,
      _ => null,
    };

String nextIndustrialActionLabel(String current) => switch (current) {
      kIndustrialStatusAtivo => 'Registrar no App',
      kIndustrialStatusAppInterno => 'Mover p/ Carrinho',
      kIndustrialStatusCarrinhoPedido || 'no_carrinho' => 'Confirmar Etiqueta',
      _ => 'Encerrar Lote',
    };

const String kIndustrialCauseVencido = 'Vencido na prateleira';
const List<String> kIndustrialPerdaCauses = [
  kIndustrialCauseVencido,
  'Avaria / Embalagem rasgada',
  'Defeito de fabricação / Mofo',
  'Outro',
];

/// Escada de 5 avisos de vencimento (10, 7, 5, 3, 1 dia + Vencido aguardando 48h)
enum IndustrialWarningStage {
  none,
  aviso10d, // Aviso Leve (somente dentro de Perto de Vencimento — NÃO soma no badge vermelho)
  aviso7d, // 2º Aviso: contagem na prateleira + registro no app interno
  aviso5d, // 3º Aviso: mover ao carrinho + pedir redução de preço
  urgente3d, // Urgente: confirmar preço reduzido + imprimir etiquetas (soma no badge Alertas)
  critico1d, // Crítico: 1 dia ou vence hoje (soma no badge Alertas + alarme 06:00)
  vencidoAguardando, // Vencido na janela de 48h aguardando baixa (Vendido ou Perda)
}

extension IndustrialWarningStageMeta on IndustrialWarningStage {
  bool get isVisibleInNearExpiry => this != IndustrialWarningStage.none;

  /// Apenas <= 3 dias e vencidos incrementam o badge global de Alertas
  bool get incrementsGlobalAlertBadge =>
      this == IndustrialWarningStage.urgente3d ||
      this == IndustrialWarningStage.critico1d ||
      this == IndustrialWarningStage.vencidoAguardando;

  int get sortOrder => switch (this) {
        IndustrialWarningStage.vencidoAguardando => 0,
        IndustrialWarningStage.critico1d => 1,
        IndustrialWarningStage.urgente3d => 2,
        IndustrialWarningStage.aviso5d => 3,
        IndustrialWarningStage.aviso7d => 4,
        IndustrialWarningStage.aviso10d => 5,
        IndustrialWarningStage.none => 9,
      };

  String get shortLabel => switch (this) {
        IndustrialWarningStage.vencidoAguardando => 'VENCIDO (48h)',
        IndustrialWarningStage.critico1d => 'CRÍTICO (≤1d)',
        IndustrialWarningStage.urgente3d => 'URGENTE (≤3d)',
        IndustrialWarningStage.aviso5d => '3º AVISO (≤5d)',
        IndustrialWarningStage.aviso7d => '2º AVISO (≤7d)',
        IndustrialWarningStage.aviso10d => 'AVISO LEVE (≤10d)',
        IndustrialWarningStage.none => 'OK',
      };

  String get actionPrompt => switch (this) {
        IndustrialWarningStage.vencidoAguardando => 'Registrar Perda ou confirmar Vendido (fecha em 48h)',
        IndustrialWarningStage.critico1d => 'Verificação final na prateleira / carrinho',
        IndustrialWarningStage.urgente3d => 'Confirmar preço reduzido e imprimir etiquetas',
        IndustrialWarningStage.aviso5d => 'Mover p/ carrinho desconto e solicitar redução no app',
        IndustrialWarningStage.aviso7d => 'Contar prateleira e registrar Perto de Vencimento no app',
        IndustrialWarningStage.aviso10d => 'Acompanhar giro (aviso leve)',
        IndustrialWarningStage.none => 'Na prateleira',
      };
}

DateTime _parseIndustrialIso(String iso) {
  final parts = iso.split('-');
  return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
}

/// Classifica um lote na escada de 5 estágios (10, 7, 5, 3, 1d) com trava para validade curta na chegada
IndustrialWarningStage classifyIndustrialWarning(IndustrialBread batch, {DateTime? now}) {
  if (isIndustrialBatchClosed(batch.status) || batch.quantity <= 0) {
    return IndustrialWarningStage.none;
  }
  final refNow = now ?? DateTime.now();
  final today = DateTime(refNow.year, refNow.month, refNow.day);
  final exp = _parseIndustrialIso(batch.expiryDate);
  final daysLeft = exp.difference(today).inDays;

  if (daysLeft < 0) return IndustrialWarningStage.vencidoAguardando;
  if (daysLeft <= 1) return IndustrialWarningStage.critico1d;
  if (daysLeft <= 3) return IndustrialWarningStage.urgente3d;
  if (daysLeft <= 5) return IndustrialWarningStage.aviso5d;
  if (daysLeft <= 7) return IndustrialWarningStage.aviso7d;
  if (daysLeft <= 10) {
    // Trava para validade curta (< 10d na chegada do caminhão): aguarda 1–2 dias antes do aviso leve
    if (batch.batchOrigin == kIndustrialOriginRecebimento &&
        batch.receivedDate != null &&
        batch.receivedDate!.trim().isNotEmpty) {
      try {
        final recDt = _parseIndustrialIso(batch.receivedDate!);
        final daysSinceArrival = today.difference(recDt).inDays;
        if (daysSinceArrival <= 1) {
          return IndustrialWarningStage.none;
        }
      } catch (_) {}
    }
    return IndustrialWarningStage.aviso10d;
  }
  return IndustrialWarningStage.none;
}

/// Métricas calculadas de um lote (Venda Normal vs Resgate no Desconto vs % Perda Real)
class IndustrialBatchMetrics {
  final IndustrialBread batch;
  final bool isRecebimento;
  final int daysUntilExpiry;
  final IndustrialWarningStage warningStage;
  final int? receivedQty; // Imutável (apenas recebimento)
  final int currentShelfQty; // Última contagem / saldo na prateleira
  final int lossQty; // Unidades perdidas vinculadas a este lote
  final int? impliedSoldToDate; // receivedQty - currentShelfQty (apenas recebimento)
  final int? fullPriceSoldQty; // receivedQty - discountEntryQty
  final int? discountEntryQty;
  final int? discountRescuedQty;
  final double? lossPercent; // lossQty / receivedQty * 100 (apenas recebimento)
  final int? graceHoursLeft; // Horas restantes na janela de 48h após vencimento

  const IndustrialBatchMetrics({
    required this.batch,
    required this.isRecebimento,
    required this.daysUntilExpiry,
    required this.warningStage,
    required this.receivedQty,
    required this.currentShelfQty,
    required this.lossQty,
    required this.impliedSoldToDate,
    required this.fullPriceSoldQty,
    required this.discountEntryQty,
    required this.discountRescuedQty,
    required this.lossPercent,
    required this.graceHoursLeft,
  });
}

IndustrialBatchMetrics computeBatchMetrics(
  IndustrialBread batch, {
  required int linkedLossQty,
  DateTime? now,
}) {
  final refNow = now ?? DateTime.now();
  final today = DateTime(refNow.year, refNow.month, refNow.day);
  final exp = _parseIndustrialIso(batch.expiryDate);
  final daysLeft = exp.difference(today).inDays;
  final stage = classifyIndustrialWarning(batch, now: refNow);
  final isRec = batch.batchOrigin == kIndustrialOriginRecebimento;
  final closed = isIndustrialBatchClosed(batch.status);

  int? graceHoursLeft;
  if (!closed && daysLeft < 0) {
    final expiryEnd = DateTime(exp.year, exp.month, exp.day, 23, 59, 59);
    final deadline = expiryEnd.add(const Duration(hours: 48));
    final rem = deadline.difference(refNow).inHours;
    graceHoursLeft = rem < 0 ? 0 : rem;
  }

  final currentShelf = closed ? 0 : (batch.lastCountedQty ?? batch.quantity).clamp(0, 9999);
  if (!isRec) {
    return IndustrialBatchMetrics(
      batch: batch,
      isRecebimento: false,
      daysUntilExpiry: daysLeft,
      warningStage: stage,
      receivedQty: null,
      currentShelfQty: currentShelf,
      lossQty: linkedLossQty,
      impliedSoldToDate: null,
      fullPriceSoldQty: null,
      discountEntryQty: batch.discountEntryQty,
      discountRescuedQty: null,
      lossPercent: null,
      graceHoursLeft: graceHoursLeft,
    );
  }

  final recQty = (batch.receivedQty ?? batch.initialQty ?? batch.quantity).clamp(1, 9999);
  final impliedSold = closed
      ? (recQty - linkedLossQty).clamp(0, recQty)
      : (recQty - currentShelf).clamp(0, recQty);
  final discEntry = batch.discountEntryQty?.clamp(0, recQty);
  final fullPrice = discEntry != null ? (recQty - discEntry).clamp(0, recQty) : impliedSold;
  final discRescued = discEntry != null
      ? (closed ? (discEntry - linkedLossQty).clamp(0, discEntry) : (discEntry - currentShelf).clamp(0, discEntry))
      : null;
  final lossPct = (linkedLossQty / recQty) * 100.0;

  return IndustrialBatchMetrics(
    batch: batch,
    isRecebimento: true,
    daysUntilExpiry: daysLeft,
    warningStage: stage,
    receivedQty: recQty,
    currentShelfQty: currentShelf,
    lossQty: linkedLossQty,
    impliedSoldToDate: impliedSold,
    fullPriceSoldQty: fullPrice,
    discountEntryQty: discEntry,
    discountRescuedQty: discRescued,
    lossPercent: lossPct,
    graceHoursLeft: graceHoursLeft,
  );
}

/// Item de entrada para o Modo Caminhão (Receber Mercadoria)
class TruckDeliveryItemInput {
  final IndustrialCatalogItem? catalogItem;
  final String barcode;
  final String name;
  final String brand;
  final int quantity;
  final String expiryDateIso;

  const TruckDeliveryItemInput({
    this.catalogItem,
    required this.barcode,
    required this.name,
    required this.brand,
    required this.quantity,
    required this.expiryDateIso,
  });
}

/// Agrupamento para o Histórico de Entregas (Caminhões)
class TruckDeliveryGroup {
  final String receivedDateIso;
  final List<IndustrialBatchMetrics> batches;

  const TruckDeliveryGroup({
    required this.receivedDateIso,
    required this.batches,
  });

  int get totalReceivedUnits => batches.fold<int>(0, (s, b) => s + (b.receivedQty ?? 0));
  int get totalSoldUnits => batches.fold<int>(0, (s, b) => s + (b.impliedSoldToDate ?? 0));
  int get totalLossUnits => batches.fold<int>(0, (s, b) => s + b.lossQty);
  double get lossPercent => totalReceivedUnits > 0 ? (totalLossUnits / totalReceivedUnits) * 100.0 : 0.0;
}

typedef IndustrialMetricsMap = Map<String, IndustrialBatchMetrics>;
typedef IndustrialDayZeroMap = Map<String, String>;

final industrialBreadServiceProvider = Provider<IndustrialBreadService>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return IndustrialBreadService(db);
});

/// Catálogo permanente de Pães Industriais ordenado por Marca -> Nome
final industrialCatalogStreamProvider = StreamProvider<List<IndustrialCatalogItem>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.industrialCatalog)
    ..where((t) => t.isActive.equals(true))
    ..orderBy([
      (t) => OrderingTerm.asc(t.brand),
      (t) => OrderingTerm.asc(t.name),
    ]);
  return query.watch();
});

/// Lista de marcas cadastradas (ordenada A-Z)
final industrialBrandsProvider = Provider<List<String>>((ref) {
  final catalog = ref.watch(industrialCatalogStreamProvider).valueOrNull ?? [];
  final breads = ref.watch(industrialBreadsStreamProvider).valueOrNull ?? [];
  final brands = <String>{};
  for (final c in catalog) {
    if (c.brand.trim().isNotEmpty) brands.add(c.brand.trim().toUpperCase());
  }
  for (final b in breads) {
    if (b.brand.trim().isNotEmpty) brands.add(b.brand.trim().toUpperCase());
  }
  final sorted = brands.toList()..sort();
  return sorted;
});

/// Lotes de Pães Industriais ordenados pela Data de Validade (DV) mais próxima
final industrialBreadsStreamProvider = StreamProvider<List<IndustrialBread>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.industrialBreads)
    ..orderBy([
      (t) => OrderingTerm.asc(t.expiryDate),
      (t) => OrderingTerm.asc(t.name),
    ]);
  return query.watch();
});

/// Registros de Perda exclusivos de Pães Industriais (mais recentes primeiro)
final industrialPerdaStreamProvider = StreamProvider<List<IndustrialPerdaEntry>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final query = db.select(db.industrialPerdaEntries)
    ..orderBy([
      (t) => OrderingTerm.desc(t.loggedDate),
      (t) => OrderingTerm.desc(t.updatedAt),
    ]);
  return query.watch();
});

/// Mapa reativo de métricas (Venda Normal, Resgate, % Perda, Estágio 10/7/5/3/1d) por batchId
final industrialBatchMetricsMapProvider = Provider<IndustrialMetricsMap>((ref) {
  final breads = ref.watch(industrialBreadsStreamProvider).valueOrNull ?? [];
  final perdas = ref.watch(industrialPerdaStreamProvider).valueOrNull ?? [];
  final lossByBatch = <String, int>{};
  for (final p in perdas) {
    final bid = p.breadBatchId;
    if (bid != null && bid.isNotEmpty) {
      lossByBatch[bid] = (lossByBatch[bid] ?? 0) + p.quantity;
    }
  }
  final now = DateTime.now();
  return {
    for (final b in breads)
      b.id: computeBatchMetrics(
        b,
        linkedLossQty: lossByBatch[b.id] ?? 0,
        now: now,
      ),
  };
});

/// Dia Zero individual por produto industrial = data do 1º recebimento de caminhão do CD
final industrialProductDayZeroProvider = Provider<IndustrialDayZeroMap>((ref) {
  final breads = ref.watch(industrialBreadsStreamProvider).valueOrNull ?? [];
  final map = <String, String>{};
  for (final b in breads) {
    if (b.batchOrigin != kIndustrialOriginRecebimento) continue;
    final recDate = b.receivedDate?.trim();
    if (recDate == null || recDate.isEmpty) continue;
    final key = (b.catalogId != null && b.catalogId!.isNotEmpty)
        ? b.catalogId!
        : '${b.brand.trim().toUpperCase()}|${b.name.trim().toLowerCase()}';
    final existing = map[key];
    if (existing == null || recDate.compareTo(existing) < 0) {
      map[key] = recDate;
    }
  }
  return map;
});

/// Lotes em Perto de Vencimento (10, 7, 5, 3, 1d e Vencidos 48h), ordenados do mais urgente para o leve
final nearExpiryIndustrialBatchesProvider = Provider<List<IndustrialBatchMetrics>>((ref) {
  final map = ref.watch(industrialBatchMetricsMapProvider);
  final list = map.values.where((m) => m.warningStage.isVisibleInNearExpiry).toList()
    ..sort((a, b) {
      final sCmp = a.warningStage.sortOrder.compareTo(b.warningStage.sortOrder);
      if (sCmp != 0) return sCmp;
      final dvCmp = a.batch.expiryDate.compareTo(b.batch.expiryDate);
      if (dvCmp != 0) return dvCmp;
      return a.batch.name.compareTo(b.batch.name);
    });
  return list;
});

/// Histórico de Entregas (Caminhões) agrupado por data de recebimento (mais recente primeiro)
final truckDeliveryHistoryProvider = Provider<List<TruckDeliveryGroup>>((ref) {
  final map = ref.watch(industrialBatchMetricsMapProvider);
  final byDate = <String, List<IndustrialBatchMetrics>>{};
  for (final m in map.values) {
    if (!m.isRecebimento) continue;
    final date = (m.batch.receivedDate != null && m.batch.receivedDate!.trim().isNotEmpty)
        ? m.batch.receivedDate!.trim()
        : DateFormat('yyyy-MM-dd').format(m.batch.updatedAt);
    byDate.putIfAbsent(date, () => []).add(m);
  }
  final dates = byDate.keys.toList()..sort((a, b) => b.compareTo(a));
  return dates.map((d) {
    final items = byDate[d]!..sort((a, b) => a.batch.expiryDate.compareTo(b.batch.expiryDate));
    return TruckDeliveryGroup(receivedDateIso: d, batches: items);
  }).toList();
});

class IndustrialBreadService {
  final AppDatabase db;

  IndustrialBreadService(this.db);

  String _todayIso() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  /// Fecha automaticamente lotes vencidos há mais de 48h sem perda registrada -> 100% Vendido (0 perda)
  Future<int> processExpiredGraceWindow() async {
    final all = await db.select(db.industrialBreads).get();
    final now = DateTime.now();
    int autoClosedCount = 0;

    await db.transaction(() async {
      for (final b in all) {
        if (isIndustrialBatchClosed(b.status)) continue;
        final exp = _parseIndustrialIso(b.expiryDate);
        final expiryEnd = DateTime(exp.year, exp.month, exp.day, 23, 59, 59);
        final deadline = expiryEnd.add(const Duration(hours: 48));
        if (now.isAfter(deadline)) {
          await (db.update(db.industrialBreads)..where((t) => t.id.equals(b.id))).write(
            IndustrialBreadsCompanion(
              status: const Value(kIndustrialStatusVendido),
              quantity: const Value(0),
              closedAt: Value(now),
              autoClosed: const Value(true),
              updatedAt: Value(now),
            ),
          );
          autoClosedCount++;
        }
      }
    });

    if (autoClosedCount > 0) {
      await NotificationService.instance.rescheduleAll(db);
    }
    return autoClosedCount;
  }

  /// Modo Caminhão: registra todos os lotes de uma entrega do CD em uma única transação.
  /// Se um segundo caminhão trouxer o mesmo produto com a mesma DV, soma em receivedQty sem sobrescrever.
  Future<int> receiveTruckDelivery({
    required String receivedDateIso,
    required List<TruckDeliveryItemInput> items,
  }) async {
    if (items.isEmpty) return 0;
    final now = DateTime.now();
    int savedCount = 0;

    for (final item in items) {
      final safeQty = item.quantity.clamp(1, 9999);
      final cat = item.catalogItem ??
          await saveCatalogItem(
            name: item.name,
            brand: item.brand,
            barcode: item.barcode,
          );

      final existingSameDv = await findDuplicateActiveBatch(
        catalogId: cat.id,
        name: cat.name,
        brand: cat.brand,
        expiryDateIso: item.expiryDateIso,
        onlyOrigin: kIndustrialOriginRecebimento,
      );

      if (existingSameDv != null) {
        final nextReceived = (existingSameDv.receivedQty ?? existingSameDv.initialQty ?? existingSameDv.quantity) + safeQty;
        final nextQty = (existingSameDv.quantity + safeQty).clamp(0, 9999);
        await (db.update(db.industrialBreads)..where((t) => t.id.equals(existingSameDv.id))).write(
          IndustrialBreadsCompanion(
            quantity: Value(nextQty),
            receivedQty: Value(nextReceived.clamp(1, 9999)),
            initialQty: Value(nextReceived.clamp(1, 9999)),
            lastCountedQty: existingSameDv.lastCountedQty != null
                ? Value((existingSameDv.lastCountedQty! + safeQty).clamp(0, 9999))
                : const Value.absent(),
            updatedAt: Value(now),
          ),
        );
      } else {
        await db.into(db.industrialBreads).insert(
              IndustrialBreadsCompanion.insert(
                id: _uuid.v4(),
                catalogId: Value(cat.id),
                barcode: cat.barcode,
                name: cat.name,
                brand: Value(cat.brand),
                quantity: safeQty,
                initialQty: Value(safeQty),
                expiryDate: item.expiryDateIso,
                status: const Value(kIndustrialStatusAtivo),
                batchOrigin: const Value(kIndustrialOriginRecebimento),
                receivedDate: Value(receivedDateIso),
                receivedQty: Value(safeQty),
                updatedAt: Value(now),
              ),
            );
      }
      savedCount++;
    }

    await NotificationService.instance.rescheduleAll(db);
    return savedCount;
  }

  /// Registra estoque pré-app já presente nas vitrines (fora do denominador de % Perda)
  Future<void> registerInitialShelfBatch({
    IndustrialCatalogItem? catalogItem,
    required String barcode,
    required String name,
    required String brand,
    required int quantity,
    required String expiryDateIso,
    String status = kIndustrialStatusAtivo,
  }) async {
    await saveBatch(
      catalogItem: catalogItem,
      barcode: barcode,
      name: name,
      brand: brand,
      quantity: quantity,
      expiryDateIso: expiryDateIso,
      status: status,
      batchOrigin: kIndustrialOriginPrateleiraInicial,
      mergeIntoExistingSameDv: true,
    );
  }

  /// Check-in não-destrutivo de Perto de Vencimento:
  /// - Atualiza lastCountedQty + lastCountedAt + quantity sem alterar receivedQty (trava <= receivedQty)
  /// - Opcionalmente avança o passo do pipeline; registra discountEntryQty ao entrar no carrinho/desconto
  /// - Se countedQty == 0, encerra automaticamente como Vendido (0 perda)
  Future<void> recordShelfCheckIn({
    required IndustrialBread batch,
    required int countedQty,
    String? nextStatus,
  }) async {
    final now = DateTime.now();
    final isRec = batch.batchOrigin == kIndustrialOriginRecebimento;
    final maxAllowed = isRec ? (batch.receivedQty ?? batch.initialQty ?? batch.quantity) : 9999;
    final safeCount = countedQty.clamp(0, maxAllowed);

    if (safeCount == 0) {
      await (db.update(db.industrialBreads)..where((t) => t.id.equals(batch.id))).write(
        IndustrialBreadsCompanion(
          quantity: const Value(0),
          lastCountedQty: const Value(0),
          lastCountedAt: Value(now),
          status: const Value(kIndustrialStatusVendido),
          closedAt: Value(now),
          autoClosed: const Value(false),
          updatedAt: Value(now),
        ),
      );
      await NotificationService.instance.rescheduleAll(db);
      return;
    }

    final targetStatus = nextStatus ?? batch.status;
    final enteringDiscount = (targetStatus == kIndustrialStatusCarrinhoPedido ||
            targetStatus == kIndustrialStatusEtiquetado) &&
        batch.discountEntryQty == null;
    final enteringEtiquetado = targetStatus == kIndustrialStatusEtiquetado && batch.reducedAt == null;

    await (db.update(db.industrialBreads)..where((t) => t.id.equals(batch.id))).write(
      IndustrialBreadsCompanion(
        quantity: Value(safeCount),
        lastCountedQty: Value(safeCount),
        lastCountedAt: Value(now),
        status: Value(targetStatus),
        discountEntryQty: enteringDiscount ? Value(safeCount) : const Value.absent(),
        reducedAt: enteringEtiquetado ? Value(_todayIso()) : const Value.absent(),
        updatedAt: Value(now),
      ),
    );
    await NotificationService.instance.rescheduleAll(db);
  }

  /// Avança o lote exatamente 1 etapa no pipeline (Prateleira -> App Interno -> Carrinho -> Etiquetado)
  Future<String?> advancePipelineStep(IndustrialBread batch) async {
    final next = nextIndustrialPipelineStatus(batch.status);
    if (next == null) return null;
    await updateStatus(batch, next);
    return next;
  }

  /// Restaura snapshot anterior de um lote (usado no botão DESFAZER de 30 segundos)
  Future<void> restoreBatchSnapshot(
    IndustrialBread previous, {
    String? deletePerdaEntryId,
  }) async {
    await db.transaction(() async {
      await db.into(db.industrialBreads).insertOnConflictUpdate(
            previous.copyWith(updatedAt: DateTime.now()),
          );
      if (deletePerdaEntryId != null && deletePerdaEntryId.isNotEmpty) {
        await (db.delete(db.industrialPerdaEntries)..where((t) => t.id.equals(deletePerdaEntryId))).go();
      }
    });
    await NotificationService.instance.rescheduleAll(db);
  }

  /// Reabre um lote fechado (inclusive os fechados automaticamente após 48h)
  Future<void> reopenClosedBatch(
    IndustrialBread batch, {
    int? restoreQty,
    String restoreStatus = kIndustrialStatusEtiquetado,
  }) async {
    final safeQty = (restoreQty ?? batch.lastCountedQty ?? batch.receivedQty ?? 1).clamp(1, 9999);
    await (db.update(db.industrialBreads)..where((t) => t.id.equals(batch.id))).write(
      IndustrialBreadsCompanion(
        status: Value(restoreStatus),
        quantity: Value(safeQty),
        closedAt: const Value(null),
        autoClosed: const Value(false),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await NotificationService.instance.rescheduleAll(db);
  }

  /// Registra uma perda exclusiva da seção de Pães Industriais (separada da Padaria Fp)
  Future<String> logIndustrialPerda({
    IndustrialCatalogItem? catalogItem,
    IndustrialBread? fromBatch,
    String? name,
    String? brand,
    String? barcode,
    required int quantity,
    required String cause,
    String? expiryDateIso,
    String? loggedDateIso,
    String? notes,
  }) async {
    if (quantity <= 0) return '';
    final now = DateTime.now();
    final resolvedName = (name ?? fromBatch?.name ?? catalogItem?.name ?? '').trim();
    if (resolvedName.isEmpty) return '';

    final id = _uuid.v4();
    final resolvedBrand = (brand ?? fromBatch?.brand ?? catalogItem?.brand ?? '').trim().toUpperCase();
    final resolvedBarcode = (barcode ?? fromBatch?.barcode ?? catalogItem?.barcode ?? '').trim();
    final cleanNotes = (notes == null || notes.trim().isEmpty) ? null : notes.trim();

    await db.into(db.industrialPerdaEntries).insert(
          IndustrialPerdaEntriesCompanion.insert(
            id: id,
            catalogId: Value(catalogItem?.id ?? fromBatch?.catalogId),
            breadBatchId: Value(fromBatch?.id),
            barcode: Value(resolvedBarcode),
            name: resolvedName,
            brand: Value(resolvedBrand),
            quantity: quantity.clamp(1, 9999),
            cause: Value(cause),
            expiryDate: Value(expiryDateIso ?? fromBatch?.expiryDate),
            loggedDate: loggedDateIso ?? _todayIso(),
            notes: Value(cleanNotes),
            updatedAt: Value(now),
          ),
        );
    return id;
  }

  /// Exclui um registro de Perda Industrial
  Future<void> deleteIndustrialPerda(String id) async {
    await (db.delete(db.industrialPerdaEntries)..where((t) => t.id.equals(id))).go();
  }

  /// Encerra um lote (Vendido 0 perda, Perda Total ou Parcial) preservando receivedQty intacto.
  /// Retorna o ID da IndustrialPerdaEntry criada (se houver) para suportar Undo 30s.
  Future<String?> finalizeBatchOutcome({
    required IndustrialBread batch,
    required int soldQty,
    required int lossQty,
    String lossCause = kIndustrialCauseVencido,
    String? loggedDateIso,
    String? notes,
  }) async {
    final safeSold = soldQty.clamp(0, 9999);
    final safeLoss = lossQty.clamp(0, 9999);
    final now = DateTime.now();
    String? createdPerdaId;

    await db.transaction(() async {
      if (safeLoss == 0) {
        await (db.update(db.industrialBreads)..where((t) => t.id.equals(batch.id))).write(
          IndustrialBreadsCompanion(
            status: const Value(kIndustrialStatusVendido),
            quantity: const Value(0),
            lastCountedQty: const Value(0),
            lastCountedAt: Value(now),
            closedAt: Value(now),
            autoClosed: const Value(false),
            updatedAt: Value(now),
          ),
        );
      } else if (safeSold == 0) {
        await (db.update(db.industrialBreads)..where((t) => t.id.equals(batch.id))).write(
          IndustrialBreadsCompanion(
            status: const Value(kIndustrialStatusRetirado),
            quantity: Value(safeLoss),
            closedAt: Value(now),
            autoClosed: const Value(false),
            updatedAt: Value(now),
          ),
        );
        createdPerdaId = await logIndustrialPerda(
          fromBatch: batch,
          quantity: safeLoss,
          cause: lossCause,
          loggedDateIso: loggedDateIso,
          notes: notes,
        );
      } else {
        await (db.update(db.industrialBreads)..where((t) => t.id.equals(batch.id))).write(
          IndustrialBreadsCompanion(
            status: const Value(kIndustrialStatusVendido),
            quantity: const Value(0),
            closedAt: Value(now),
            autoClosed: const Value(false),
            updatedAt: Value(now),
          ),
        );
        final cleanNote = (notes == null || notes.trim().isEmpty) ? '' : ' • ${notes.trim()}';
        createdPerdaId = await logIndustrialPerda(
          fromBatch: batch,
          quantity: safeLoss,
          cause: lossCause,
          loggedDateIso: loggedDateIso,
          notes: 'Parcial: $safeSold un. vendidas, $safeLoss un. perda$cleanNote',
        );
      }
    });

    await NotificationService.instance.rescheduleAll(db);
    return createdPerdaId;
  }

  /// Filtra lotes ativos vencidos ou vencendo em até [maxDaysAhead] dias
  List<IndustrialBread> filterNearExpiryBatches(
    List<IndustrialBread> all, {
    int maxDaysAhead = 10,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final result = all.where((b) {
      if (isIndustrialBatchClosed(b.status) || b.quantity <= 0) return false;
      final days = _parseIndustrialIso(b.expiryDate).difference(today).inDays;
      return days <= maxDaysAhead;
    }).toList()
      ..sort((a, b) {
        final dvCmp = a.expiryDate.compareTo(b.expiryDate);
        if (dvCmp != 0) return dvCmp;
        final brandCmp = a.brand.compareTo(b.brand);
        if (brandCmp != 0) return brandCmp;
        return a.name.compareTo(b.name);
      });
    return result;
  }

  /// Gera Relatório PDF de Pães Industriais Vencidos e Próximos do Vencimento (Windows & Android)
  Future<String> exportNearExpiryPdfReport({int maxDaysAhead = 10}) async {
    final all = await db.select(db.industrialBreads).get();
    final batches = filterNearExpiryBatches(all, maxDaysAhead: maxDaysAhead);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final brDate = DateFormat('dd/MM/yyyy');
    final brDateTime = DateFormat('dd/MM/yyyy HH:mm');

    int expiredCount = 0;
    int urgentCount = 0;
    int soonCount = 0;
    int totalUnits = 0;

    for (final b in batches) {
      final days = _parseIndustrialIso(b.expiryDate).difference(today).inDays;
      totalUnits += b.quantity;
      if (days < 0) {
        expiredCount++;
      } else if (days <= 3) {
        urgentCount++;
      } else {
        soonCount++;
      }
    }

    String urgencyLabel(int days) {
      if (days < 0) return 'VENCIDO (${days.abs()}d)';
      if (days == 0) return 'VENCE HOJE';
      if (days <= 1) return 'CRITICO (1d)';
      if (days <= 3) return 'URGENTE (${days}d)';
      if (days <= 5) return '3o AVISO (${days}d)';
      if (days <= 7) return '2o AVISO (${days}d)';
      return 'LEVE (${days}d)';
    }

    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(26),
        header: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'PADARIA 511 - PAES INDUSTRIAIS PERTO DE VENCIMENTO',
                  style: pw.TextStyle(
                    fontSize: 13.5,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.red800,
                  ),
                ),
                pw.Text(
                  'Emitido em ${brDateTime.format(now)}',
                  style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
                ),
              ],
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              'Janela: Vencidos e ate $maxDaysAhead dias | '
              'Total: ${batches.length} lote(s) ($totalUnits un.) | '
              'Vencidos: $expiredCount | Critico/Urgente (<=3d): $urgentCount | Avisos (4-10d): $soonCount',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey800),
            ),
            pw.Divider(color: PdfColors.grey400),
          ],
        ),
        build: (ctx) => [
          if (batches.isEmpty)
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 28),
              child: pw.Text(
                'Nenhum lote vencido ou proximo do vencimento (ate $maxDaysAhead dias).',
                style: const pw.TextStyle(fontSize: 11),
              ),
            )
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontSize: 8.8,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.red800),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              cellAlignment: pw.Alignment.centerLeft,
              columnWidths: {
                0: const pw.FixedColumnWidth(76),
                1: const pw.FixedColumnWidth(60),
                2: const pw.FlexColumnWidth(2.0),
                3: const pw.FixedColumnWidth(72),
                4: const pw.FixedColumnWidth(36),
                5: const pw.FixedColumnWidth(56),
                6: const pw.FlexColumnWidth(1.4),
              },
              headers: const ['Urgencia', 'Marca', 'Produto', 'EAN', 'Qtd', 'DV', 'Etapa'],
              data: batches.map((b) {
                final exp = _parseIndustrialIso(b.expiryDate);
                final days = exp.difference(today).inDays;
                final stageLabel = kIndustrialPipelineLabels[b.status] ?? b.status;
                return [
                  urgencyLabel(days),
                  b.brand.isEmpty ? '-' : b.brand,
                  b.name,
                  b.barcode.isEmpty ? '-' : b.barcode,
                  '${b.quantity}',
                  brDate.format(exp),
                  stageLabel,
                ];
              }).toList(),
            ),
          pw.SizedBox(height: 22),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Loja 511 - Controle de Validade (DV)',
                style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              ),
              pw.Text(
                'Conferencia: _____________________________',
                style: const pw.TextStyle(fontSize: 9),
              ),
            ],
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    final fileName = 'industriais_vencimento_${DateFormat('yyyy-MM-dd_HHmm').format(now)}.pdf';

    Directory targetDir;
    if (Platform.isAndroid) {
      final publicDownloads = Directory('/storage/emulated/0/Download');
      if (await publicDownloads.exists()) {
        targetDir = publicDownloads;
      } else {
        final docs = await getApplicationDocumentsDirectory();
        targetDir = Directory(p.join(docs.path, 'padaria_511', 'relatorios_pdf'));
      }
    } else {
      final downloads = await getDownloadsDirectory();
      targetDir = downloads ??
          Directory(p.join((await getApplicationDocumentsDirectory()).path, 'padaria_511', 'relatorios_pdf'));
    }

    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    String savedPath = fileName;
    try {
      final outFile = File(p.join(targetDir.path, fileName));
      await outFile.writeAsBytes(bytes);
      savedPath = outFile.path;
    } catch (_) {
      final docs = await getApplicationDocumentsDirectory();
      final fallbackDir = Directory(p.join(docs.path, 'padaria_511', 'relatorios_pdf'));
      if (!await fallbackDir.exists()) await fallbackDir.create(recursive: true);
      final outFile = File(p.join(fallbackDir.path, fileName));
      await outFile.writeAsBytes(bytes);
      savedPath = outFile.path;
    }

    await Printing.layoutPdf(
      name: fileName,
      onLayout: (format) async => bytes,
    );

    return savedPath;
  }

  /// Busca produto no catálogo industrial pelo código de barras (EAN)
  Future<IndustrialCatalogItem?> findCatalogByBarcode(String barcode) async {
    final clean = barcode.trim();
    if (clean.isEmpty) return null;
    final rows = await (db.select(db.industrialCatalog)
          ..where((t) => t.barcode.equals(clean) & t.isActive.equals(true)))
        .get();
    return rows.isEmpty ? null : rows.first;
  }

  /// Cria ou edita um produto permanente no Catálogo Industrial
  Future<IndustrialCatalogItem> saveCatalogItem({
    String? existingId,
    required String name,
    required String brand,
    String barcode = '',
  }) async {
    final now = DateTime.now();
    final cleanName = name.trim();
    final cleanBrand = brand.trim().toUpperCase();
    final cleanBarcode = barcode.trim();

    if (existingId == null) {
      final all = await db.select(db.industrialCatalog).get();
      for (final c in all) {
        final sameEan = cleanBarcode.isNotEmpty && c.barcode.trim() == cleanBarcode;
        final sameIdentity = c.brand.trim().toUpperCase() == cleanBrand &&
            c.name.trim().toLowerCase() == cleanName.toLowerCase();
        if (sameEan || sameIdentity) {
          await (db.update(db.industrialCatalog)..where((t) => t.id.equals(c.id))).write(
            IndustrialCatalogCompanion(
              name: Value(cleanName),
              brand: Value(cleanBrand),
              barcode: Value(cleanBarcode.isNotEmpty ? cleanBarcode : c.barcode),
              isActive: const Value(true),
              updatedAt: Value(now),
            ),
          );
          return (await (db.select(db.industrialCatalog)..where((t) => t.id.equals(c.id))).getSingle());
        }
      }

      final id = _uuid.v4();
      await db.into(db.industrialCatalog).insert(
            IndustrialCatalogCompanion.insert(
              id: id,
              barcode: Value(cleanBarcode),
              name: cleanName,
              brand: Value(cleanBrand),
              isActive: const Value(true),
              updatedAt: Value(now),
            ),
          );
      return (await (db.select(db.industrialCatalog)..where((t) => t.id.equals(id))).getSingle());
    } else {
      await db.transaction(() async {
        await (db.update(db.industrialCatalog)..where((t) => t.id.equals(existingId))).write(
          IndustrialCatalogCompanion(
            barcode: Value(cleanBarcode),
            name: Value(cleanName),
            brand: Value(cleanBrand),
            isActive: const Value(true),
            updatedAt: Value(now),
          ),
        );
        await (db.update(db.industrialBreads)..where((t) => t.catalogId.equals(existingId))).write(
          IndustrialBreadsCompanion(
            barcode: Value(cleanBarcode),
            name: Value(cleanName),
            brand: Value(cleanBrand),
            updatedAt: Value(now),
          ),
        );
      });
      return (await (db.select(db.industrialCatalog)..where((t) => t.id.equals(existingId))).getSingle());
    }
  }

  Future<void> linkBarcodeToCatalogItem(String catalogId, String barcode) async {
    final clean = barcode.trim();
    if (clean.isEmpty) return;
    final now = DateTime.now();
    await db.transaction(() async {
      await (db.update(db.industrialCatalog)..where((t) => t.id.equals(catalogId))).write(
        IndustrialCatalogCompanion(
          barcode: Value(clean),
          updatedAt: Value(now),
        ),
      );
      await (db.update(db.industrialBreads)..where((t) => t.catalogId.equals(catalogId))).write(
        IndustrialBreadsCompanion(
          barcode: Value(clean),
          updatedAt: Value(now),
        ),
      );
    });
  }

  Future<void> deleteCatalogItem(String id) async {
    await (db.update(db.industrialCatalog)..where((t) => t.id.equals(id))).write(
      IndustrialCatalogCompanion(
        isActive: const Value(false),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<IndustrialBread?> findDuplicateActiveBatch({
    String? catalogId,
    required String name,
    required String brand,
    required String expiryDateIso,
    String? excludeBatchId,
    String? onlyOrigin,
  }) async {
    final cleanBrand = brand.trim().toUpperCase();
    final cleanName = name.trim().toLowerCase();
    final rows = await (db.select(db.industrialBreads)
          ..where((t) =>
              t.expiryDate.equals(expiryDateIso) &
              t.status.isNotIn(const [kIndustrialStatusRetirado, kIndustrialStatusVendido])))
        .get();

    for (final b in rows) {
      if (excludeBatchId != null && b.id == excludeBatchId) continue;
      if (onlyOrigin != null && b.batchOrigin != onlyOrigin) continue;
      final sameCatalog = catalogId != null && catalogId.isNotEmpty && b.catalogId == catalogId;
      final sameNameBrand =
          b.brand.trim().toUpperCase() == cleanBrand && b.name.trim().toLowerCase() == cleanName;
      if (sameCatalog || sameNameBrand) {
        return b;
      }
    }
    return null;
  }

  Future<void> saveBatch({
    String? existingBatchId,
    IndustrialCatalogItem? catalogItem,
    required String barcode,
    required String name,
    required String brand,
    required int quantity,
    required String expiryDateIso,
    String status = kIndustrialStatusAtivo,
    String? batchOrigin,
    String? receivedDateIso,
    int? receivedQty,
    bool mergeIntoExistingSameDv = false,
  }) async {
    final now = DateTime.now();
    final safeQty = quantity.clamp(0, 9999);
    final effectiveOrigin = batchOrigin ?? kIndustrialOriginPrateleiraInicial;

    final cat = catalogItem ??
        await saveCatalogItem(
          name: name,
          brand: brand,
          barcode: barcode,
        );

    if (existingBatchId == null && mergeIntoExistingSameDv) {
      final dup = await findDuplicateActiveBatch(
        catalogId: cat.id,
        name: cat.name,
        brand: cat.brand,
        expiryDateIso: expiryDateIso,
        onlyOrigin: effectiveOrigin,
      );
      if (dup != null) {
        final nextRec = effectiveOrigin == kIndustrialOriginRecebimento
            ? ((dup.receivedQty ?? dup.initialQty ?? dup.quantity) + safeQty).clamp(1, 9999)
            : dup.receivedQty;
        await (db.update(db.industrialBreads)..where((t) => t.id.equals(dup.id))).write(
          IndustrialBreadsCompanion(
            quantity: Value((dup.quantity + safeQty).clamp(0, 9999)),
            initialQty: Value(((dup.initialQty ?? dup.quantity) + safeQty).clamp(0, 9999)),
            receivedQty: Value(nextRec),
            updatedAt: Value(now),
          ),
        );
        await NotificationService.instance.rescheduleAll(db);
        return;
      }
    }

    if (existingBatchId == null) {
      final isRec = effectiveOrigin == kIndustrialOriginRecebimento;
      final recQtyVal = isRec ? (receivedQty ?? safeQty).clamp(1, 9999) : null;
      await db.into(db.industrialBreads).insert(
            IndustrialBreadsCompanion.insert(
              id: _uuid.v4(),
              catalogId: Value(cat.id),
              barcode: cat.barcode,
              name: cat.name,
              brand: Value(cat.brand),
              quantity: safeQty,
              initialQty: Value(safeQty),
              expiryDate: expiryDateIso,
              status: Value(status),
              reducedAt: Value(status == kIndustrialStatusEtiquetado ? _todayIso() : null),
              batchOrigin: Value(effectiveOrigin),
              receivedDate: Value(isRec ? (receivedDateIso ?? _todayIso()) : null),
              receivedQty: Value(recQtyVal),
              discountEntryQty: Value(
                (status == kIndustrialStatusCarrinhoPedido || status == kIndustrialStatusEtiquetado)
                    ? safeQty
                    : null,
              ),
              updatedAt: Value(now),
            ),
          );
    } else {
      final current =
          await (db.select(db.industrialBreads)..where((t) => t.id.equals(existingBatchId))).getSingleOrNull();
      final enteringReduced = status == kIndustrialStatusEtiquetado && current?.reducedAt == null;
      final enteringDiscount = (status == kIndustrialStatusCarrinhoPedido ||
              status == kIndustrialStatusEtiquetado) &&
          current?.discountEntryQty == null;

      await (db.update(db.industrialBreads)..where((t) => t.id.equals(existingBatchId))).write(
        IndustrialBreadsCompanion(
          catalogId: Value(cat.id),
          barcode: Value(cat.barcode),
          name: Value(cat.name),
          brand: Value(cat.brand),
          quantity: Value(safeQty),
          expiryDate: Value(expiryDateIso),
          status: Value(status),
          batchOrigin: batchOrigin != null ? Value(batchOrigin) : const Value.absent(),
          receivedDate: receivedDateIso != null ? Value(receivedDateIso) : const Value.absent(),
          receivedQty: receivedQty != null ? Value(receivedQty.clamp(1, 9999)) : const Value.absent(),
          discountEntryQty: enteringDiscount ? Value(safeQty) : const Value.absent(),
          reducedAt: enteringReduced ? Value(_todayIso()) : const Value.absent(),
          updatedAt: Value(now),
        ),
      );
    }

    await NotificationService.instance.rescheduleAll(db);
  }

  Future<void> saveBread({
    String? existingId,
    required String barcode,
    required String name,
    required String brand,
    required int quantity,
    required String expiryDateIso,
    String status = kIndustrialStatusAtivo,
  }) {
    return saveBatch(
      existingBatchId: existingId,
      barcode: barcode,
      name: name,
      brand: brand,
      quantity: quantity,
      expiryDateIso: expiryDateIso,
      status: status,
      mergeIntoExistingSameDv: existingId == null,
    );
  }

  Future<void> adjustQuantity(IndustrialBread item, int delta) async {
    final maxAllowed = item.batchOrigin == kIndustrialOriginRecebimento
        ? (item.receivedQty ?? item.initialQty ?? 9999)
        : 9999;
    final nextQty = (item.quantity + delta).clamp(0, maxAllowed);
    final now = DateTime.now();
    await (db.update(db.industrialBreads)..where((t) => t.id.equals(item.id))).write(
      IndustrialBreadsCompanion(
        quantity: Value(nextQty),
        lastCountedQty: Value(nextQty),
        lastCountedAt: Value(now),
        updatedAt: Value(now),
      ),
    );
    await NotificationService.instance.rescheduleAll(db);
  }

  Future<void> updateStatus(IndustrialBread item, String newStatus) async {
    final normalized = switch (newStatus) {
      'no_carrinho' => kIndustrialStatusCarrinhoPedido,
      'reduzido' => kIndustrialStatusEtiquetado,
      _ => newStatus,
    };
    final enteringReduced = normalized == kIndustrialStatusEtiquetado && item.reducedAt == null;
    final enteringDiscount = (normalized == kIndustrialStatusCarrinhoPedido ||
            normalized == kIndustrialStatusEtiquetado) &&
        item.discountEntryQty == null;

    await (db.update(db.industrialBreads)..where((t) => t.id.equals(item.id))).write(
      IndustrialBreadsCompanion(
        status: Value(normalized),
        discountEntryQty: enteringDiscount ? Value(item.lastCountedQty ?? item.quantity) : const Value.absent(),
        reducedAt: enteringReduced ? Value(_todayIso()) : const Value.absent(),
        updatedAt: Value(DateTime.now()),
      ),
    );
    await NotificationService.instance.rescheduleAll(db);
  }

  Future<void> deleteBread(String id) async {
    await (db.delete(db.industrialBreads)..where((t) => t.id.equals(id))).go();
    await NotificationService.instance.rescheduleAll(db);
  }
}
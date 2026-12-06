import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/inventory_service.dart';
import '../../../domain/services/production_service.dart';
import '../../shared/confirm_delete_dialog.dart';

class PerdaScreen extends ConsumerStatefulWidget {
  const PerdaScreen({super.key});

  @override
  ConsumerState<PerdaScreen> createState() => _PerdaScreenState();
}

class _PerdaScreenState extends ConsumerState<PerdaScreen> {
  DateTime _loggedDate = DateTime.now();
  bool _showAllCatalog = false;
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickLoggedDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _loggedDate,
      firstDate: now.subtract(const Duration(days: 7)),
      lastDate: now,
      locale: const Locale('pt', 'BR'),
    );
    if (picked != null && mounted) {
      setState(() => _loggedDate = picked);
    }
  }

  Future<void> _showLogPerdaDialog({
    required Product product,
    required String defaultOriginDateIso,
    required List<OpenPackage> productOpenPackages,
    int? maxCap,
  }) async {
    final qtyCtrl = TextEditingController(text: '1');
    final notesCtrl = TextEditingController();
    String cause = kCauseVencida;
    DateTime originDate = parseIsoDate(defaultOriginDateIso);
    DateTime causeDate = _loggedDate;
    final activeOpens = productOpenPackages.where((o) => !o.isFinished).toList();
    String? selectedOpenPkgId = activeOpens.isNotEmpty
        ? activeOpens.first.id
        : (productOpenPackages.isNotEmpty ? productOpenPackages.first.id : null);
    final fmt = DateFormat('dd/MM/yyyy');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final qty = int.tryParse(qtyCtrl.text) ?? 0;
          final isExpiration = cause == kCauseVencida;
          final isDefect = cause == kCauseDefeito;
          final effectiveIso = formatIsoDate(isExpiration ? originDate : causeDate);
          final capApplies = maxCap != null && effectiveIso == defaultOriginDateIso;
          final exceedsCap = capApplies && qty > maxCap;

          return AlertDialog(
            title: const Text('Registrar Perda'),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${product.scaleCode} | ${product.name} | ${product.brand}',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    const SizedBox(height: 12),
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Causa da Perda',
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: cause,
                          isExpanded: true,
                          items: kPerdaCauses
                              .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                              .toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            setDialogState(() {
                              cause = v;
                              if (cause == kCauseVencida) {
                                originDate = parseIsoDate(defaultOriginDateIso);
                              } else {
                                causeDate = _loggedDate;
                              }
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            isExpiration
                                ? 'Fornada de origem: ${fmt.format(originDate)}'
                                : 'Data da causa/evento: ${fmt.format(causeDate)}',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                        OutlinedButton(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: isExpiration ? originDate : causeDate,
                              firstDate: _loggedDate.subtract(const Duration(days: 7)),
                              lastDate: _loggedDate,
                              locale: const Locale('pt', 'BR'),
                            );
                            if (picked != null) {
                              setDialogState(() {
                                if (isExpiration) {
                                  originDate = picked;
                                } else {
                                  causeDate = picked;
                                }
                              });
                            }
                          },
                          child: Text(isExpiration ? 'Alterar Origem' : 'Alterar Data'),
                        ),
                      ],
                    ),
                    if (isDefect && productOpenPackages.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Pacote Aberto (Rastreio de Lote CD)',
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String?>(
                            value: selectedOpenPkgId,
                            isExpanded: true,
                            items: [
                              ...productOpenPackages.map(
                                (pkg) => DropdownMenuItem<String?>(
                                  value: pkg.id,
                                  child: Text(
                                    'Aberto ${fmt.format(pkg.openedAt)} • ${pkg.cdReceivedDate ?? "CD s/ data"}'
                                    '${pkg.isFinished ? " (Finalizado)" : ""}',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12.5),
                                  ),
                                ),
                              ),
                              const DropdownMenuItem<String?>(
                                value: null,
                                child: Text('Sem vínculo a pacote aberto'),
                              ),
                            ],
                            onChanged: (v) => setDialogState(() => selectedOpenPkgId = v),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextField(
                      controller: qtyCtrl,
                      keyboardType: TextInputType.number,
                      autofocus: true,
                      onChanged: (_) => setDialogState(() {}),
                      decoration: InputDecoration(
                        labelText: capApplies
                            ? 'Quantidade descartada (máx. $maxCap pct) *'
                            : 'Quantidade descartada (pacotes) *',
                        errorText: exceedsCap ? 'Não pode exceder a fornada restante ($maxCap pct)' : null,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesCtrl,
                      decoration: InputDecoration(
                        labelText: cause == 'Outro' ? 'Descreva o motivo *' : 'Observação (opcional)',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancelar'),
              ),
              FilledButton.icon(
                onPressed: (qty > 0 && !exceedsCap)
                    ? () async {
                        if (cause == 'Outro' && notesCtrl.text.trim().isEmpty) return;
                        await ref.read(productionServiceProvider).logPerda(
                              product: product,
                              originDateIso: formatIsoDate(isExpiration ? originDate : causeDate),
                              loggedDateIso: formatIsoDate(_loggedDate),
                              causeDateIso: formatIsoDate(isExpiration ? _loggedDate : causeDate),
                              openPackageId: isDefect ? selectedOpenPkgId : null,
                              retailPacksQty: qty,
                              cause: cause,
                              notes: notesCtrl.text,
                            );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Perda registrada: $qty pct de ${product.name} ($cause).'),
                              backgroundColor: AppColors.warning,
                            ),
                          );
                        }
                      }
                    : null,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Confirmar Perda'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loggedDateIso = formatIsoDate(_loggedDate);
    final dateFmt = DateFormat('dd/MM/yyyy (EEEE)', 'pt_BR');
    final shortFmt = DateFormat('dd/MM');

    final productsAsync = ref.watch(productsStreamProvider);
    final allFornadasAsync = ref.watch(allFornadaStreamProvider);
    final allPerdasAsync = ref.watch(allPerdaStreamProvider);
    final allOpenPkgs = ref.watch(allOpenPackagesStreamProvider).valueOrNull ?? [];
    final todayPerdasAsync = ref.watch(perdaByLoggedDateProvider(loggedDateIso));

    final openByProd = <String, List<OpenPackage>>{};
    for (final pkg in allOpenPkgs) {
      openByProd.putIfAbsent(pkg.productId, () => []).add(pkg);
    }

    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                const Icon(Icons.delete_outline, size: 18, color: AppColors.danger),
                const SizedBox(width: 10),
                Text(
                  'Data do Descarte: ${dateFmt.format(_loggedDate)}',
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: _pickLoggedDate,
                  child: const Text('Alterar Data'),
                ),
                const Spacer(),
                FilterChip(
                  label: const Text('Mostrar todos os produtos'),
                  selected: _showAllCatalog,
                  onSelected: (val) => setState(() => _showAllCatalog = val),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Esquerda: Fornadas recentes elegíveis (ou catálogo completo)
              Expanded(
                flex: 3,
                child: productsAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('Erro: $e')),
                  data: (products) {
                    final prodMap = {for (final p in products) p.id: p};
                    final allFornadas = allFornadasAsync.valueOrNull ?? [];
                    final allPerdas = allPerdasAsync.valueOrNull ?? [];
                    final query = _searchCtrl.text.trim().toLowerCase();

                    final cutoff = _loggedDate.subtract(const Duration(days: 4));
                    final groupedFornadas = <String, int>{};

                    for (final f in allFornadas) {
                      final fDate = parseIsoDate(f.entryDate);
                      if (fDate.isAfter(_loggedDate) || fDate.isBefore(cutoff)) continue;
                      final key = '${f.productId}|${f.entryDate}';
                      groupedFornadas[key] = (groupedFornadas[key] ?? 0) + f.retailPacksQty;
                    }

                    final lostByKey = <String, int>{};
                    for (final p in allPerdas) {
                      final key = '${p.productId}|${p.originDate}';
                      lostByKey[key] = (lostByKey[key] ?? 0) + p.retailPacksQty;
                    }

                    final eligible = <EligiblePerdaBatch>[];
                    for (final entry in groupedFornadas.entries) {
                      final parts = entry.key.split('|');
                      final prod = prodMap[parts[0]];
                      if (prod == null) continue;
                      final originDate = parts[1];
                      final lost = lostByKey[entry.key] ?? 0;

                      if (query.isNotEmpty) {
                        final hay = '${prod.scaleCode} ${prod.name} ${prod.brand}'.toLowerCase();
                        if (!hay.contains(query)) continue;
                      }

                      eligible.add(
                        EligiblePerdaBatch(
                          product: prod,
                          originDate: originDate,
                          fornadaPacks: entry.value,
                          alreadyLostPacks: lost,
                        ),
                      );
                    }

                    eligible.sort((a, b) {
                      final dateCmp = b.originDate.compareTo(a.originDate);
                      if (dateCmp != 0) return dateCmp;
                      return a.product.name.compareTo(b.product.name);
                    });

                    final catalogList = products.where((p) {
                      if (!p.isActive) return false;
                      if (query.isEmpty) return true;
                      return '${p.scaleCode} ${p.name} ${p.brand}'.toLowerCase().contains(query);
                    }).toList();

                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              controller: _searchCtrl,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(
                                hintText: 'Filtrar por Código Balança, Nome ou Marca...',
                                prefixIcon: Icon(Icons.search, size: 20),
                                border: OutlineInputBorder(),
                                isDense: true,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _showAllCatalog
                                  ? 'Catálogo Completo (Modo Livre)'
                                  : 'Fornadas Recentes Elegíveis para Descarte (últimos 4 dias)',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const Divider(height: 16),
                            Expanded(
                              child: _showAllCatalog
                                  ? ListView.separated(
                                      itemCount: catalogList.length,
                                      separatorBuilder: (context, index) => const Divider(height: 1),
                                      itemBuilder: (context, index) {
                                        final prod = catalogList[index];
                                        return ListTile(
                                          dense: true,
                                          title: Text('${prod.scaleCode} | ${prod.name}'),
                                          subtitle: Text(prod.brand),
                                          trailing: OutlinedButton(
                                            onPressed: () => _showLogPerdaDialog(
                                              product: prod,
                                              defaultOriginDateIso: formatIsoDate(
                                                _loggedDate.subtract(const Duration(days: 1)),
                                              ),
                                              productOpenPackages: openByProd[prod.id] ?? [],
                                            ),
                                            child: const Text('Lançar Perda'),
                                          ),
                                        );
                                      },
                                    )
                                  : eligible.isEmpty
                                      ? const Center(
                                          child: Text(
                                            'Nenhuma fornada recente encontrada.\nLance uma Fornada ou ative "Mostrar todos os produtos".',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(color: AppColors.textSecondary),
                                          ),
                                        )
                                      : ListView.separated(
                                          itemCount: eligible.length,
                                          separatorBuilder: (context, index) => const Divider(height: 1),
                                          itemBuilder: (context, index) {
                                            final item = eligible[index];
                                            final originDt = parseIsoDate(item.originDate);
                                            return ListTile(
                                              dense: true,
                                              leading: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: AppColors.background,
                                                  borderRadius: BorderRadius.circular(4),
                                                  border: Border.all(color: AppColors.border),
                                                ),
                                                child: Text(
                                                  shortFmt.format(originDt),
                                                  style: const TextStyle(
                                                    fontFamily: 'Consolas',
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ),
                                              title: Text(
                                                '${item.product.scaleCode} | ${item.product.name} | ${item.product.brand}',
                                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                              ),
                                              subtitle: Text(
                                                'Fornada: ${item.fornadaPacks} pct • Já perdido: ${item.alreadyLostPacks} pct • Restante: ${item.remainingPacks} pct',
                                                style: const TextStyle(fontSize: 12),
                                              ),
                                              trailing: FilledButton(
                                                onPressed: item.remainingPacks > 0
                                                    ? () => _showLogPerdaDialog(
                                                          product: item.product,
                                                          defaultOriginDateIso: item.originDate,
                                                          productOpenPackages: openByProd[item.product.id] ?? [],
                                                          maxCap: item.remainingPacks,
                                                        )
                                                    : null,
                                                child: const Text('Perda'),
                                              ),
                                            );
                                          },
                                        ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 16),

              // Direita: Perdas lançadas nesta data
              Expanded(
                flex: 2,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Perdas Registradas na Data', style: Theme.of(context).textTheme.titleMedium),
                        const Divider(height: 18),
                        Expanded(
                          child: todayPerdasAsync.when(
                            loading: () => const Center(child: CircularProgressIndicator()),
                            error: (e, _) => Text('Erro: $e'),
                            data: (perdas) {
                              final products = productsAsync.valueOrNull ?? [];
                              final prodMap = {for (final p in products) p.id: p};

                              if (perdas.isEmpty) {
                                return const Center(
                                  child: Text(
                                    'Nenhuma perda registrada nesta data.',
                                    style: TextStyle(color: AppColors.textSecondary),
                                  ),
                                );
                              }

                              return ListView.separated(
                                itemCount: perdas.length,
                                separatorBuilder: (context, index) => const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final entry = perdas[index];
                                  final prod = prodMap[entry.productId];
                                  final origFmt = shortFmt.format(parseIsoDate(entry.originDate));

                                  return ListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(
                                      '${prod?.scaleCode ?? ""} ${prod?.name ?? "Produto"}',
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                    ),
                                    subtitle: Text(
                                      '${entry.cause == kCauseVencida ? "Fornada" : "Data"} $origFmt • ${entry.cause}${entry.notes != null ? " (${entry.notes})" : ""}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '-${entry.retailPacksQty} pct',
                                          style: const TextStyle(
                                            color: AppColors.danger,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Excluir perda',
                                          visualDensity: VisualDensity.compact,
                                          onPressed: () async {
                                            final ok = await confirmDeleteDialog(
                                              context,
                                              title: 'Remover Perda?',
                                              message:
                                                  'Deseja remover este registro de perda (-${entry.retailPacksQty} pct de ${prod?.name ?? "Produto"})?',
                                            );
                                            if (ok) {
                                              await ref
                                                  .read(productionServiceProvider)
                                                  .deletePerdaEntry(entry.id);
                                            }
                                          },
                                          icon: const Icon(Icons.delete_outline,
                                              size: 17, color: AppColors.danger),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
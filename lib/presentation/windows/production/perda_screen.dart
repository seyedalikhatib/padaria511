import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/database/app_database.dart';
import '../../../domain/services/inventory_service.dart';
import '../../../domain/services/production_service.dart';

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

  String _fmtIsoToBr(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    return DateFormat('dd/MM/yyyy').format(dt);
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
    if (picked != null) {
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

    // Pré-seleciona o pacote aberto ativo mais recente caso escolha "Defeito de fabricação"
    final activeOpens = productOpenPackages.where((o) => !o.isFinished).toList();
    String? selectedOpenPackageId = activeOpens.isNotEmpty
        ? activeOpens.first.id
        : (productOpenPackages.isNotEmpty ? productOpenPackages.first.id : null);

    final fmt = DateFormat('dd/MM/yyyy');

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final isExpiration = cause == kCauseVencida;
          final isQualityDefect = cause == kCauseDefeito;

          final qty = int.tryParse(qtyCtrl.text) ?? 0;
          // Só aplica o limite de lote se a data vinculada corresponder ao lote clicado
          final effectiveDateIso = formatIsoDate(isExpiration ? originDate : causeDate);
          final capApplies = maxCap != null && effectiveDateIso == defaultOriginDateIso;
          final exceedsCap = capApplies && qty > maxCap;

          OpenPackage? selectedPkg;
          if (selectedOpenPackageId != null) {
            for (final pkg in productOpenPackages) {
              if (pkg.id == selectedOpenPackageId) {
                selectedPkg = pkg;
                break;
              }
            }
          }

          return AlertDialog(
            title: const Text('Registrar Perda'),
            content: SizedBox(
              width: 500,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${product.scaleCode} | ${product.name} | ${product.brand}',
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    const SizedBox(height: 14),

                    // Causa da Perda primeiro (define a regra de data e rastreio)
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Causa da Perda *',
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
                                // Causas não-vencimento vinculam-se à data da causa (perda do dia assado)
                                causeDate = _loggedDate;
                              }
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Regra de Data dinâmica conforme a causa
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isExpiration
                                      ? 'Fornada de origem (Vencimento): ${fmt.format(originDate)}'
                                      : 'Data da Causa / Dia Assado: ${fmt.format(causeDate)}',
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isExpiration
                                      ? 'Desconta da Fornada original para cálculo da Venda.'
                                      : 'Registra a perda diretamente no dia em que a causa ocorreu.',
                                  style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: () async {
                              final current = isExpiration ? originDate : causeDate;
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: current,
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
                            child: const Text('Alterar Data'),
                          ),
                        ],
                      ),
                    ),

                    // Vínculo obrigatório/recomendado de Pacote Aberto -> CD para Defeito de fabricação
                    if (isQualityDefect) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.infoSoft,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.info),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.local_shipping_outlined, size: 17, color: AppColors.info),
                                SizedBox(width: 6),
                                Text(
                                  'Rastreio de Qualidade (Pacote Aberto → CD)',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.info,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (productOpenPackages.isEmpty)
                              const Text(
                                'Nenhum pacote aberto encontrado para este produto no Inventário. Abra o pacote no Inventário (com data do CD) para habilitar o rastreio completo.',
                                style: TextStyle(fontSize: 12, color: AppColors.warning, fontWeight: FontWeight.w600),
                              )
                            else ...[
                              InputDecorator(
                                decoration: const InputDecoration(
                                  labelText: 'Pacote Aberto com Defeito',
                                  filled: true,
                                  fillColor: AppColors.surface,
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String?>(
                                    value: selectedOpenPackageId,
                                    isExpanded: true,
                                    items: [
                                      ...productOpenPackages.map((pkg) {
                                        final statusTag = pkg.isFinished ? '[Finalizado]' : '[Aberto]';
                                        final cdText = pkg.cdReceivedDate != null
                                            ? 'CD ${_fmtIsoToBr(pkg.cdReceivedDate!)}'
                                            : 'CD não informado';
                                        return DropdownMenuItem<String?>(
                                          value: pkg.id,
                                          child: Text(
                                            '$statusTag Aberto ${fmt.format(pkg.openedAt)} • $cdText',
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 12.5),
                                          ),
                                        );
                                      }),
                                      const DropdownMenuItem<String?>(
                                        value: null,
                                        child: Text('Sem vínculo de pacote aberto'),
                                      ),
                                    ],
                                    onChanged: (v) => setDialogState(() => selectedOpenPackageId = v),
                                  ),
                                ),
                              ),
                              if (selectedPkg != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  selectedPkg.cdReceivedDate != null
                                      ? 'Rastreio confirmado: pacote recebido do CD em ${_fmtIsoToBr(selectedPkg.cdReceivedDate!)}.'
                                      : 'Atenção: data de recebimento do CD ainda não informada neste pacote (edite em Inventário → Pacotes Abertos).',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: selectedPkg.cdReceivedDate != null ? AppColors.success : AppColors.warning,
                                  ),
                                ),
                              ],
                            ],
                          ],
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
                        labelText: cause == 'Outro'
                            ? 'Descreva o motivo *'
                            : isQualityDefect
                                ? 'Detalhes do defeito (opcional)'
                                : 'Observação (opcional)',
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
                              originDateIso: formatIsoDate(originDate),
                              loggedDateIso: formatIsoDate(_loggedDate),
                              causeDateIso: formatIsoDate(isExpiration ? _loggedDate : causeDate),
                              openPackageId: isQualityDefect ? selectedOpenPackageId : null,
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
    final allOpenPackagesAsync = ref.watch(allOpenPackagesStreamProvider);
    final todayPerdasAsync = ref.watch(perdaByLoggedDateProvider(loggedDateIso));

    final allOpenPackages = allOpenPackagesAsync.valueOrNull ?? [];
    final openPkgById = {for (final pkg in allOpenPackages) pkg.id: pkg};
    final openPkgsByProduct = <String, List<OpenPackage>>{};
    for (final pkg in allOpenPackages) {
      openPkgsByProduct.putIfAbsent(pkg.productId, () => []).add(pkg);
    }

    return Column(
      children: [
        // Barra superior da tela de Perda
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
              // Esquerda: Fornadas recentes elegíveis (ou catálogo completo se "Mostrar todos")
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

                    // Agrupa fornadas nos últimos 4 dias até a data de descarte
                    final cutoff = _loggedDate.subtract(const Duration(days: 4));
                    final groupedFornadas = <String, int>{}; // "productId|originDate" -> packs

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
                                              productOpenPackages: openPkgsByProduct[prod.id] ?? [],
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
                                                          productOpenPackages:
                                                              openPkgsByProduct[item.product.id] ?? [],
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
                                  final isExp = entry.cause == kCauseVencida;
                                  final dateTag = isExp
                                      ? 'Fornada ${shortFmt.format(parseIsoDate(entry.originDate))}'
                                      : 'Dia da causa ${shortFmt.format(parseIsoDate(entry.causeDate ?? entry.originDate))}';
                                  final linkedPkg =
                                      entry.openPackageId != null ? openPkgById[entry.openPackageId!] : null;

                                  return ListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    title: Text(
                                      '${prod?.scaleCode ?? ""} ${prod?.name ?? "Produto"}',
                                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '$dateTag • ${entry.cause}${entry.notes != null ? " (${entry.notes})" : ""}',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                        if (entry.cause == kCauseDefeito)
                                          Text(
                                            linkedPkg != null
                                                ? 'Pacote aberto ${shortFmt.format(linkedPkg.openedAt)} • ${linkedPkg.cdReceivedDate != null ? "CD ${_fmtIsoToBr(linkedPkg.cdReceivedDate!)}" : "CD não informado"}'
                                                : 'Pacote aberto não vinculado',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: linkedPkg?.cdReceivedDate != null
                                                  ? AppColors.info
                                                  : AppColors.warning,
                                            ),
                                          ),
                                      ],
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
                                          onPressed: () => ref
                                              .read(productionServiceProvider)
                                              .deletePerdaEntry(entry.id),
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
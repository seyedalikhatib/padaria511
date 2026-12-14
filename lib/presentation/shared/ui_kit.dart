import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';

/// Exibe SnackBar flutuante com botão DESFAZER por 30 segundos para ações rápidas de piso
void showUndoSnackBar(
  BuildContext context, {
  required String message,
  required Future<void> Function() onUndo,
  String undoConfirmedMessage = 'Ação desfeita.',
  Color backgroundColor = AppColors.sidebarBg,
  Duration duration = const Duration(seconds: 30),
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        message,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Colors.white),
      ),
      backgroundColor: backgroundColor,
      behavior: SnackBarBehavior.floating,
      duration: duration,
      margin: const EdgeInsets.fromLTRB(
        AppLayout.mobileHorizontalPadding,
        0,
        AppLayout.mobileHorizontalPadding,
        12,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      action: SnackBarAction(
        label: 'DESFAZER',
        textColor: const Color(0xFFFDE047),
        onPressed: () async {
          HapticFeedback.mediumImpact();
          await onUndo();
          messenger.hideCurrentSnackBar();
          messenger.showSnackBar(
            SnackBar(
              content: Text(undoConfirmedMessage),
              backgroundColor: AppColors.info,
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 3),
            ),
          );
        },
      ),
    ),
  );
}

/// Barra visual compacta de 4 etapas para o fluxo de Pães Industriais
/// (0=Prateleira, 1=App Interno, 2=Carrinho+Desconto, 3=Etiquetado)
class AppPipelineProgress extends StatelessWidget {
  final int currentStep; // 0..3
  final List<String> stepLabels;
  final Color activeColor;

  const AppPipelineProgress({
    super.key,
    required this.currentStep,
    this.stepLabels = const [
      'Prateleira',
      'App Interno',
      'Carrinho + Desc.',
      'Etiquetado',
    ],
    this.activeColor = AppColors.info,
  });

  @override
  Widget build(BuildContext context) {
    final safeStep = currentStep.clamp(0, stepLabels.length - 1);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < stepLabels.length; i++) ...[
          Tooltip(
            message: stepLabels[i],
            child: Container(
              width: i == safeStep ? 11 : 8,
              height: i == safeStep ? 11 : 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i <= safeStep ? activeColor : AppColors.border,
                border: i == safeStep
                    ? Border.all(color: activeColor.withValues(alpha: 0.35), width: 2.5)
                    : null,
              ),
            ),
          ),
          if (i < stepLabels.length - 1)
            Container(
              width: 14,
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              color: i < safeStep ? activeColor : AppColors.border,
            ),
        ],
        const SizedBox(width: 8),
        Text(
          stepLabels[safeStep],
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: activeColor,
          ),
        ),
      ],
    );
  }
}

/// Pílula compacta de status da Última Sincronização para barras superiores (Windows & Android)
class AppSyncStatusPill extends StatelessWidget {
  final String label;
  final bool isSyncing;
  final bool needsAttention; // true = mudanças pendentes ou >12h sem sincronizar
  final bool darkSurface; // true na AppBar vermelha do Android
  final VoidCallback? onTap;

  const AppSyncStatusPill({
    super.key,
    required this.label,
    required this.isSyncing,
    required this.needsAttention,
    this.darkSurface = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color fg;
    final Color bg;
    final Color border;

    if (darkSurface) {
      fg = needsAttention ? const Color(0xFFFEF08A) : Colors.white;
      bg = needsAttention
          ? const Color(0xFF78350F).withValues(alpha: 0.55)
          : Colors.white.withValues(alpha: 0.16);
      border = needsAttention
          ? const Color(0xFFFDE047).withValues(alpha: 0.65)
          : Colors.white.withValues(alpha: 0.28);
    } else {
      fg = needsAttention ? AppColors.warning : AppColors.textSecondary;
      bg = needsAttention ? AppColors.warningSoft : AppColors.surfaceSubtle;
      border = needsAttention ? AppColors.warning.withValues(alpha: 0.45) : AppColors.border;
    }

    return InkWell(
      onTap: isSyncing ? null : onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSyncing)
              SizedBox(
                width: 13,
                height: 13,
                child: CircularProgressIndicator(strokeWidth: 2, color: fg),
              )
            else
              Icon(
                needsAttention ? Icons.cloud_upload_outlined : Icons.cloud_done_outlined,
                size: 15,
                color: fg,
              ),
            const SizedBox(width: 6),
            Text(
              isSyncing ? 'Sincronizando...' : label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: fg,
                fontFeatures: AppTextStyles.tabular,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Estrutura adaptativa de BottomSheet otimizada para OnePlus 12R (bordas curvas 20:9 + barra de gestos):
/// mantém o botão principal fixado acima do teclado sem precisar fechar o teclado antes.
class AppBottomSheetShell extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final Widget? footer;

  const AppBottomSheetShell({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    required this.child,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final maxHeight = MediaQuery.of(context).size.height * 0.88;

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Alça superior + Cabeçalho
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppLayout.mobileHorizontalPadding,
                  10,
                  AppLayout.mobileHorizontalPadding,
                  10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: AppTextStyles.sectionTitle.copyWith(fontSize: 16)),
                              if (subtitle != null && subtitle!.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(subtitle!, style: AppTextStyles.bodySecondary),
                              ],
                            ],
                          ),
                        ),
                        if (trailing != null) ...[
                          const SizedBox(width: 8),
                          trailing!,
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),

              // Conteúdo rolável com margem segura de 16dp nas bordas curvas
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppLayout.mobileHorizontalPadding,
                    14,
                    AppLayout.mobileHorizontalPadding,
                    14,
                  ),
                  child: child,
                ),
              ),

              // Rodapé fixo acima do teclado e da barra de gestos
              if (footer != null) ...[
                const Divider(height: 1),
                Container(
                  color: AppColors.surface,
                  padding: const EdgeInsets.fromLTRB(
                    AppLayout.mobileHorizontalPadding,
                    10,
                    AppLayout.mobileHorizontalPadding,
                    14,
                  ),
                  child: footer!,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Selo visual padronizado para status, clima, promoção e validade (Windows & Android)
class AppStatusBadge extends StatelessWidget {
  final String label;
  final Color color;
  final Color backgroundColor;
  final IconData? icon;
  final double fontSize;

  const AppStatusBadge({
    super.key,
    required this.label,
    required this.color,
    required this.backgroundColor,
    this.icon,
    this.fontSize = 11.5,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: fontSize + 2, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: color,
              height: 1.1,
              fontFeatures: AppTextStyles.tabular,
            ),
          ),
        ],
      ),
    );
  }
}

/// Botão tonal semântico para ações de linha (evita fadiga de botões vermelhos repetidos)
class AppTonalButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color color;
  final Color backgroundColor;
  final VoidCallback? onPressed;
  final bool compact;

  const AppTonalButton({
    super.key,
    required this.label,
    this.icon,
    required this.color,
    required this.backgroundColor,
    required this.onPressed,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;
    final fg = disabled ? AppColors.textMuted : color;
    final bg = disabled ? AppColors.background : backgroundColor;

    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: fg,
        backgroundColor: bg,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 12,
          vertical: compact ? 7 : 9,
        ),
        minimumSize: Size(0, compact ? 34 : 38),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        side: BorderSide(color: disabled ? AppColors.border : color.withValues(alpha: 0.28)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: compact ? 15 : 16, color: fg),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: compact ? 12 : 12.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Pílula monoespaçada multiplataforma para Código Balança (412360) e EAN-13
class AppCodeChip extends StatelessWidget {
  final String code;
  final double fontSize;

  const AppCodeChip({
    super.key,
    required this.code,
    this.fontSize = 11.5,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        code,
        style: AppTextStyles.codePill(fontSize: fontSize),
      ),
    );
  }
}

/// Estilo do marcador da legenda de gráficos
enum AppLegendStyle { solidLine, dashedLine, bandPin }

/// Item de legenda de gráfico com correspondência exata de cor e forma
class AppLegendPill extends StatelessWidget {
  final String label;
  final Color color;
  final Color? backgroundColor;
  final AppLegendStyle style;

  const AppLegendPill({
    super.key,
    required this.label,
    required this.color,
    this.backgroundColor,
    this.style = AppLegendStyle.bandPin,
  });

  @override
  Widget build(BuildContext context) {
    final bg = backgroundColor ?? color.withValues(alpha: 0.12);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (style == AppLegendStyle.solidLine)
            Container(
              width: 14,
              height: 3,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
            )
          else if (style == AppLegendStyle.dashedLine)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 6, height: 2.5, color: color),
                const SizedBox(width: 2.5),
                Container(width: 6, height: 2.5, color: color),
              ],
            )
          else
            Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
            ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Cabeçalho padronizado de seção / card de gráfico
class AppSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const AppSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.sectionTitle),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(subtitle!, style: AppTextStyles.bodySecondary),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 12),
          trailing!,
        ],
      ],
    );
  }
}

/// Barra de busca padronizada com botão limpar (×) e atalho Esc
class AppSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;
  final FocusNode? focusNode;

  const AppSearchBar({
    super.key,
    required this.controller,
    required this.hintText,
    required this.onChanged,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (controller.text.isNotEmpty) {
            controller.clear();
            onChanged('');
          }
        },
      },
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          return TextField(
            controller: controller,
            focusNode: focusNode,
            onChanged: onChanged,
            style: const TextStyle(fontSize: 13.5, color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
              prefixIcon: const Icon(Icons.search, size: 19, color: AppColors.textMuted),
              suffixIcon: value.text.isNotEmpty
                  ? IconButton(
                      tooltip: 'Limpar busca',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        controller.clear();
                        onChanged('');
                      },
                    )
                  : null,
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          );
        },
      ),
    );
  }
}

/// Estado vazio padronizado com ícone, mensagem e botão de ação opcional
class AppEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, size: 28, color: AppColors.textMuted),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.sectionTitle,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    subtitle!,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySecondary,
                  ),
                ],
                if (actionLabel != null && onAction != null) ...[
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: onAction,
                    child: Text(actionLabel!),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Stepper ergonômico para piso de loja: alvos grandes, vibração háptica,
/// toque no número para digitar direto e atalhos rápidos (+5 / +10)
class AppThumbStepper extends StatelessWidget {
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final bool showQuickChips;
  final String? label;

  const AppThumbStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 9999,
    this.showQuickChips = false,
    this.label,
  });

  void _update(int next) {
    final clamped = next.clamp(min, max);
    if (clamped != value) {
      HapticFeedback.lightImpact();
      onChanged(clamped);
    }
  }

  Future<void> _promptDirectInput(BuildContext context) async {
    final ctrl = TextEditingController(text: '$value');
    final typed = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(label != null ? 'Quantidade — $label' : 'Definir Quantidade'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'Digite o valor',
          ),
          onSubmitted: (v) => Navigator.pop(ctx, int.tryParse(v)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(ctrl.text)),
            child: const Text('Aplicar'),
          ),
        ],
      ),
    );
    if (typed != null) _update(typed);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 44,
                height: 44,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  onPressed: value > min ? () => _update(value - 1) : null,
                  icon: const Icon(Icons.remove, size: 20),
                ),
              ),
              InkWell(
                onTap: () => _promptDirectInput(context),
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  constraints: const BoxConstraints(minWidth: 46),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  alignment: Alignment.center,
                  child: Text(
                    '$value',
                    style: AppTextStyles.metricNumber(fontSize: 17),
                  ),
                ),
              ),
              SizedBox(
                width: 44,
                height: 44,
                child: IconButton(
                  padding: EdgeInsets.zero,
                  onPressed: value < max ? () => _update(value + 1) : null,
                  icon: const Icon(Icons.add, size: 20),
                ),
              ),
            ],
          ),
        ),
        if (showQuickChips) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              ActionChip(
                visualDensity: VisualDensity.compact,
                label: const Text('+5', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                onPressed: () => _update(value + 5),
              ),
              ActionChip(
                visualDensity: VisualDensity.compact,
                label: const Text('+10', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                onPressed: () => _update(value + 10),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
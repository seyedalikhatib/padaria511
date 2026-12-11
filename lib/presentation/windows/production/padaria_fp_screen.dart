import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import 'fornada_screen.dart';
import 'perda_screen.dart';
import 'venda_screen.dart';

class PadariaFpScreen extends StatefulWidget {
  final int initialSubTab; // 0 = Fornada, 1 = Perda, 2 = Venda
  final int switchTick;

  const PadariaFpScreen({
    super.key,
    this.initialSubTab = 0,
    this.switchTick = 0,
  });

  @override
  State<PadariaFpScreen> createState() => _PadariaFpScreenState();
}

class _PadariaFpScreenState extends State<PadariaFpScreen> {
  late int _subTab;

  @override
  void initState() {
    super.initState();
    _subTab = widget.initialSubTab.clamp(0, 2);
  }

  @override
  void didUpdateWidget(covariant PadariaFpScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.switchTick != oldWidget.switchTick) {
      setState(() => _subTab = widget.initialSubTab.clamp(0, 2));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SegmentedButton<int>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                selectedBackgroundColor: AppColors.diaRed,
                selectedForegroundColor: Colors.white,
              ),
              segments: const [
                ButtonSegment(
                  value: 0,
                  icon: Icon(Icons.local_fire_department_outlined, size: 17),
                  label: Text('Fornada'),
                ),
                ButtonSegment(
                  value: 1,
                  icon: Icon(Icons.delete_outline, size: 17),
                  label: Text('Perda'),
                ),
                ButtonSegment(
                  value: 2,
                  icon: Icon(Icons.point_of_sale_outlined, size: 17),
                  label: Text('Venda (Calculada)'),
                ),
              ],
              selected: {_subTab},
              onSelectionChanged: (sel) => setState(() => _subTab = sel.first),
            ),
            const Spacer(),
            const Text(
              'Produção própria (Loja 511)',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Expanded(
          child: IndexedStack(
            index: _subTab,
            children: const [
              FornadaScreen(),
              PerdaScreen(),
              VendaScreen(),
            ],
          ),
        ),
      ],
    );
  }
}
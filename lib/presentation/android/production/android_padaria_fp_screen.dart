import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_theme.dart';
import 'android_fornada_screen.dart';
import 'android_perda_screen.dart';
import 'android_venda_screen.dart';

class AndroidPadariaFpScreen extends StatefulWidget {
  final int initialSubTab; // 0 = Fornada, 1 = Perda, 2 = Venda
  final int switchTick;

  const AndroidPadariaFpScreen({
    super.key,
    this.initialSubTab = 0,
    this.switchTick = 0,
  });

  @override
  State<AndroidPadariaFpScreen> createState() => _AndroidPadariaFpScreenState();
}

class _AndroidPadariaFpScreenState extends State<AndroidPadariaFpScreen> {
  late int _subTab;

  @override
  void initState() {
    super.initState();
    _subTab = widget.initialSubTab.clamp(0, 2);
  }

  @override
  void didUpdateWidget(covariant AndroidPadariaFpScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.switchTick != oldWidget.switchTick) {
      setState(() => _subTab = widget.initialSubTab.clamp(0, 2));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          color: AppColors.surface,
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: SegmentedButton<int>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: AppColors.diaRed,
              selectedForegroundColor: Colors.white,
              visualDensity: VisualDensity.compact,
            ),
            segments: const [
              ButtonSegment(
                value: 0,
                icon: Icon(Icons.local_fire_department_outlined, size: 16),
                label: Text('Fornada'),
              ),
              ButtonSegment(
                value: 1,
                icon: Icon(Icons.delete_outline, size: 16),
                label: Text('Perda'),
              ),
              ButtonSegment(
                value: 2,
                icon: Icon(Icons.point_of_sale_outlined, size: 16),
                label: Text('Venda'),
              ),
            ],
            selected: {_subTab},
            onSelectionChanged: (sel) {
              HapticFeedback.selectionClick();
              setState(() => _subTab = sel.first);
            },
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: IndexedStack(
            index: _subTab,
            children: const [
              AndroidFornadaScreen(),
              AndroidPerdaScreen(),
              AndroidVendaScreen(embedded: true),
            ],
          ),
        ),
      ],
    );
  }
}
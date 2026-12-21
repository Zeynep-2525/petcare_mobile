import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/weight_log.dart';
import '../../providers/pet_provider.dart';
import '../../providers/tracking_provider.dart';
import '../../widgets/empty_state.dart';
import '../settings/settings_screen.dart';

/// İstatistik ekranı: aktif hayvanın kilo gelişim grafiği ve kilo geçmişi.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  // Ekranda kullanılan tarih biçimleri
  static final DateFormat _shortDate = DateFormat('dd.MM');
  static final DateFormat _fullDate = DateFormat('dd.MM.yyyy');

  /// Kiloyu bir ondalık basamakla yazar (ör. 4.2 kg).
  static String _formatKg(double weight) => '${weight.toStringAsFixed(1)} kg';

  void _openSettings(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Yeni kilo ekleme penceresini açar ve sonucu kaydeder.
  Future<void> _openAddWeightDialog(BuildContext context) async {
    final tracking = context.read<TrackingProvider>();
    final petProvider = context.read<PetProvider>();

    final result = await showDialog<({double weight, DateTime date})>(
      context: context,
      builder: (_) => _AddWeightDialog(initialWeight: tracking.currentWeight),
    );
    if (result == null) return; // Kullanıcı vazgeçti

    final success = await tracking.addWeight(result.weight, result.date);
    final petId = tracking.pet?.id;
    if (success && petId != null) {
      // Profil ekranındaki "güncel kilo" bilgisini de yenile
      await petProvider.refreshLatestWeight(petId);
    }
    if (!context.mounted) return;
    _showMessage(
      context,
      success
          ? 'Kilo kaydı eklendi.'
          : tracking.errorMessage ?? 'Kilo kaydı eklenemedi.',
    );
  }

  /// Silmeden önce onay ister, onaylanırsa kilo kaydını siler.
  Future<void> _confirmDelete(BuildContext context, WeightLog log) async {
    if (log.id == null) return;
    final tracking = context.read<TrackingProvider>();
    final petProvider = context.read<PetProvider>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text('Kilo kaydı silinsin mi?'),
            content: Text(
              '${_fullDate.format(log.recordedAt)} tarihli '
              '${_formatKg(log.weight)} kaydı silinecek.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('Vazgeç'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Sil'),
              ),
            ],
          ),
    );
    if (confirmed != true) return;

    final success = await tracking.deleteWeight(log.id!);
    if (success) {
      await petProvider.refreshLatestWeight(log.petId);
    }
    if (!context.mounted) return;
    _showMessage(
      context,
      success
          ? 'Kilo kaydı silindi.'
          : tracking.errorMessage ?? 'Kilo kaydı silinemedi.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final tracking = context.watch<TrackingProvider>();
    final pet = tracking.pet;

    return Scaffold(
      appBar: AppBar(
        title: Text(pet == null ? 'Kilo Gelişimi' : '${pet.name} – Kilo'),
        actions: [
          IconButton(
            tooltip: 'Ayarlar',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _openSettings(context),
          ),
        ],
      ),
      floatingActionButton:
          pet == null
              ? null
              : FloatingActionButton.extended(
                onPressed: () => _openAddWeightDialog(context),
                icon: const Icon(Icons.add),
                label: const Text('Kilo Ekle'),
              ),
      body: _buildBody(context, tracking),
    );
  }

  Widget _buildBody(BuildContext context, TrackingProvider tracking) {
    if (tracking.pet == null) {
      return const EmptyState(
        icon: Icons.show_chart,
        title: 'Evcil Hayvan Seçilmedi',
        subtitle:
            'Kilo gelişimini görmek için Profil sekmesinden bir evcil hayvan ekle.',
      );
    }

    if (tracking.isLoading && tracking.weightLogs.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final logs = tracking.weightLogs;

    return ListView(
      // Alttaki boşluk, listenin "Kilo Ekle" butonunun altında kalmaması için
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        // 1. Özet: başlangıç, güncel ve toplam değişim
        _WeightSummary(
          startWeight: tracking.startWeight,
          currentWeight: tracking.currentWeight,
          totalChange: tracking.totalWeightChange,
        ),
        const SizedBox(height: 16),

        // 2. Kilo gelişim grafiği
        Text('Kilo Gelişim Grafiği', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 24, 20, 12),
            child: SizedBox(
              height: 240,
              child:
                  logs.length < 2
                      ? const Center(
                        child: Text(
                          'Grafik için en az 2 kilo kaydı gerekli.',
                          textAlign: TextAlign.center,
                        ),
                      )
                      : _WeightChart(logs: logs),
            ),
          ),
        ),
        const SizedBox(height: 24),

        // 3. Geçmiş kilo kayıtları (en yeni en üstte)
        Text('Geçmiş Kayıtlar', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (logs.isEmpty)
          const Card(
            child: ListTile(
              leading: Icon(Icons.monitor_weight_outlined),
              title: Text('Henüz kilo kaydı yok'),
            ),
          )
        else
          Card(
            child: Column(
              children: [
                for (final log in logs.reversed)
                  ListTile(
                    leading: const Icon(Icons.monitor_weight_outlined),
                    title: Text(_formatKg(log.weight)),
                    subtitle: Text(_fullDate.format(log.recordedAt)),
                    trailing: IconButton(
                      tooltip: 'Sil',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => _confirmDelete(context, log),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Başlangıç kilosu, güncel kilo ve toplam değişimi gösteren üç kutu.
class _WeightSummary extends StatelessWidget {
  final double? startWeight;
  final double? currentWeight;
  final double? totalChange;

  const _WeightSummary({
    required this.startWeight,
    required this.currentWeight,
    required this.totalChange,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // Değişim metni ve rengi: artış (+), azalış (-) veya değişim yok
    String changeText = '-';
    Color? changeColor;
    if (totalChange != null) {
      final sign = totalChange! > 0 ? '+' : '';
      changeText = '$sign${totalChange!.toStringAsFixed(1)} kg';
      if (totalChange! > 0) changeColor = colorScheme.tertiary;
      if (totalChange! < 0) changeColor = colorScheme.error;
    }

    return Row(
      children: [
        Expanded(
          child: _SummaryTile(
            label: 'Başlangıç',
            value:
                startWeight == null
                    ? '-'
                    : StatsScreen._formatKg(startWeight!),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SummaryTile(
            label: 'Güncel',
            value:
                currentWeight == null
                    ? '-'
                    : StatsScreen._formatKg(currentWeight!),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _SummaryTile(
            label: 'Değişim',
            value: changeText,
            valueColor: changeColor,
          ),
        ),
      ],
    );
  }
}

/// Özet kutusu: üstte etiket, altta büyük değer.
class _SummaryTile extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _SummaryTile({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          children: [
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              child: Text(
                value,
                style: theme.textTheme.titleLarge?.copyWith(color: valueColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// fl_chart ile çizilen etkileşimli kilo çizgi grafiği.
/// X ekseni: ilk kayıttan itibaren geçen gün sayısı, Y ekseni: kilo (kg).
class _WeightChart extends StatelessWidget {
  final List<WeightLog> logs; // Tarihe göre eskiden yeniye sıralı

  const _WeightChart({required this.logs});

  /// Kaydın ilk kayıttan kaç gün sonra olduğunu hesaplar (grafikte X değeri).
  double _daysSinceStart(DateTime date) {
    return date.difference(logs.first.recordedAt).inHours / 24;
  }

  /// Grafikteki X değerini tekrar tarihe çevirir (eksen etiketleri için).
  DateTime _dateFromX(double x) {
    return logs.first.recordedAt.add(Duration(hours: (x * 24).round()));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final lineColor = colorScheme.primary;

    // Her kilo kaydı grafikte bir nokta (FlSpot) olur
    final spots = [
      for (final log in logs) FlSpot(_daysSinceStart(log.recordedAt), log.weight),
    ];

    // Y ekseni sınırları: en düşük ve en yüksek kilonun biraz altı/üstü
    final weights = logs.map((log) => log.weight);
    final minWeight = weights.reduce(math.min);
    final maxWeight = weights.reduce(math.max);
    final yPadding = math.max(0.5, (maxWeight - minWeight) * 0.2);

    // X ekseninde yaklaşık 4 tarih etiketi gösterilir
    final totalDays = spots.last.x;
    final xInterval = math.max(1.0, totalDays / 4);

    final axisLabelStyle = theme.textTheme.bodySmall?.copyWith(
      color: colorScheme.onSurfaceVariant,
    );

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: totalDays <= 0 ? 1 : totalDays,
        minY: math.max(0, minWeight - yPadding),
        maxY: maxWeight + yPadding,

        // Çizgi ve noktalar
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            preventCurveOverShooting: true,
            color: lineColor,
            barWidth: 3,
            dotData: const FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              color: lineColor.withValues(alpha: 0.12),
            ),
          ),
        ],

        // Noktaya dokununca tarih ve kilo bilgisini gösteren balon
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (_) => colorScheme.inverseSurface,
            tooltipBorderRadius: BorderRadius.circular(8),
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((spot) {
                final log = logs[spot.spotIndex];
                return LineTooltipItem(
                  '${StatsScreen._fullDate.format(log.recordedAt)}\n'
                  '${StatsScreen._formatKg(log.weight)}',
                  TextStyle(
                    color: colorScheme.onInverseSurface,
                    fontWeight: FontWeight.w600,
                  ),
                );
              }).toList();
            },
          ),
        ),

        // Eksen etiketleri: altta tarih, solda kilo
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: xInterval,
              getTitlesWidget: (value, meta) {
                return SideTitleWidget(
                  meta: meta,
                  child: Text(
                    StatsScreen._shortDate.format(_dateFromX(value)),
                    style: axisLabelStyle,
                  ),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return SideTitleWidget(
                  meta: meta,
                  child: Text(value.toStringAsFixed(1), style: axisLabelStyle),
                );
              },
            ),
          ),
        ),

        // Arka plan çizgileri ve çerçeve
        gridData: FlGridData(
          drawVerticalLine: false,
          getDrawingHorizontalLine:
              (_) => FlLine(
                color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                strokeWidth: 1,
              ),
        ),
        borderData: FlBorderData(show: false),
      ),
    );
  }
}

/// Yeni kilo kaydı eklemek için açılan pencere.
/// Kaydet'e basılınca (weight, date) değerlerini, vazgeçilirse null döndürür.
class _AddWeightDialog extends StatefulWidget {
  final double? initialWeight;

  const _AddWeightDialog({this.initialWeight});

  @override
  State<_AddWeightDialog> createState() => _AddWeightDialogState();
}

class _AddWeightDialogState extends State<_AddWeightDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _weightController;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    // Kolaylık için son kilo önceden yazılı gelir
    _weightController = TextEditingController(
      text: widget.initialWeight?.toStringAsFixed(1) ?? '',
    );
  }

  @override
  void dispose() {
    _weightController.dispose();
    super.dispose();
  }

  /// Virgüllü yazımı da kabul eder (ör. "4,5" → 4.5).
  double? _parseWeight(String? value) {
    return double.tryParse((value ?? '').trim().replaceAll(',', '.'));
  }

  String? _validateWeight(String? value) {
    final weight = _parseWeight(value);
    if (weight == null) return 'Geçerli bir kilo girin';
    if (weight <= 0 || weight > 200) return '0 ile 200 kg arasında olmalı';
    return null;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(), // Gelecek tarihli kilo girilemez
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    // Bugün seçildiyse şu anki saat, geçmiş bir gün seçildiyse öğlen 12:00
    // kullanılır; böylece aynı gündeki kayıtlar da doğru sıralanır.
    final now = DateTime.now();
    final isToday = DateUtils.isSameDay(_selectedDate, now);
    final recordedAt =
        isToday
            ? now
            : DateTime(
              _selectedDate.year,
              _selectedDate.month,
              _selectedDate.day,
              12,
            );

    Navigator.of(
      context,
    ).pop((weight: _parseWeight(_weightController.text)!, date: recordedAt));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Yeni Kilo Kaydı'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _weightController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Kilo',
                suffixText: 'kg',
                prefixIcon: Icon(Icons.monitor_weight_outlined),
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              validator: _validateWeight,
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_outlined),
              title: const Text('Tarih'),
              subtitle: Text(StatsScreen._fullDate.format(_selectedDate)),
              trailing: TextButton(
                onPressed: _pickDate,
                child: const Text('Değiştir'),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Vazgeç'),
        ),
        FilledButton(onPressed: _save, child: const Text('Kaydet')),
      ],
    );
  }
}

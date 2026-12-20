import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/care_provider.dart';
import '../../providers/pet_provider.dart';
import '../../providers/tracking_provider.dart';
import '../../services/notification_service.dart';
import '../../services/seed_service.dart';

/// Ayarlar ekranı: demo verisi yükleme, tüm verileri sıfırlama ve
/// test bildirimi gönderme seçenekleri.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SeedService _seedService = SeedService();

  /// Bir işlem sürerken butonlar kilitlenir (çift tıklamayı önler).
  bool _isBusy = false;

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// Veritabanı değiştikten sonra ekranların yeni verileri göstermesini sağlar.
  Future<void> _reloadProviders() async {
    final petProvider = context.read<PetProvider>();
    final tracking = context.read<TrackingProvider>();
    final care = context.read<CareProvider>();
    await petProvider.loadPets();
    await tracking.loadData();
    // Takvim ve "Yaklaşan Bakımlar" da yeni duruma göre yenilenir
    await care.setActivePet(petProvider.selectedPet?.id);
  }

  /// Örnek demo verilerini yükler.
  Future<void> _loadDemoData() async {
    setState(() => _isBusy = true);
    try {
      final result = await _seedService.loadDemoData();
      if (!mounted) return;
      await _reloadProviders();
      if (!mounted) return;

      _showMessage(
        result == SeedResult.loaded
            ? 'Demo verisi yüklendi: Mia ve Karabaş eklendi.'
            : 'Demo verisi zaten yüklü, tekrar eklenmedi.',
      );
    } catch (e) {
      if (mounted) _showMessage('Demo verisi yüklenemedi: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  /// Onay aldıktan sonra tüm verileri kalıcı olarak siler.
  Future<void> _resetAllData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final colorScheme = Theme.of(dialogContext).colorScheme;
        return AlertDialog(
          icon: Icon(Icons.warning_amber_rounded, color: colorScheme.error),
          title: const Text('Tüm veriler silinsin mi?'),
          content: const Text(
            'Tüm evcil hayvan profilleri, fotoğraflar, günlük takip, '
            'kilo ve bakım kayıtları kalıcı olarak silinecek. '
            'Bu işlem geri alınamaz.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Vazgeç'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
              ),
              child: const Text('Hepsini Sil'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isBusy = true);
    try {
      await _seedService.clearAllData();
      if (!mounted) return;
      await _reloadProviders();
      if (!mounted) return;
      _showMessage('Tüm veriler silindi.');
    } catch (e) {
      if (mounted) _showMessage('Veriler silinemedi: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  /// 10 saniye sonrasına bir test bildirimi kurar (gerekirse izin ister).
  Future<void> _sendTestNotification() async {
    setState(() => _isBusy = true);
    try {
      final scheduled =
          await NotificationService.instance.scheduleTestNotification();
      if (!mounted) return;
      _showMessage(
        scheduled
            ? 'Test bildirimi yaklaşık 10 saniye sonra gelecek.'
            : 'Bildirim kurulamadı. Bildirim iznini kontrol edin.',
      );
    } catch (e) {
      if (mounted) _showMessage('Bildirim kurulamadı: $e');
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          if (_isBusy) const LinearProgressIndicator(),

          // --- Veri yönetimi ---
          _SectionTitle('Veri Yönetimi'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.auto_awesome, color: colorScheme.primary),
                  title: const Text('Örnek Demo Verisi Yükle'),
                  subtitle: const Text(
                    '2 evcil hayvan, son 7 günün tüketimi, 6 aylık kilo '
                    'geçmişi ve örnek bakım etkinlikleri.',
                  ),
                  enabled: !_isBusy,
                  onTap: _loadDemoData,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.delete_forever_outlined,
                    color: colorScheme.error,
                  ),
                  title: Text(
                    'Tüm Verileri Sıfırla',
                    style: TextStyle(color: colorScheme.error),
                  ),
                  subtitle: const Text('Bütün kayıtları kalıcı olarak siler.'),
                  enabled: !_isBusy,
                  onTap: _resetAllData,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // --- Bildirimler ---
          _SectionTitle('Bildirimler'),
          Card(
            child: ListTile(
              leading: Icon(
                Icons.notifications_active_outlined,
                color: colorScheme.primary,
              ),
              title: const Text('10 Saniye Sonraya Test Bildirimi Gönder'),
              subtitle: const Text(
                'Bakım hatırlatmalarının çalıştığını kontrol eder.',
              ),
              enabled: !_isBusy,
              onTap: _sendTestNotification,
            ),
          ),
          const SizedBox(height: 16),

          // --- Hakkında ---
          _SectionTitle('Hakkında'),
          const Card(
            child: ListTile(
              leading: Icon(Icons.pets),
              title: Text('PetCare'),
              subtitle: Text(
                'İstanbul Medeniyet Üniversitesi – Mobil Programlama '
                'Final Projesi',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Ayarlar bölümlerinin başlığı.
class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

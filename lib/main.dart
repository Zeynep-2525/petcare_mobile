import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'providers/pet_provider.dart';
import 'providers/tracking_provider.dart';
import 'providers/care_provider.dart';
import 'screens/home/home_screen.dart';
import 'screens/calendar/calendar_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/stats/stats_screen.dart';

void main() {
  // Flutter motorunu runApp'ten önce hazırlar (veritabanı ve bildirim
  // servisleri gibi eklentiler uygulama açılırken kullanılabilsin diye).
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PetCareApp());
}

/// Uygulamanın kök widget'ı: Provider'ları ve temayı tüm ekranlara sağlar.
class PetCareApp extends StatelessWidget {
  const PetCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Evcil hayvan listesi ve aktif hayvan; uygulama açılınca yüklenir.
        ChangeNotifierProvider(create: (_) => PetProvider()..loadPets()),

        // Günlük tüketim ve kilo takibi; PetProvider'daki aktif hayvan her
        // değiştiğinde update çalışır ve TrackingProvider o hayvanın
        // verilerini yükler.
        ChangeNotifierProxyProvider<PetProvider, TrackingProvider>(
          create: (_) => TrackingProvider(),
          update:
              (_, petProvider, trackingProvider) =>
                  trackingProvider!..setPet(petProvider.selectedPet),
        ),

        // Kişi 3: Aktif hayvanın bakım kayıtlarını yönetir.
        ChangeNotifierProxyProvider<PetProvider, CareProvider>(
          create: (_) => CareProvider(),
          update: (_, petProvider, careProvider) {
            final provider = careProvider!;
            final petId = petProvider.selectedPet?.id;

            if (provider.activePetId != petId) {
              provider.setActivePet(petId);
            }

            return provider;
          },
        ),
      ],
      child: MaterialApp(
        title: 'PetCare',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        home: const MainShell(),
      ),
    );
  }
}

/// Alt gezinme çubuğunu ve dört ana sekmeyi barındıran iskelet ekran.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  // Sekme sırası alt gezinme çubuğundaki sırayla aynıdır.
  static const List<Widget> _tabs = [
    HomeScreen(),
    CalendarScreen(),
    StatsScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack tüm sekmeleri canlı tutar; sekme değişince ekranlar
      // baştan oluşturulmaz ve kaydırma konumu gibi durumlar korunur.
      body: IndexedStack(index: _currentIndex, children: _tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Ana Sayfa',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Takvim',
          ),
          NavigationDestination(
            icon: Icon(Icons.show_chart),
            selectedIcon: Icon(Icons.insights),
            label: 'İstatistik',
          ),
          NavigationDestination(
            icon: Icon(Icons.pets_outlined),
            selectedIcon: Icon(Icons.pets),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

/// Henüz hazırlanmamış ekranlar için geçici yer tutucu.
class _ComingSoonScreen extends StatelessWidget {
  final String title;
  final IconData icon;
  final String message;

  const _ComingSoonScreen({
    required this.title,
    required this.icon,
    required this.message,
  });

  void _openSettings(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Ayarlar',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => _openSettings(context),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 64, color: colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

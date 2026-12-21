import 'package:flutter/material.dart';

/// Uygulamanın Material 3 tema yapılandırması.
/// Tüm ekranlar renkleri Theme.of(context).colorScheme üzerinden okur;
/// bu yüzden renk paleti tek bir yerden (seedColor) yönetilir.
class AppTheme {
  AppTheme._(); // Sadece statik üyeler içerdiği için örneği oluşturulamaz

  // --- Renk paleti ---

  /// Material 3'ün tüm paleti ürettiği ana (tohum) renk: sakin bir yeşil-mavi.
  static const Color seedColor = Color(0xFF2A9D8F);

  /// Su takibinde kullanılan renk (dairesel gösterge ve buton).
  static const Color waterColor = Color(0xFF3A86FF);

  /// Mama takibinde kullanılan renk (dairesel gösterge ve buton).
  static const Color foodColor = Color(0xFFF4A261);

  // --- Ortak ölçüler ---

  /// Kartlarda, butonlarda ve giriş alanlarında kullanılan köşe yuvarlaklığı.
  static const double radius = 16;

  /// Açık tema.
  static ThemeData get light => _buildTheme(Brightness.light);

  /// Koyu tema (telefon karanlık moddaysa otomatik kullanılır).
  static ThemeData get dark => _buildTheme(Brightness.dark);

  /// Verilen parlaklığa göre (açık/koyu) ortak temayı oluşturur.
  static ThemeData _buildTheme(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: seedColor,
      brightness: brightness,
    );

    final roundedShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,

      // --- Yazı stilleri ---
      textTheme: _buildTextTheme(colorScheme),

      // --- Üst bar ---
      appBarTheme: AppBarTheme(
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 2,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface,
        ),
      ),

      // --- Kart tasarımı ---
      cardTheme: CardThemeData(
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 6),
        color: colorScheme.surfaceContainerLow,
        shape: roundedShape,
        clipBehavior: Clip.antiAlias,
      ),

      // --- Buton tasarımları ---
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: roundedShape,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: roundedShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: roundedShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(shape: roundedShape),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primaryContainer,
        foregroundColor: colorScheme.onPrimaryContainer,
        shape: roundedShape,
      ),

      // --- Form giriş alanları ---
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),

      // --- Alt gezinme çubuğu ---
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surfaceContainer,
        indicatorColor: colorScheme.secondaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final isSelected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          );
        }),
      ),

      // --- Diğer bileşenler ---
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  /// Varsayılan Material 3 yazı stillerini temel alıp başlıkları kalınlaştırır.
  static TextTheme _buildTextTheme(ColorScheme colorScheme) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
    ).textTheme;

    return base.copyWith(
      headlineMedium: base.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
      headlineSmall: base.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
      titleLarge: base.titleLarge?.copyWith(fontWeight: FontWeight.w600),
      titleMedium: base.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      labelLarge: base.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    );
  }
}

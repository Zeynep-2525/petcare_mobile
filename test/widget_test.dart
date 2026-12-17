// Ana gezinme yapısı için temel widget testi.
//
// Uygulamanın açıldığını, alt gezinme çubuğunda dört sekmenin bulunduğunu
// ve sekmeye dokununca doğru ekranın gösterildiğini kontrol eder.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:petcare_mobile/main.dart';

void main() {
  testWidgets('Alt gezinme çubuğu dört sekmeyi gösterir ve sekme değiştirir', (
    WidgetTester tester,
  ) async {
    // Uygulamayı oluştur ve ilk kareyi çiz.
    await tester.pumpWidget(const PetCareApp());
    await tester.pump();

    // Alt çubukta dört sekme olmalı.
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(4));

    // Sekme etiketlerini sadece alt çubuğun içinde arar
    // (ekran başlıklarıyla karışmasın diye).
    Finder tabLabel(String label) => find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text(label),
    );

    expect(tabLabel('Ana Sayfa'), findsOneWidget);
    expect(tabLabel('Takvim'), findsOneWidget);
    expect(tabLabel('İstatistik'), findsOneWidget);
    expect(tabLabel('Profil'), findsOneWidget);

    // Başlangıçta Ana Sayfa (index 0) seçili olmalı.
    NavigationBar navBar() => tester.widget(find.byType(NavigationBar));
    expect(navBar().selectedIndex, 0);

    // İstatistik sekmesine dokununca seçili sekme değişmeli.
    await tester.tap(tabLabel('İstatistik'));
    await tester.pump();
    expect(navBar().selectedIndex, 2);

    // Profil sekmesine geçince Zeynep'in ProfileScreen başlığı görünmeli.
    await tester.tap(tabLabel('Profil'));
    await tester.pump();
    expect(navBar().selectedIndex, 3);
    expect(find.text('Evcil Hayvanlarım'), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:it_master/main.dart';

void main() {
  testWidgets('Главная панель отображает основные разделы и базу знаний', (tester) async {
    await tester.view.setPhysicalSize(const Size(1080, 2400));
    await tester.view.setDevicePixelRatio(1);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(
      home: DashboardPage(onNavigate: (_) {}),
    ));

    expect(find.text('Добро пожаловать!'), findsOneWidget);
    expect(find.text('Картриджи'), findsOneWidget);
    expect(find.text('Заявки'), findsOneWidget);
    expect(find.text('База знаний'), findsOneWidget);

    await tester.ensureVisible(find.text('Оборудование'));
    await tester.pumpAndSettle();
    expect(find.text('Оборудование'), findsOneWidget);
  });
}

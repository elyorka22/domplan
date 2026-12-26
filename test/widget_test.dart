import 'package:domplan/main.dart';
import 'package:domplan/models/floor_plan.dart';
import 'package:domplan/screens/brief_screen.dart';
import 'package:domplan/screens/plot_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('home screen shows the planner title', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const DomPlanApp());
    await tester.pumpAndSettle();

    expect(find.text('ДомПлан'), findsOneWidget);
    expect(find.text('Новая планировка'), findsOneWidget);

    await tester.tap(find.text('Новая планировка'));
    await tester.pumpAndSettle();

    expect(find.text('Тип дома'), findsOneWidget);
    expect(find.text('Частный дом'), findsOneWidget);
    expect(find.text('Квартира'), findsOneWidget);

    await tester.tap(find.text('Квартира'));
    await tester.pumpAndSettle();

    expect(find.text('Чертёж на листе'), findsOneWidget);
    expect(find.text('Замкнуть контур'), findsOneWidget);
    expect(find.text('Очистить лист'), findsOneWidget);
    expect(find.text('Весь лист'), findsOneWidget);

    await tester.tap(find.byTooltip('Крупнее'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Весь лист'));
    await tester.pumpAndSettle();
  });

  testWidgets('settings can switch between local engine and external API key', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(430, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DomPlanApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Настройки'));
    await tester.pumpAndSettle();

    expect(find.text('Настройки'), findsOneWidget);
    expect(find.text('Внутренний движок'), findsOneWidget);
    expect(find.text('Внешний API ключ'), findsOneWidget);
    expect(find.text('Ключ ИИ'), findsNothing);

    await tester.tap(find.text('Внешний API ключ'));
    await tester.pumpAndSettle();

    expect(find.text('Ключ ИИ'), findsOneWidget);
    expect(find.text('Адрес API'), findsOneWidget);
    expect(find.text('Модель'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'sk-test-key');
    await tester.ensureVisible(find.text('Сохранить настройки'));
    await tester.tap(find.text('Сохранить настройки'));
    await tester.pumpAndSettle();
    expect(find.text('Настройки сохранены'), findsOneWidget);
  });

  testWidgets('paper sketch can close contour and write meters', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'use_ai': false});
    tester.view.physicalSize = const Size(430, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const DomPlanApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Новая планировка'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Квартира'));
    await tester.pumpAndSettle();

    final paper = find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is PaperSketchPainter,
    );
    expect(paper, findsOneWidget);
    final rect = tester.getRect(paper);
    final left = rect.left + 48;
    final right = rect.right - 48;
    final top = rect.top + 48;
    final bottom = rect.bottom - 48;

    await tester.dragFrom(Offset(left, top), Offset(right - left, 10));
    await tester.pump();
    await tester.dragFrom(Offset(right, top + 10), Offset(-8, bottom - top));
    await tester.pump();
    await tester.dragFrom(Offset(right - 8, bottom), Offset(left - right, 6));
    await tester.pump();
    await tester.dragFrom(Offset(left, bottom + 6), Offset(6, top - bottom));
    await tester.pump();

    if (find.text('Замкнуть контур').evaluate().isNotEmpty) {
      await tester.tap(find.text('Замкнуть контур'));
      await tester.pumpAndSettle();
    }

    expect(find.textContaining('Проверьте размеры'), findsOneWidget);
    expect(find.textContaining('Сторона 1'), findsOneWidget);

    await tester.tap(find.textContaining('Сторона 1'));
    await tester.pumpAndSettle();
    expect(find.text('Размер на чертеже'), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, '10');
    await tester.tap(find.text('Подписать'));
    await tester.pumpAndSettle();

    expect(find.textContaining('10.0 м'), findsWidgets);
    expect(find.text('Подписано сторон: 1'), findsOneWidget);

    await tester.tap(find.text('Очистить лист'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Нарисуйте стены квартиры'), findsOneWidget);
    expect(find.text('Замкнуть контур'), findsOneWidget);

    await tester.dragFrom(Offset(left, top), Offset(right - left, 10));
    await tester.pump();
    await tester.dragFrom(Offset(right, top + 10), Offset(-8, bottom - top));
    await tester.pump();
    await tester.dragFrom(Offset(right - 8, bottom), Offset(left - right, 6));
    await tester.pump();
    await tester.dragFrom(Offset(left, bottom + 6), Offset(6, top - bottom));
    await tester.pump();
    if (find.text('Замкнуть контур').evaluate().isNotEmpty) {
      await tester.tap(find.text('Замкнуть контур'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.textContaining('Сторона 1'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '10');
    await tester.tap(find.text('Подписать'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Дальше: этажи и комнаты'));
    await tester.pumpAndSettle();
    expect(find.text('Этажи и комнаты'), findsOneWidget);

    await tester.tap(find.text('Начать планировку'));
    await tester.pump();
    expect(find.text('Собираем планировку...'), findsOneWidget);

    var openedResults = false;
    for (var i = 0; i < 45; i++) {
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(seconds: 1));
      });
      await tester.pump();
      if (find.text('Варианты').evaluate().isNotEmpty) {
        openedResults = true;
        break;
      }
    }
    expect(openedResults, isTrue);
  });

  testWidgets('private house plot screen shows yard garden and garage', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PlotScreen(
          prompt: '3 спальни',
          areaM2: 90,
          footprint: Footprint.rectangle(10, 12),
          floors: 1,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Участок'), findsOneWidget);
    expect(find.text('Двор'), findsOneWidget);
    expect(find.text('Огород'), findsOneWidget);
    expect(find.text('Гараж'), findsOneWidget);
    expect(find.text('Ширина участка'), findsOneWidget);
  });
}

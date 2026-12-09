import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Регрессия: тап «Заработано» в истории смен
/// (`shift_history/widgets/stats_section.dart`, `_openMyEarnings`) пушит
/// `MyEarningsRoute` через `context.router.push` — т.е. в навигатор вкладки
/// `history`, а не root. Если маршрут не зарегистрирован в её children,
/// push молча не находит совпадение, и тап визуально ничего не делает.
/// Та же цепочка тянет `MyPenaltiesRoute`/`MyAdjustmentsRoute` — переходы
/// из `MyEarningsPage` (`my_earnings_page.dart`).
///
/// Проверка — на уровне конфигурации `AppRouter.routes`, текстом
/// исходника `app_router.dart`, а не импортом класса и не рендером
/// виджетов: `app_router.dart` тянет `pages/_features.dart` → экраны
/// авторизации → `google_sign_in_web` → `dart:js_interop`/`dart:ui_web`,
/// которых нет на VM-платформе `flutter test` — импорт роутера в тесте
/// не компилируется (проверено: `Dart library 'dart:ui_web' is not
/// available on this platform`). Поэтому единственный практичный способ
/// поймать такую регрессию без запуска UI — разобрать конфигурацию
/// вкладки `history` как текст.
void main() {
  late String historyChildrenBlock;

  setUpAll(() {
    final source = File('lib/core/router/app_router.dart').readAsStringSync();

    const marker = 'page: HistoryTab.page,';
    final tabIdx = source.indexOf(marker);
    expect(
      tabIdx,
      isNot(-1),
      reason: 'Вкладка history (HistoryTab.page) должна быть в app_router.dart',
    );
    expect(
      source.indexOf(marker, tabIdx + marker.length),
      -1,
      reason: 'Ожидается ровно одна регистрация HistoryTab.page',
    );

    const childrenKeyword = 'children: [';
    final childrenStart =
        source.indexOf(childrenKeyword, tabIdx) + childrenKeyword.length;
    expect(
      childrenStart,
      greaterThan(childrenKeyword.length - 1),
      reason: 'После HistoryTab.page должен идти children: [...]',
    );

    // Находим границу списка children подсчётом глубины квадратных скобок:
    // childrenStart уже стоит сразу после открывающей '[', поэтому глубина
    // стартует с 1 и её нужно свести к 0.
    var depth = 1;
    var i = childrenStart;
    while (depth > 0) {
      final ch = source[i];
      if (ch == '[') depth++;
      if (ch == ']') depth--;
      i++;
    }
    historyChildrenBlock = source.substring(childrenStart, i - 1);
  });

  void expectRouteRegistered({
    required String path,
    required String pageGetter,
  }) {
    final pattern = RegExp(
      "path:\\s*'${RegExp.escape(path)}',\\s*page:\\s*"
      '${RegExp.escape(pageGetter)}',
    );
    expect(
      historyChildrenBlock.contains(pattern),
      isTrue,
      reason:
          "Во вкладке history должен быть AutoRoute(path: '$path', "
          'page: $pageGetter) — иначе push этого роута из истории смен '
          'молча ничего не делает.',
    );
  }

  test('MyEarningsRoute зарегистрирован во вкладке history с явным :orgId', () {
    expectRouteRegistered(
      path: 'my-earnings/:orgId',
      pageGetter: 'MyEarningsRoute.page',
    );
  });

  test(
    'MyPenaltiesRoute зарегистрирован во вкладке history с явным :orgId',
    () {
      expectRouteRegistered(
        path: 'my-penalties/:orgId',
        pageGetter: 'MyPenaltiesRoute.page',
      );
    },
  );

  test(
    'MyAdjustmentsRoute зарегистрирован во вкладке history с явным :orgId',
    () {
      expectRouteRegistered(
        path: 'my-adjustments/:orgId',
        pageGetter: 'MyAdjustmentsRoute.page',
      );
    },
  );

  test('DateRangePickerRoute уже доступен во вкладке history '
      '(переиспользуется MyEarnings/MyPenalties/MyAdjustments)', () {
    // Не часть регрессии (маршрут существовал и раньше), но без него
    // выбор произвольного периода на всех трёх экранах из этой же
    // цепочки не откроется — фиксируем как условие целостности цепочки.
    expect(historyChildrenBlock.contains("path: 'date-range',"), isTrue);
    expect(
      historyChildrenBlock.contains('page: DateRangePickerRoute.page,'),
      isTrue,
    );
  });

  // checklist_notifications: тап по `checklist_reminder` в ленте (root-роут
  // `NotificationsPage`) пушит `ChecklistFillRoute` через
  // `context.router.root`. Без регистрации у root push не «молчит»: auto_route
  // строит путь через buildPathTo и кладёт второй шелл `MainRouterRoute` с
  // экраном во вкладке, где он зарегистрирован, вместо экрана поверх ленты.
  // Абсолютный путь (с `/`) бывает только у root-роутов; параметры пути
  // совпадают с `@pathParam` у `ChecklistFillPage`.
  test('ChecklistFillRoute зарегистрирован у root для уведомлений', () {
    final source = File('lib/core/router/app_router.dart').readAsStringSync();
    final pattern = RegExp(
      r'AutoRoute\(\s*page:\s*ChecklistFillRoute\.page,\s*'
      r"path:\s*'/checklist-fill/:shiftId/:instanceId',?\s*\)",
    );
    expect(
      source.contains(pattern),
      isTrue,
      reason:
          'У root должен быть AutoRoute(page: ChecklistFillRoute.page, path: '
          "'/checklist-fill/:shiftId/:instanceId').",
    );
  });

  // penalty_notifications: тап по `penalty_changed` в ленте или по web push
  // пушит `MyPenaltiesRoute` через `context.router.root`. Как и для
  // `MyAdjustmentsRoute`: без регистрации у root auto_route через
  // buildPathTo кладёт второй шелл `MainRouterRoute` с экраном во вкладке
  // history (там маршрут зарегистрирован) вместо экрана поверх ленты.
  // `orgId` — `@pathParam` у `MyPenaltiesPage`, берётся из пути.
  test('MyPenaltiesRoute зарегистрирован у root для уведомлений', () {
    final source = File('lib/core/router/app_router.dart').readAsStringSync();
    final pattern = RegExp(
      r'AutoRoute\(\s*page:\s*MyPenaltiesRoute\.page,\s*'
      r"path:\s*'/my-penalties/:orgId',?\s*\)",
    );
    expect(
      source.contains(pattern),
      isTrue,
      reason:
          'У root должен быть AutoRoute(page: MyPenaltiesRoute.page, path: '
          "'/my-penalties/:orgId').",
    );

    final page = File(
      'lib/pages/my_penalties/view/my_penalties_page.dart',
    ).readAsStringSync();
    expect(
      page.contains(RegExp(r'@pathParam\s+required\s+this\.orgId')),
      isTrue,
      reason: 'MyPenaltiesPage.orgId должен приходить из пути (:orgId)',
    );
  });

  // penalty_notifications (ревью): «Мои штрафы»/«Мои начисления», открытые
  // с root (лента, web push), пушат пикер «Свой период» через
  // `context.router` — это root. Без регистрации пикера у root auto_route
  // через buildPathTo кладёт второй шелл `MainRouterRoute` (URL
  // `/history/date-range`): после «Применить» период до экрана не доходит,
  // пользователь оказывается на главной второго шелла (проверено в web).
  // Регистрация — модальная, как во вкладке history.
  test('DateRangePickerRoute зарегистрирован у root модальным bottom '
      'sheet', () {
    final source = File('lib/core/router/app_router.dart').readAsStringSync();
    final pattern = RegExp(
      r'CustomRoute<DateRangePickerResult\?>\(\s*'
      r"path:\s*'/date-range',\s*"
      r'page:\s*DateRangePickerRoute\.page,\s*'
      r'customRouteBuilder:\s*_modalBottomSheetBuilder,?\s*\)',
    );
    expect(
      source.contains(pattern),
      isTrue,
      reason:
          'У root должен быть CustomRoute<DateRangePickerResult?>(path: '
          "'/date-range', page: DateRangePickerRoute.page, "
          'customRouteBuilder: _modalBottomSheetBuilder).',
    );
  });

  // Ревью №5: после F5 на прямой ссылке args роута нет, страница собирается
  // из URL. organizationId (нужен для загрузки фото) должен приходить из
  // query, иначе обязательное фото не заполнить.
  test('organizationId у ChecklistFillPage — query-параметр', () {
    final page = File(
      'lib/pages/checklist_fill/view/checklist_fill_page.dart',
    ).readAsStringSync();
    expect(
      page.contains(RegExp(r'@queryParam\s+this\.organizationId')),
      isTrue,
      reason: 'ChecklistFillPage.organizationId должен быть @queryParam',
    );

    final generated = File(
      'lib/core/router/app_router.gr.dart',
    ).readAsStringSync();
    expect(
      generated.contains(
        "organizationId: queryParams.optString('organizationId')",
      ),
      isTrue,
      reason: 'make gen: ChecklistFillRoute читает organizationId из URL',
    );
  });
}

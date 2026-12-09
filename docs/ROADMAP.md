# Roadmap — Smenka Mobile

Этот файл — источник правды о том, что сделано и что предстоит. Каждый агент обновляет статусы после завершения работы.

Статусы: `[ ]` не начато, `[~]` в работе, `[x]` готово

---

## Фаза 0 — Скелет проекта `[x]`
- [x] Flutter-проект из шаблона (TemplateCMD)
- [x] auto_route навигация
- [x] Dio + interceptors
- [x] Тема (светлая/тёмная) с сохранением выбора
- [x] Локализация (l10n)
- [x] DI (GetIt + Injectable)
- [x] Firebase (Crashlytics, Remote Config)
- [x] Connectivity wrapper
- [x] Debug-страница

---

## Фаза 1 — Дата-слой `[x]`
- [x] Domain-модели: AuthToken, AuthState, RegisterResult, User, Organization, Member, OrgSettings, OrgStats, WorkLocation, Shift, Pause, ShiftStats, PaginatedShifts, JoinResult
- [x] DTO для всех моделей (с `@JsonSerializable(fieldRename: FieldRename.snake)`)
- [x] Маппинги DTO → Domain (extension `.toDomain()`)
- [x] API DataSources: Auth, User, Organization, Location, Shift
- [x] Репозитории: Auth, User, Organization, Location, Shift
- [x] Auth token storage (SharedPreferences)
- [x] AuthStateNotifier (ChangeNotifier)

---

## Фаза 2 — Auth Flow `[x]`
- [x] **Login** — email + пароль, валидация, навигация на регистрацию
- [x] **Register** — email + пароль + имя, валидация
- [x] **Verify Email** — ввод 4-значного кода, таймер повторной отправки (30с cooldown)
- [x] Кубиты: LoginCubit, RegisterCubit (it's LoginCubit with toggle), VerifyCubit
- [x] Интеграция с AuthRepository (login, register, verify, resendCode)
- [x] Guard: редирект на Login если не авторизован (уже есть базовый)
- [x] Обработка ошибок: неверный пароль, email занят, неверный код и т.д.
- [x] Локализация всех текстов
- [x] Роуты в app_router

---

## Фаза 3 — Трекер смены (главный экран) [x]
- [x] **ShiftTracker** — основной экран (Tab 1)
- [x] Состояние "нет активной смены": кнопка "Начать", выбор персональная/организация
- [x] Состояние "смена активна": таймер, статус, кнопки пауза/продолжить/завершить
- [x] Список пауз текущей смены
- [x] Выбор организации перед стартом (если юзер состоит в орг-ях)
- [x] Геопроверка: запрос локации, проверка что в радиусе (если орг с geo_check)
- [x] Кубит: ShiftTrackerCubit
- [x] Интеграция с ShiftRepository (start, pause, resume, finish)
- [x] Интеграция с OrganizationRepository (getAll — для выбора орг)
- [x] Локализация

---

## Фаза 4 — История смен + статистика `[x]`
- [x] **ShiftHistory** — список смен с пагинацией (Tab 2)
- [x] Фильтры: статус (active/paused/finished), дата от-до
- [x] Карточка смены: дата, длительность, статус, организация
- [x] **ShiftDetail** — подробности смены (push-страница)
- [x] **ShiftStats** — статистика: день/неделя/месяц (сегмент на экране истории)
- [x] Кубиты: ShiftHistoryCubit, ShiftDetailCubit, ShiftStatsCubit
- [x] Интеграция с ShiftRepository (getShifts, getStats)
- [x] Локализация

---

## Фаза 5 — Профиль `[x]`
- [x] **Profile** — данные пользователя (Tab 3)
- [x] Отображение: имя, email, телефон, дата регистрации
- [x] Редактирование профиля (name, phone) — модалка (CustomRoute)
- [x] Переключатель темы (ThemeButtonWidget встроен)
- [x] Секция "Мои организации" — список (название + роль), без переходов (Фаза 6)
- [x] Кнопка "Выйти" (logout) с подтверждением
- [x] Кубит: ProfileCubit
- [x] Интеграция с UserRepository (getMe, updateMe), AuthCubit (logout)
- [x] Локализация

---

## Фаза 6 — Организации `[x]`
- [x] Обновить User domain модель — добавить `role` (enum: superAdmin, user)
- [x] Обновить UserDto + маппинг (role приходит из GET /users/me)
- [x] **OrganizationsList** — список организаций пользователя
- [x] Карточки: название, навигация в детали
- [x] **CreateOrganization** — модалка с вводом названия (только для super_admin, скрыта для обычных)
- [x] **JoinOrganization** — модалка с вводом 8-значного инвайт-кода (для всех пользователей)
- [x] **OrganizationDetail** — экран организации (контент по роли)
- [x] Для employee: название, участники, кнопка "Покинуть"
- [x] Для owner: + инвайт-код, ротация кода, удаление организации
- [x] Защита UI по глобальной роли: кнопка "Создать организацию" видна только super_admin
- [x] Кубиты: OrganizationsCubit, OrganizationDetailCubit (создание/присоединение через OrganizationsCubit)
- [x] Интеграция с OrganizationRepository (getAll, create, join, getById, getMembers, rotateInvite, removeMember, delete)
- [x] Локализация
- [x] 4-й таб навигации (Организации), навигация из профиля

---

## Фаза 7 — Управление организацией `[x]`
- [x] **MembersList** — список участников (имя, email, роль, дата)
- [x] Удаление участника (owner/admin)
- [x] Назначение/снятие роли admin у участника (owner/super_admin) — PATCH /organizations/{id}/members/{user_id}/role
- [x] **SuperAdminPanel** — экран super_admin: список ВСЕХ организаций системы (GET /organizations/all)
- [x] Переход из панели в конкретную организацию — управление ролями, участниками, настройками
- [x] **OrgSettings** — настройки организации (owner only)
- [x] Toggle geo_check, auto_finish_hours, max_pause_minutes, max_pauses_per_shift
- [x] **WorkLocations** — список рабочих точек + карта с маркерами и радиусами
- [x] **AddEditLocation** — карта с выбором точки, название, радиус
- [x] **OrgShifts** — смены сотрудников (admin/owner), фильтры, пагинация
- [x] **OrgStats** — статистика организации + per_employee таблица и chart
- [x] Кубиты: MembersCubit, OrgSettingsCubit, LocationsCubit, AddEditLocationCubit, OrgShiftsCubit, OrgStatsCubit, SuperAdminCubit
- [x] Интеграция с OrganizationRepository, LocationRepository
- [x] Локализация

---

## Фаза 8 — Полировка `[x]`
- [x] Пустые состояния (empty states) для всех списков — переиспользуемый `AppEmptyState`
- [x] Pull-to-refresh везде где есть списки (уже было)
- [x] Skeleton/shimmer загрузка — переиспользуемый `AppShimmerLoader`
- [ ] Анимации переходов (отложено)
- [ ] Обработка потери сети (отложено)
- [x] Deep links (инвайт-код) — `smenka://invite/{code}`
- [x] Финальная проверка локализации

---

## Фича — Фото к пунктам чек-листов `[x]` (`../docs/tasks/checklist_photos/mobile.md`)
- [x] Пакеты: `image_picker`, `image`, `flutter_image_compress`, `photo_view`; iOS-права (камера/фото) в `Info.plist`
- [x] Модели/DTO/маппер: `ChecklistItemPhoto`, enum `PhotoRequirement`/`PhotoSource` (snake-маппинг через switch с безопасным дефолтом), новые поля пункта/detail/summary с обратной совместимостью (`satisfied_count` → фолбэк на `completed`, `max_photos_per_item?`, `@Default` на новых полях)
- [x] Repo/DataSource: `addItemPhoto` / `deleteItemPhoto` (`POST`/`DELETE .../items/{id}/photos`, `captured_at` UTC ISO8601)
- [x] `ChecklistFillCubit`: антифрод-флоу `addPhoto` (image_picker → гео через существующий `GeoService` → штамп даты/координат в фоновом изоляте через `compute` → нативное сжатие ~1600px → `POST /files` → привязка), `retryPhoto` (частичный сбой: только привязка / весь флоу / `PHOTO_FILE_INVALID`→заново), `removePhoto`; гонка `SHIFT_FINISHED`→read-only; `emit`-guard на `isClosed`
- [x] UI: `_ItemPhotosSection` (лента превью `StorageImage` + кнопка «Добавить фото» по лимиту/`readOnly` + бейдж «Нужно фото» + черновики загрузки с прогрессом/ретраем), bottom-sheet выбора источника (`CustomRoute`), полноэкранный вьюер `photo_view` (зум/пан/свайп, подпись время/координаты с семантикой camera/gallery, удаление)
- [x] `ChecklistInstanceTile`/деталь: прогресс по `satisfied_count`, бейдж `photos_required_missing`; `organizationId` проброшен во все точки входа; завершённая своя смена → read-only
- [x] Ошибки по `error.code` (`PHOTO_*`, `SHIFT_FINISHED`, `INSTANCE/ITEM_NOT_FOUND`, `FILE_*`); локализация; `make check` зелёный (+9 тестов маппера), 6-линзовое adversarial-ревью с фиксами

---

## Фича — Видимость владельца смены `[x]` (`../docs/tasks/shift_owner_visibility/mobile.md`)
- [x] Модель `Shift` + DTO/маппер: additive nullable-поля `userName` / `userEmail` / `role` / `customRoleName` (плоская строка); персональный `GET /shifts` не затронут
- [x] DataSource/Repository: метод детали `GET /organizations/{org_id}/shifts/{shift_id}`; проброс `?user_id` в список
- [x] **OrgShifts**: карточка показывает автора (`ShiftAuthorBlock`), фолбэк имени, «Бывший сотрудник» при `role==null && custom_role_name==null`; карточка кликабельна → деталь
- [x] **Фильтр по сотруднику** — модалка `EmployeePicker` (CustomRoute) → `?user_id`; отдельный empty-текст `orgShiftsEmptyForEmployee`
- [x] **OrgShiftDetail** (новый экран): шапка автора, инфо (статус/время/`worked` ч:м), паузы (`ShiftPauseList`), блок чек-листов отдельным запросом; ошибки по `error.code` (`SHIFT_NOT_FOUND`/`ORG_NOT_FOUND`/`FORBIDDEN`) + «Назад к списку»
- [x] Чек-листы на детали — read-only (`ChecklistFillRoute(readOnly: true)`); никаких действий над чужой сменой
- [x] `error.code` → локализованный текст (`lib/l10n/error_localization.dart`); `SectionData`/`PaginatedSectionData` несут `errorCode`
- [x] Реюз-виджеты: `ShiftAuthorBlock`, `ChecklistInstanceTile`, `ShiftPauseList`; `MemberRoleBadges` поддерживает `customRoleName`
- [x] Локализация; `make check` зелёный (analyze без ошибок/предупреждений)

---

## Фича — Быстрый старт смены `[x]` (`../docs/tasks/shift_quick_start/mobile.md`)
- [x] `ShiftContextStorage` (shared_preferences): маркер `personal` либо UUID организации
- [x] Предвыбор контекста после init трекера: сохранённый валидный маркер → он; иначе единственная организация → она; иначе «Личная»
- [x] `selectOrganization` персистит выбор; `finishShift` больше не сбрасывает контекст
- [x] Фикс `DropdownButtonFormField`: `ValueKey` для отражения асинхронного предвыбора
- [x] `make check` зелёный

---

## Фича — Фильтры по диапазону дат `[x]` (`../docs/tasks/date_filters/mobile.md`)
- [x] Общий date-range picker: `DateRangePickerPage` (CustomRoute-модалка), результат `DateRangePickerResult` (локальные дни + `fromUtc`/`toUtc` — границы дня), открытые диапазоны, валидация `from <= to`
- [x] Переиспользуемые виджеты: `DateRangeFilterChip` (чип с форматами «01.06 – 09.06» / «с…» / «по…»)
- [x] История смен и орг-смены: чип диапазона, `setDateRange` одним перезапросом (offset=0), empty-текст периода; «мёртвые» `filterDateFrom/To` оживлены
- [x] Статистика (личная и орг): пресет XOR произвольный диапазон, DTO/домен с nullable `period` + `range_from`/`range_to`, подпись применённого окна (`appliedRangeLabel`, открытые границы)
- [x] Ошибки секций и пагинированных списков локализуются по `error.code` (INVALID_DATE_RANGE, MISSING_STATS_RANGE, AMBIGUOUS_STATS_RANGE, INVALID_PERIOD)
- [x] Request-token против устаревших ответов в stats-кубитах; мульти-агентное ревью пройдено; `make check` зелёный

---

## Фича — Ставки и расчёт зарплаты `[x]` (`../docs/tasks/payroll/mobile.md`)
- [x] Домен/инфраструктура: `Rate`/`CurrentRate`/`Payroll`/`MyEarnings`, `PayrollDataSource` + `PayrollRepository` (CRUD ставок, отчёт, my-earnings), DI; деньги только int-копейки (`money_format`)
- [x] `MemberResponse.current_rate` (additive nullable) в `Member`/`MemberDto`; толерантный парсинг `rate_type`
- [x] Секция «Ставка» на `member_detail`: блок текущей ставки, история с бейджем «Действующая», мутации только admin (owner read-only), ленивая загрузка (без 403 для employee)
- [x] Модалка `RateFormPage` (CustomRoute): добавление/исправление, ₽×100 без double, подсветка `RATE_EFFECTIVE_FROM_TAKEN`, исходный instant даты при неизменённой дате
- [x] Экран «Мой заработок» (`org_member`): пресеты `PeriodPreset` (день/неделя/месяц, default месяц) + произвольный период, текущая ставка, бейдж смен без ставки
- [x] Экран «Зарплата» (admin/owner): totals + строки по сотрудникам с «К выплате» и unpaid-подсказкой (plural), переход на деталь участника
- [x] `PeriodPresetSelector` (реюз для payroll-экранов); локализация + коды ошибок; мульти-агентное ревью пройдено; `make check` зелёный

---

## Фича — Усиление безопасности `[x]` (`../docs/tasks/security_hardening/mobile.md`)
- [x] **Secure storage токенов**: `AuthTokenStorage` переведён на `flutter_secure_storage` (Keychain/Keystore) с in-memory кэшем для синхронных геттеров; `init()` вызывается в bootstrap (`MainAppCubit`, фаза 3.5) до Dio и `checkAuthStatus`
- [x] **Миграция сессии**: одноразовый перенос токенов из `SharedPreferences` в secure storage без разлогина; гарантированная очистка плейнтекста из `SharedPreferences` (defense-in-depth)
- [x] **Реакция на 423/429 по `error.code`**: `ACCOUNT_LOCKED` (блок submit на login до правки полей), `RATE_LIMIT_EXCEEDED` (login/resend), `TOO_MANY_CODE_ATTEMPTS` (verify: сообщение + сброс кулдауна → CTA «запросить код заново»); всё через `localizedErrorMessage(code:, fallback:)`
- [x] **Офлайн-устойчивость трекера смены**: сетевая ошибка `start/pause/resume/finish` не «глотается» — `actionErrorCode`, плашка «Нет соединения» + кнопка «Повторить» (`retryLastAction`); активная смена и таймер не теряются; офлайн-баннер по `connectivity_plus`; геопуть start не затронут
- [x] Новый part-виджет `shift_connectivity_bars.dart` (`_OfflineBanner`, `_ShiftActionErrorBar`); новые ключи l10n (`errorAccountLocked`/`errorRateLimitExceeded`/`errorTooManyCodeAttempts`/`commonNoConnection`/`commonRetry`/`shiftOfflineBanner`)
- [x] **Тесты** (новые, было 1 файл): `AuthTokenStorage` (save/clear/has + миграция), `AuthInterceptor` (Bearer/401-ветка/нет цикла на auth), маппинг кодов login/verify, `ShiftTrackerCubit` (сетевые ошибки start/finish + ретрай + смена не теряется + офлайн)
- [x] Мульти-агентное состязательное ревью пройдено; `make check` зелёный (analyze — 0 issues, 26 тестов)

---

## Фича — Выпил owner-режима, карты и тяжёлого org-менеджмента `[x]` (`docs/roles_capabilities_audit.md`)
- [x] **Решение**: app только для сотрудника и **admin (read-only дашборд)**; owner и всё управление — в веб-админке. Разбор ролей и итог — `docs/roles_capabilities_audit.md`, план — `docs/refactor_remove_owner_plan.md`
- [x] **Удалены экраны**: work_locations, add_edit_location (Yandex MapKit), org_settings, roles, checklist_templates(+detail), rate_form, super_admin таб
- [x] **Owner-эксклюзив убран**: инвайт-код, удаление/создание организации (инвайт уезжает в админку — `../docs/tasks/invite_code_admin/`)
- [x] **member_detail → read-only**: убраны мутации системной/кастомной роли, overrides, ставок, удаление участника; members без свайп-удаления
- [x] **Расцеплены глобальные репозитории** `LocationRepository` и `OrganizationRoleRepository` (домен/инфра/локатор); из общих репо (checklist/payroll/organization) убраны write-методы, чтения сохранены
- [x] **Yandex MapKit удалён полностью**: пакет `yandex_maps_mapkit_lite`, maven-репозиторий в `android/build.gradle.kts`, поле `yandexMapsApiKey` — снят главный web-блокер
- [x] Сохранены employee-фичи и геопроверка смены (`org.geoCheckEnabled` из модели Organization); адверсариальное ревью пройдено; `make check` зелёный (analyze 0, 36 тестов)

---

## Фича — Поддержка Web `[x]` (`docs/web_support_analysis.md`)
- [x] **Compile-блокеры `dart:io`** убраны: `dio_errors_interception` (SocketException → DioExceptionType), `remote_config` cache cleaner вынесен за conditional import (`_io`/`_stub`, `dart.library.io`)
- [x] **Crashlytics web-safe**: не инициализируется на web (`if (!kIsWeb)`), `TalkerInitializer.crashlytics` стал nullable + guard `?.` — старт на web не падает
- [x] **URL-strategy**: `usePathUrlStrategy()` на web (URL без `#`) через conditional import `lib/core/web/url_strategy*` (`dart.library.js_interop`)
- [x] **Web-гарды**: `upgrader` пропускается на web; `Geolocator.openAppSettings/openLocationSettings` — no-op на web (геологика не тронута, geolocator поддерживает web)
- [x] **Брендинг**: `web/index.html` + `manifest.json` (Smenka, theme `#4A90D9`); `firebase_options` уже содержит web-конфиг; добавлен `flutter_web_plugins` (sdk)
- [x] **`flutter build web --release` собирается** (Wasm dry-run тоже OK); analyze 0, 36 тестов; mobile-поведение не сломано
- [ ] Вне клиента (см. `../docs/tasks/web_cors/`): **CORS на бэке** (рантайм-блокер), HTTPS-хостинг, secure storage на web = IndexedDB (JWT доступны JS — осознанный риск; «правильно» = httpOnly-cookie на бэке)

## Фича — Привязка рабочей точки к смене `[~]` (`../docs/tasks/shift_work_location/mobile.md`)
- [x] **Data**: модель `WorkLocation {id,name,address}` (org-домен; одна модель и для списка точек, и для вложенного объекта смены); `OrganizationRepository.getWorkLocations(orgId)` → `GET /organizations/{org_id}/locations` (`{items:[...]}`); `require_work_location` в `Organization`; `work_location_id` + вложенный `work_location` в `Shift`; параметр `work_location_id` в старте смены
- [x] **UI**: экран выбора точки `work_location_picker` (модалка `CustomRoute`, паттерн `employee_picker`); селектор точки на idle-экране по матрице `geo_check_enabled × require_work_location` (гео вкл → точку определяет сервер, селектор скрыт; гео выкл + require → обязательный выбор + гейтинг кнопки старта; гео выкл → опционально, пункт «Без точки»); показ точки в активной смене, истории, деталях персон/орг (реюз `WorkLocationLine`)
- [x] Локализация; маппинг `WORK_LOCATION_REQUIRED`/`WORK_LOCATION_NOT_FOUND` по `error.code`; все новые поля nullable/additive (обратная совместимость со старым бэком); 3 новых cubit-теста; мульти-агентное ревью (12 агентов, состязательная верификация) + `make check` зелёный
- [ ] **End-to-end**: бэкенд фичи на момент реализации не задеплоен — мобилка построена против согласованного контракта (`backend.md`); полноценно заработает после деплоя бэка

---

## Фича — Штрафы (fines) `[x]` (`../docs/tasks/fines/mobile.md`, смержено `50c1824`/`474c075`)
- [x] **Data**: новый домен `penalty` (`PenaltyTemplate`/`Penalty`/`MyPenalty` + `CreatePenaltyInput`/`UpdatePenaltyInput`), инфра `penalty` (DTO+mappers+`PenaltyDataSource`+`PenaltyRepositoryImpl`, 10 методов: шаблоны, CRUD штрафов, my-penalties); деньги — `int` копейки; `member_id = OrganizationMember.id`
- [x] **Payroll/my-earnings additive**: поля `penalty_amount_minor`/`penalties_count`/`net_amount_minor` (домен+DTO `@Default(0)`), query `include_penalties` (только payroll); `net` может быть отрицательным (не обрезается)
- [x] **State**: `MyPenaltiesCubit`/`MemberPenaltiesCubit` (offset-пагинация), `PenaltyFormCubit` (шаблоны+submit), `ShiftPickerCubit`; `PayrollCubit.setIncludePenalties`
- [x] **UI**: экран «Мои штрафы» (employee); секция «Штрафы» + модалка «Назначить/Исправить» (источник шаблон/кастом, выбор смены, дата одним днём, клиентская валидация) + пикер смены на `member_detail`; «Оштрафовать» на `OrgShiftDetail` (резолв member по `user_id` смены); тумблер + колонки/итоги «Штраф»/«К выплате» на `PayrollPage`; net-блок + ссылка «Мои штрафы» на `MyEarnings`
- [x] **DI** `PenaltyRepository` через `RepositoryProvider` (готовый Dio); роуты `MyPenaltiesRoute` + `CustomRoute` `PenaltyFormRoute`/`ShiftPickerRoute`; l10n; коды `PENALTY_NOT_FOUND`/`PENALTY_TEMPLATE_NOT_FOUND` по `error.code`
- [x] **⚠️ Первое пишущее действие мобильного admin/owner над сотрудником** (назначить/исправить/снять штраф) — исключение из read-only мобильного admin, одобрено заказчиком
- [x] `flutter analyze` чисто, `flutter build web` зелёная, 51+8 тестов (маппер penalty); адверсариальное ревью — одиночный проход (параллельные агенты упали по лимиту сессии), найдена+исправлена CRITICAL: пропущенный импорт `Penalty` в `app_router.dart` (скрыт исключением `.gr.dart` из analyze)
- [ ] **End-to-end**: заработает после деплоя бэка (бэк смержен в `main`, но прод-сервера пока нет)

---

## Фича — Web: прод-готовая сборка для деплоя `[x]` (`../docs/tasks/flutter_web_release/mobile.md`)
- [x] **RC-fallback (главный блокер)**: `setDefaults` (`ENDPOINT_PROD=https://api.smenka.pro` хост-only, dio добавляет `/api/v1`; `ENDPOINT_DEV`/`PRIVACY_POLICY`/`MIN_VERSION=0.0.0`/`TECH_WORK=false`) **до** `fetchAndActivate`; широкий `catch` (на web реджекты RC — не `FirebaseException`); `init()` в `timeout(8s)` + `.catchError` — старт не блокируется и сервис всегда регистрируется; бэкстоп `AppConfigException` → экран ошибки конфигурации (не белый). На web без кэша RC приложение стартует на дефолтах и ходит в прод-API.
- [x] **Гео на web**: `getCurrentPosition` целиком в try/catch; отказ → `GeoDenied`→локализованное сообщение; непредвиденная ошибка → `GeoError(code: GEO_UNAVAILABLE)` → `error_localization` → понятный текст, без краша. Геопроверка `geoCheckEnabled` работает как на нативе.
- [x] **Токены на web** (verify-only): `flutter_secure_storage` через IndexedDB, `init()` web-safe (try/catch), рефреш/разлогин корректны — правок не потребовалось.
- [x] **CSP-meta** в `index.html` (self+API+Firebase/Google+объектное хранилище; `wasm-unsafe-eval` для CanvasKit); сборка с `--csp` (dart2js без eval).
- [x] **Воспроизводимая сборка**: `Dockerfile` (multi-stage `cirruslabs/flutter:3.41.2`→`nginx:1.27` SPA-fallback `nginx.conf`), `make build-web`/`docker-web`, CI `release-web.yml`→`ghcr.io/becandier/smenka_web` + `ci.yml` (analyze+test на PR). `firebase_options.dart` закоммичен (web-конфиг не секрет; нужен CI).
- [x] `make check` зелёный (analyze 0, 71 тест); адверсариальное мульти-агентное ревью (5 измерений + верификация) — найдено и исправлено 3 блокера (RC `on FirebaseException` не ловит web-реджекты; CSP без `--csp`/`unsafe-eval` → белый экран; `firebase_options.dart` в `.gitignore` ломал CI) + 2 major (CSP-хост хранилища; nginx gzip для `.js`).
- [ ] **Деплой**: образ собирается в CI; поднятие сервиса `web` в compose/Caddy и DNS `app.smenka.pro` — DevOps корня (VPS пока нет).

---

## Фича — OAuth-вход (Google/Apple) `[~]` (`../docs/tasks/oauth_login/mobile.md`)
- [x] **Data**: `OAuthConfig{google?, apple?}`/`OAuthProviderConfig{clientId, enabled}` (домен+DTO+маппер); `AuthRepository`/`AuthRepositoryImpl` — `getOAuthConfig`, `loginWithGoogle`, `loginWithApple` поверх общего `_authenticateAndPersist()` (рефакторинг, тот же паттерн что у `login`/`verify`); `AuthDataSource` — `GET /auth/oauth/config?client_type=`, `POST /auth/oauth/google`, `POST /auth/oauth/apple`
- [x] **LoginCubit**: `google_sign_in ^7.2.0`/`sign_in_with_apple ^8.1.0` напрямую (без Service-слоя); фоновая `_loadOAuthConfig()` (iOS — один запрос `client_type=ios`, google+apple; Android — один запрос `client_type=android`, только Google); `signInWithGoogle`/`signInWithApple` (Apple — iOS-only, guard `!_isIOS`); `LoginResult.cancelled`; ошибки SDK → синтетический `OAUTH_CLIENT_ERROR`
- [x] **Продуктовое решение 2026-07-02**: Apple Sign-In на Android не показываем (только Google) — убран браузерный Apple-флоу с Android целиком (`WebAuthenticationOptions`, `client_type=web`-запрос, `AndroidManifest`-activity, зависимость от несуществующего backend-redirect-эндпоинта)
- [x] **Технический нюанс**: `serverClientId` (Google, Android) берётся из ответа `getOAuthConfig`, а не зашивается в приложение — требование `google_sign_in` v7 (аудиенс `id_token` всегда Web-клиент)
- [x] **Устойчивость**: `isClosed`-guard перед `emit()` в OAuth-завершающих хелперах (гонка при размонтировании страницы), guard `state.isLoading` от повторного тапа кнопки, `requestFilter`/`responseFilter`/`errorFilter` в `TalkerDioLoggerSettings` — тела `/auth/*` не логируются (id_token/identity_token/пароль/токены)
- [x] **UI**: `LoginPage` — кнопки «Продолжить с Google/Apple» под формой (видны только при `googleEnabled`/`appleEnabled`), разделитель «или»; `AppButton` — опц. `icon`; ассет `assets/google_logo.svg`
- [x] Локализация новых кодов (`INVALID_OAUTH_TOKEN`, `OAUTH_EMAIL_NOT_VERIFIED`, `OAUTH_PROVIDER_UNAVAILABLE`, `OAUTH_CLIENT_ERROR`); платформенные заготовки — iOS (`Info.plist` TODO под `GIDClientID`/`REVERSED_CLIENT_ID`, `Runner.entitlements` + `applesignin`)
- [x] Тесты: `LoginCubit` OAuth-конфиг (7 тестов: Android только Google + Apple no-op, iOS оба провайдера, провайдер выключен, ошибка запроса не ломает форму, неподдерживаемая платформа, защита от повторного тапа); `make check` зелёный, 77/77 тестов; мультиагентное ревью (5 измерений + верификация) нашло и исправлено 4 бага
- [ ] **End-to-end (iOS)**: код и клиентская конфигурация готовы, но полный e2e не доступен до внешних шагов — реальные `REVERSED_CLIENT_ID`/`GIDClientID`/Apple-провижининг из консолей, уточнение в `admin.md` про Web Client ID для `(google, android)` (детали — `../docs/tasks/oauth_login/STATUS.md`, «Открытые вопросы к аналитику»)
- [x] **Web-расширение (2026-07-06)**: `_isOAuthSupportedPlatform` включает `kIsWeb` (изначально было явно исключено — владелец обнаружил вживую на `app.smenka.space`, scope расширен). Google на web — GIS `renderButton()`/`authenticationEvents` вместо `authenticate()` (недоступен на web, бросает `UnsupportedError`); Apple на web — `WebAuthenticationOptions(redirectUri: Uri.base.origin)` + `state`-CSRF-проверка (как в admin-треке). `google_sign_in_web` добавлен явной зависимостью (используется напрямую). `web/index.html` — Apple JS SDK script tag + расширенная CSP (`accounts.google.com`/`appleid.cdn-apple.com`/`appleid.apple.com`)
- [ ] **Тесты web-веток**: `kIsWeb`-условия физически недостижимы под VM-раннером `flutter test` (нужен `--platform chrome`, не настроен) — верификация вручную в браузере после деплоя

---

## Фича — Чек-листы на рабочих точках (checklist_work_location) `[x]` (`../docs/tasks/checklist_work_location/mobile.md`, смержено `063efea`)
- [x] **Data (аддитивно)**: `EffectiveChecklistTemplate`/`EffectiveChecklistTemplateDto` — новое поле `locationIds` (`@Default(<String>[])`); отсутствие `location_ids` в ответе старого бэка → пустой список, парсинг не падает (тесты на оба случая)
- [x] **UI**: `member_detail` → `_EffectiveSection`/`_EffectiveRow` показывают охват чек-листа точками — пусто → «На всех точках», иначе названия (первые 2 + «+N»); id без резолва в имя (точки ещё не загрузились) → нейтральный текст без перечисления
- [x] **Названия точек не потребовали нового источника**: `MemberDetailCubit` уже держит `OrganizationRepository` (для viewer role) — переиспользован существующий `getWorkLocations(orgId)`, один запрос на экран, не на чек-лист
- [x] **Экран смены — без изменений**: явно проверены все 4 точки показа экземпляров чек-листов (`ShiftChecklistsPage`, `_OrgShiftDetailChecklists`, `_ShiftChecklistsTile`, `_DetailChecklistsSection`) — все уже корректно обрабатывают пустой/уменьшённый список (empty-state или `SizedBox.shrink()`), регрессии нет
- [x] `flutter analyze` чисто, 134/134 теста (+3 новых на обратную совместимость DTO)
- [ ] **End-to-end**: бэкенд фичи на момент реализации не задеплоен — мобилка построена против согласованного контракта (`backend.md` §5.1); заработает после деплоя бэка

---

## Фича — Графики работы и переработки (work_schedules) `[~]` (`../docs/tasks/work_schedules/mobile.md`)
- [x] **Data (аддитивно)**: `Shift`/`ShiftDto` — `workScheduleId`/`scheduleName`/`scheduledStartAt`/`scheduledEndAt`/`lateSeconds`/`finishReason`/`overtime` (все nullable, `null` у персональных смен); `Organization` — `timezone` (`@Default('Europe/Moscow')`); новый домен `work_schedule/` (`WorkSchedule`, `MySchedules`, `WorkScheduleRepository`)
- [x] **Старт смены**: `ShiftTrackerCubit` резолвит эффективный набор графиков по org+точке (`_loadSchedules`) — 0+`requireSchedule` блокирует, 1 подставляется автоматически (не ломает `shift_quick_start`), >1 требует выбора всегда; запоминание по паре org+точка (`WorkScheduleContextStorage`, не в глобальном DI); `SCHEDULE_NOT_AVAILABLE`/`SCHEDULE_NOT_FOUND` → сброс + перезапрос. Модалка выбора `WorkSchedulePickerPage` — без своего cubit (список уже загружен)
- [x] **Активная смена**: строка плана/опоздания под таймером (`_SchedulePlanLine`, нейтральный тон); организация резолвится по `activeShift.organizationId`, не по селектору idle-экрана (важно на холодном старте с уже активной сменой)
- [x] **Завершённая смена**: план/опоздание/причина завершения в `_DetailInfoSection`; заявка на переработку — `_OvertimeSection` + модалка `OvertimeRequestPage`/`OvertimeRequestCubit` (подача/статус/отмена `pending`); `ShiftDetailCubit` расширен ленивой загрузкой организации (только при наличии графика) и владением отменой заявки
- [x] **Личный заработок**: `_PlanVsFactCard` — «По графику»/«Разница» (мягкие формулировки) + согласованная переработка; скрыта, если график не используется (план==факт)
- [x] **Таймзона организации**: `core/utils/org_timezone.dart` на пакете `timezone` (dart-lang, `data/latest_10y.dart`) — не рукописная таблица офсетов (была бы неверна при DST); фолбэк на UTC при незнакомой зоне
- [x] `flutter analyze` чисто, `flutter test` зелёный (159/159, включая новые группы: выбор графика 10 тестов, `ShiftDetailCubit` 5, `OvertimeRequestCubit` 2, `org_timezone` 3), `flutter build web --release` собирается
- [ ] **End-to-end**: бэкенд/админка фичи на момент реализации ещё не задеплоены — мобилка построена против согласованного контракта (`backend.md`); заработает после деплоя бэка

---

## Фича — Центр уведомлений и прохождение тестов (notifications + employee_tests) `[~]` (`../docs/tasks/notifications/mobile.md`, `../docs/tasks/employee_tests/mobile.md`)
- [x] **notifications — Data**: домен `notification/` (`AppNotification`), `NotificationDataSource`/`NotificationRepositoryImpl` (`/notifications`, `/notifications/unread-count`, `POST .../read`, `POST .../read-all`)
- [x] **notifications — глобальный кубит**: `NotificationsCubit` (`lib/shared/notifications/`, по образцу `AuthCubit`) — счётчик непрочитанных в конструкторе (бейдж на всех 4 табах), лента лениво на `NotificationsPage`; `markRead`/`markAllRead` синхронно обновляют и ленту, и бейдж
- [x] **notifications — UI**: `NotificationBellButton` в аппбаре 4 табов (Смена/История/Организации/Профиль); `NotificationsPage` — лента pull-to-refresh + пагинация, «Прочитать все»; переход по тапу — расширяемый маппинг `type → route` (`navigateForNotification`), `test_assigned` → `TestAttemptRoute`, незнакомый тип — no-op (форвард-совместимость)
- [x] **employee_tests — Data**: домен `employee_test/` (`TestAssignment`, `TestAttempt`+снимок вопросов, `TestResult`, `TestSubmitAnswer`); единый `TestDataSource` на `/my/test-assignments*` + `/my/test-attempts*` (по образцу `ChecklistDataSource`), `TestRepositoryImpl`
- [x] **employee_tests — «Мои тесты»**: `MyTestsCubit` (пагинация + фильтр по организации, скрыт при ≤1 организации), точка входа — пункт в хабе организации (`_OrgNavigationSection`, предвыбор `initialOrganizationId`)
- [x] **employee_tests — прохождение**: `TestAttemptCubit` — резолв при входе (резюме открытой попытки / блок «уже сдан»-«лимит исчерпан» / старт новой), защита от гонки `TEST_ATTEMPT_IN_PROGRESS` (один переспрос без риска рекурсии), локальный выбор ответов отдельно от снимка вопросов, `shuffleQuestions` — перемешивание на клиенте; экраны `_FillingView`/`_ResultView`/`_BlockedView`, ошибки строго по `error.code`
- [x] **DI**: `NotificationRepository`/`TestRepository` — фиче-репозитории (`RepositoryProvider(create:)` в `success_app` с готовым `dio`, не в локаторе); кубиты независимы друг от друга — связь только через навигацию
- [x] Локализация новых строк + кодов ошибок (`NOTIFICATION_NOT_FOUND`, `TEST_ATTEMPTS_EXHAUSTED`, `TEST_ALREADY_PASSED`, `TEST_ATTEMPT_ALREADY_SUBMITTED`, `TEST_ATTEMPT_IN_PROGRESS`, `TEST_TEMPLATE_ARCHIVED`, `TEST_ASSIGNMENT_NOT_FOUND`)
- [x] `flutter analyze` чисто, `flutter test` зелёный (202/202, включая новые группы: `notifications_cubit` 3, `notification_mapper`, `my_tests_cubit` 3, `test_attempt_cubit` 14, `test_mapper`), `make gen`/`make loc` прогнаны
- [ ] **Открытые вопросы к аналитику** (не блокируют, обработаны консервативно — см. `docs/ARCHITECTURE.md`): `TestTemplateBrief.shuffleQuestions` и `TestAssignmentAttemptBrief.id`/`status` сделаны аддитивными/nullable — `backend.md` не гарантирует их явно в кратких списках полей
- [ ] **End-to-end**: бэкенд фичи на момент реализации ещё не задеплоен (STATUS: `notifications`/`employee_tests` backend — `todo`) — мобилка построена против согласованного контракта (`backend.md`); заработает после деплоя бэка

---

## Фича — Вход по логину или email (admin_created_accounts) `[~]` (`../docs/tasks/admin_created_accounts/mobile.md`)
- [x] **Вход**: поле «Email» на экране входа переименовано в «Email или логин» только для режима логина (регистрация не изменилась) — обычная текстовая клавиатура, без валидации формата, `trim` перед отправкой; `LoginState.email` → `identifier`, `isFormValid` для входа проверяет непустоту вместо формата email
- [x] **Контракт**: `POST /auth/login` шлёт `{"login": …, "password": …}` вместо `{"email": …}` (`AuthRepository`/`AuthDataSource.login`); `INVALID_CREDENTIALS` → «Неверный логин или пароль» (замаплен в `error_localization.dart`, раньше явного маппинга не было)
- [x] **Web-автозаполнение не тронуто**: autofill-хинты (`username` первым, `email` запасным) и `finishAutofillContext` по успеху/`register→needsVerification` — без изменений; лейбл/клавиатура переключаются по `state.isLogin` без пересборки `AutofillGroup`/полей на каждый символ (`login_autofill_web`/`web_password_update_prompt` не регрессируют)
- [x] **Данные**: `User.email`/`UserDto.email` — nullable (учётка без email); `User.login`, `Member.userLogin` — новые аддитивные поля (заполнены только у админ-созданных учёток). Общий чистый хелпер `resolveContactLabel(email, login)` (`lib/core/utils/contact_label.dart`) + геттеры `User.contactLabel`/`Member.contactLabel`
- [x] **UI**: везде, где раньше безусловно выводился email (`_ProfileHeader`, `_PersonalInfoSection` — лейбл переключается на «Логин», `_MemberTile`, member_detail `_HeaderSection`, `EmployeePickerPage`) — переход на `contactLabel`; общий виджет `ContactLabelText` (`lib/widgets/`) скрывает строку целиком, если показывать нечего (никаких пустых/«—» строк). `ShiftAuthorBlock`/статистика (`Shift.userEmail`, `OrgStats.userEmail`) не тронуты — по `backend.md` эти ответы `user_login` не получают, и виджет уже скрывал пустой email
- [x] `flutter analyze` чисто, `flutter test` зелёный (244/244, включая новые: `login_state_test` 6, `login_cubit_test` (обновлён), `contact_label_test` 5, `user_mapper_test` 3, `member_mapper_test` 4), `flutter build web --no-tree-shake-icons` собирается, `/code-review` + `/simplify` прогнаны
- [ ] **End-to-end**: бэкенд фичи на момент реализации ещё не задеплоен (STATUS: `backend` — `in_progress`) — мобилка построена против согласованного контракта (`backend.md`); шлёт новое поле `login`, поэтому деплоится строго после бэка

---

## Фича — Прозрачность ручных правок и начисления (manual_time_entry) `[~]` (`../docs/tasks/manual_time_entry/mobile.md`)
- [x] **Пометки на смене**: `Shift`/`ShiftDto` — `isManual`/`isEdited` (`@Default(false)`), `manualNote`, `editedAt`, `createdByName`/`editedByName` (только орг-эндпоинты), `isDeleted` (все аддитивные, безопасные дефолты); чип «Добавлена/Изменена администратором» в `_ShiftCard` (история), баннер `_ManualNoticeSection` с комментарием в `shift_detail` — сотрудник только читает, действий (оспорить/подтвердить) нет
- [x] **Уведомления**: `notification_navigation.dart` — новые `case 'shift_manual_changed'` (деталь смены, без перехода при `action == "deleted"`) и `case 'payroll_adjustment_changed'` (экран «Мои начисления»); поиск смены без прямого «по id»-эндпоинта — `findShiftByExactStart` (`core/utils/shift_lookup.dart`) сужает `GET /shifts` точным окном `started_at`; `ShiftDetailRoute`/`MyAdjustmentsRoute` дополнительно на root-уровне для пуша из уведомлений без орг-контекста
- [x] **«Мои начисления»**: новый экран `my_adjustments/` по образцу `my_penalties` (домен/инфра `adjustment/`, `MyAdjustmentsCubit`, offset-пагинация + фильтр периода); сумма со знаком (`+`/`−`), тап по строке со `shiftId` — переход на смену
- [x] **«Мой заработок»**: `MyEarnings`/`MyEarningsDto` — `adjustmentAmountMinor`/`adjustmentsCount` (аддитивно, `@Default(0)`); строка «Начисления и удержания» рядом со штрафами (скрыта при `adjustmentsCount == 0`), «К выплате» — `netAmountMinor` с бэка без пересчёта на клиенте
- [x] **DI**: `AdjustmentRepository` — фиче-репозиторий (`RepositoryProvider(create:)` в `success_app`, готовый `dio`, не в локаторе)
- [x] **Расхождение с ТЗ**: `NotificationOut`/payload `payroll_adjustment_changed` не несёт `organization_id` — клиент резолвит орг сам через `OrganizationRepository.getAll()` (одна организация → прямой переход, несколько → информационная подсказка открыть «Мой заработок» вручную)
- [x] `flutter analyze` чисто, `flutter test` зелёный (262/262, включая новые: `adjustment_mapper_test` 6, `shift_manual_fields_mapper_test` 5, `my_earnings_adjustment_fields_mapper_test` 3, `shift_lookup_test` 4), `flutter build web --release --no-tree-shake-icons` собирается, `/code-review` + `/simplify` прогнаны
- [ ] **End-to-end**: бэкенд смержен в `main` (STATUS: `backend` — `done`, не задеплоен) — мобилка построена против согласованного контракта; заработает после деплоя бэка

---

## Фича — Деталь собственной смены (shift_self_detail) `[x]` (`../docs/tasks/shift_self_detail/mobile.md`)
- [x] **Новый эндпоинт**: `ShiftRepository.getShiftById`/`ShiftDataSource.getShiftById` — `GET /shifts/{shift_id}` (своя смена — персональная и орг, где пользователь сотрудник); чужая/несуществующая/soft-deleted → `404 SHIFT_NOT_FOUND`
- [x] **Костыль убран**: `core/utils/shift_lookup.dart` (`findShiftByExactStart` — поиск смены точным окном `started_at` через `GET /shifts`) удалён вместе с тестом; оба перехода, ранее зависевшие от него, переведены на прямой запрос по id
- [x] **Переход из уведомления** `shift_manual_changed` (`notification_navigation.dart`, `_navigateToShift`) — открывает смену по `payload['shift_id']` напрямую; `started_at` из payload больше не читается, поэтому сдвиг начала смены админом после отправки уведомления переход не ломает
- [x] **Переход из «Мои начисления»** (`my_adjustments/view/my_adjustments_page.dart`, `_MyAdjustmentTile._openShift`) — открывает смену по `adjustment.shiftId` напрямую, без привязки к `occurred_at` начисления (которое админ мог переопределить независимо от `started_at` смены)
- [x] **Недоступная смена**: оба перехода теперь показывают `localizedErrorMessage(code: error.code, fallback: error.message)` вместо общего текста — `SHIFT_NOT_FOUND` маппится в «Смена не найдена» (тот же маппинг, что уже используют `shift_detail`/`org_shift_detail`)
- [x] `flutter analyze` чисто, `flutter test` зелёный (260/260, включая новый `test/data/infrastructure/shift/shift_repository_impl_test.dart`; `shift_lookup_test` удалён), `flutter build web --release --no-tree-shake-icons` собирается, `/code-review` прогнан (1 находка — отсутствие теста нового метода репозитория — устранена)
- [ ] **End-to-end**: бэкенд на ветке `feature/shift-self-detail` на момент реализации мобилки (STATUS: `backend` — `in_progress`) — мобилка построена против согласованного контракта (`backend.md`); заработает после деплоя обоих треков

---

## Фича — Старт смены только в окне графика (schedule_window_enforcement) `[~]` (`../docs/tasks/schedule_window_enforcement/mobile.md`)
- [x] **Прод-баг**: доступность старта раньше зависела только от наличия графика — после авто-финиша смены в конце окна кнопка «Начать смену» оставалась активной со старым списком графиков до перезагрузки экрана; бэк теперь отклоняет старт вне окна (`SCHEDULE_WINDOW_CLOSED`)
- [x] **Данные**: `MySchedules.earlyStartMinutes` (`@Default(0)`, обратная совместимость со старым бэком), `WorkSchedule.isStartableAt`/`earliestStartAt` — правило S1, обе границы окна включительно; `can_start_now` из ответа сознательно не парсится (верен только на момент ответа)
- [x] **`ShiftTrackerCubit`**: idle-тикер (1с, тот же принцип, что и у тикера активной смены) пересчитывает стартуемость, сбрасывает выбор закрывшегося графика, дебаунсит (5с) перезапрос при закрытии ближайшего окна; принудительный перезапрос — после авто-финиша смены, при возврате видимости экрана (`onAppResumed`/возврат на таб «Смена» — `AutoRouteAwareStateMixin`/`didChangeTabRoute`); `SCHEDULE_WINDOW_CLOSED` на старте — сброс выбора + перезапрос (как `SCHEDULE_NOT_AVAILABLE`)
- [x] **UI**: `_WorkScheduleSelector` приглушает нестартуемый график + подпись-причина («Смену можно начать с {time}» / «закончился, ближайший старт завтра в {time}»); `WorkSchedulePickerPage` приглушает и блокирует тап по нестартуемым карточкам, оставляя их видимыми
- [x] `flutter analyze` чисто, `flutter test` зелёный (268/268, включая новую группу «окно графика» в `shift_tracker_cubit_test.dart` через `package:fake_async` и `work_schedule_dto_test.dart` на обратную совместимость), `make gen` прогнан, `/code-review` + `/simplify` прогнаны
- [ ] **End-to-end**: бэкенд фичи на момент реализации мобилки ещё не задеплоен (STATUS: `backend` — см. `STATUS.md`) — мобилка построена против согласованного контракта (`backend.md`); заработает после деплоя бэка

---

## Фича — Старт без закрытого необязательного графика (optional_schedule_start) `[x]` (`../docs/tasks/optional_schedule_start/mobile.md`)
- [x] **Домен**: `MySchedules.startableSchedulesAt(now)` — единая выборка через существующий `WorkSchedule.isStartableAt`; формула окна не дублируется
- [x] **Обычный старт**: автоподстановка, сохранённый выбор и обязательность выбора считают только стартуемые графики; optional при 0 стартуемых отправляет запрос без `work_schedule_id`, required остаётся заблокирован; idle-тикер очищает закрывшийся и подставляет единственный открывшийся график
- [x] **Geo-check**: picker открывается только при нескольких стартуемых графиках; при 0 optional старт продолжается с теми же координатами без графика, при 1 — сразу с ним
- [x] **Geo-fallback**: после выбора точки действует та же выборка; закрытый optional-график не блокирует фото-старт и не уходит в запросе
- [x] **Защита от гонки**: непосредственно перед `POST /shifts/start` выбранный id повторно проверяется по текущему времени; `SCHEDULE_WINDOW_CLOSED` по-прежнему очищает выбор и обновляет набор
- [x] `make check` зелёный: analyze без замечаний, 455/455 тестов; новые регрессии — обычный старт, geo-check, geo-fallback и открытие окна
- [ ] **End-to-end**: требует совместного релиза с backend fallback для старых нативных клиентов; нативная публикация вне scope

---

## Фича — Промо установки PWA (pwa_install_promo) `[x]` (`../docs/tasks/pwa_install_promo/mobile.md`)
- [x] **Только web, бэкенда нет**: фича полностью клиентская. Весь JS-interop — в одном файле `lib/core/pwa/pwa_install_platform_web.dart` за conditional export (`dart.library.js_interop`, как у `url_strategy`); на native/VM подключается no-op `pwa_install_platform_stub.dart`, поэтому нативные сборки и тесты браузерного кода не видят. Новая прямая зависимость `web: ^1.1.1` — ровно под этот файл
- [x] **Детект**: `display-mode: standalone` + легаси `navigator.standalone` (старые iOS Safari) → в установленном PWA промо и иконка не показываются вовсе; `beforeinstallprompt` перехватывается с `preventDefault` и хранится для отложенного `prompt()`; `appinstalled` скрывает точки входа; iOS/iPadOS определяется по UA (+ `maxTouchPoints` для iPadOS, который маскируется под macOS)
- [x] **Состояние**: глобальный `PwaInstallCubit` (`lib/shared/pwa/`, по образцу `AuthCubit`/`NotificationsCubit`) — независим от других кубитов, знает только `PwaInstallPlatformApi` + `PwaPromoStorage` (SharedPreferences, ключ `pwa_install_promo_shown`; на web это localStorage, отметка привязана к браузеру и переживает перелогин)
- [x] **Разовое промо**: `MainRouterPage` (шелл авторизованной зоны) в post-frame просит кубит `requestFirstRunPromo()`; тот выдерживает 3с (Chromium присылает `beforeinstallprompt` уже после загрузки страницы) и выставляет `promoRequested` → шелл пушит `PwaInstallRoute` (`/install-app`, CustomRoute-модалка). Открытие модалки (авто или вручную) помечает промо показанным — автоматически оно больше не всплывает
- [x] **Модалка по платформам**: Chromium — кнопка «Установить» c нативным `prompt()` (исход не разбираем, просто закрываем) + «Позже»; iOS — пошаговая инструкция «Поделиться → На экран „Домой“»; прочие — универсальная подсказка про меню браузера. Содержимое реактивно: пойманный во время показа `beforeinstallprompt` тут же заменяет инструкцию на кнопку
- [x] **Постоянная точка входа**: `PwaInstallButton` в аппбаре трекера смены; сам схлопывается вне web / в standalone / после `appinstalled`
- [x] **Вне scope (не трогали)**: `web/manifest.json`, иконки, сервис-воркер, аналитика конверсии
- [x] `make gen` + `make loc` прогнаны, `make check` зелёный (290/290, включая новый `test/shared/pwa/pwa_install_cubit_test.dart` — 17 тестов), `flutter build web --release --csp --no-tree-shake-icons` собирается (web-реализация реально попадает в бандл — проверено grep'ом по `main.dart.js`)

---

## Фича — Тарифы и подписки (tariffs) `[~]` (`../docs/tasks/tariffs/mobile.md`)
- [x] **Данные**: additive nullable `Organization.subscription` (`OrganizationSubscription` — `status`/`daysLeft`/`currentPeriodEnd`/`graceEndsAt`, `enum SubscriptionStatus` c `value`/`fromValue`, незнакомый статус → `null` без падения); модель мапит только подмножество backend-контракта `SubscriptionResponse`, нужное баннеру (лимиты/фичи/цена мобилке не нужны — гейтинга фич в мобилке нет)
- [x] **Баннер**: derived-геттер `OrganizationSubscription.banner` → freezed sealed union `SubscriptionBanner` (trialing + `daysLeft ≤ 5` → «Пробный период заканчивается через N дней»; `past_due` → «Период оплачен до … Доступ сохранится до …»; `suspended`/`canceled` → «Организация в режиме только для чтения»; `active` — без баннера). Union несёт данные для текста, поэтому виджет `_SubscriptionBanner` — один исчерпывающий switch без null-веток; некликабельный, с общей подписью «Продлите тариф в веб-кабинете»
- [x] **Отдельного Cubit нет**: состояние подписки приезжает вместе с организацией. Размещение — на `OrganizationDetailPage`, а не на главном табе «Смена»: бэк заполняет `subscription` только в `GET /organizations/{org_id}` (единичный fetch), список организаций (питает главный таб) поле никогда не содержит — иначе потребовался бы новый сетевой вызов, что противоречило бы самому ТЗ
- [x] **Ошибки**: `SUBSCRIPTION_INACTIVE`/`PLAN_LIMIT_REACHED`/`PLAN_FEATURE_UNAVAILABLE` в `error_localization.dart`, тексты без слов «оплата»/«тариф»/«долг» там, где виден employee; кнопки завершения/паузы уже начатой смены не блокировались и не трогались (бэк их не гейтит)
- [x] **Находка вне ТЗ**: `join_by_invite` проверяет активность подписки раньше лимита мест — экран приглашения (`invite_links`) может получить и `SUBSCRIPTION_INACTIVE`, не только `PLAN_LIMIT_REACHED`; оба раньше проваливались в общий бакет «сеть/неизвестно» с неверной иконкой и текстом — заведены отдельные финальные состояния `InviteErrorKind.planLimitReached`/`subscriptionInactive`
- [x] `make check` зелёный (367/367), `make gen` + `make loc` прогнаны, `/code-review` + `/simplify` прогнаны
- [ ] **Мерж в `main`** — за аналитиком (корень)

---

## Фича — Единое отображение времени смены в таймзоне организации (shift_timezone_display) `[~]` (`../docs/tasks/shift_timezone_display/mobile.md`)
- [x] **Прод-баг**: `DateTime.parse` UTC-момента шёл прямо в `DateFormat`/`.toLocal()` — организационная смена `04:39:06Z–18:00:00Z` (`Europe/Moscow`) показывалась как `04:39–18:00` вместо `07:39–21:00`; персональная смена на устройстве в другой зоне тоже путала момент с настенным временем
- [x] **Единый time-сервис** `lib/core/time/app_time.dart`: sealed `AppTimeContext.organization(timeZone)` / `.device()` (value equality, `@immutable`) + `AppTime` (`wallTime`/`formatDate`/`formatTime`/`formatDateTime`/`utcBoundsForDay`) — единственная точка форматирования; `.toLocal()` вызывается только внутри `DeviceTimeContext`-ветки. Строится поверх уже существующего `core/utils/org_timezone.dart` (`toOrgLocal`/`orgUtcDayBounds`/`orgLocalDayDiff`, IANA `timezone` package) — не дублирует движок DST
- [x] **Контракт**: `Shift.organizationTimezone`/`ShiftDto.organizationTimezone` — additive nullable (backend `553a235`), `ChecklistInstanceDetail(Dto).organizationTimezone` — additive nullable self-contained detail (backend `d84750c`); маппер не подставляет дефолт вместо `null`. `ShiftTimeContext.timeContext({scopedOrganizationTimezone})`/`ChecklistTimeContext.timeContext()` — единая точка выбора контекста по смене/чек-листу
- [x] **Миграция поверхностей** (аудит — см. `task-3-report.md`): история/детали своей и чужой (орг) смены, паузы, план, время правки, org_shifts список, чек-листы/фото (`captured_at`, антифрод-штамп), штрафы (карточка + форма назначения + shift-picker), корректировки, ставки участника, payroll/my-earnings/org-stats заголовки и календарные фильтры, дедлайны тестов сотрудников, идле-подсказки графика. Платформенные поверхности (уведомления, баннер подписки/tariffs) переведены на тот же сервис с явным `AppTimeContext.device()`, а не оставлены на разрозненном форматировании
- [x] **Календарные фильтры**: org-scoped (org_stats/payroll/my-earnings/my-penalties/my-adjustments/org_shifts, история смен на экране одной организации) строят сутки через `AppTime.utcBoundsForDay` в org-контексте — IANA-сутки 23/25 часов в дни DST, не `add(Duration(days: 1))`; смешанное «Все смены»/персональный контекст — устройство (design.md: один фильтр не может представлять разные календарные сутки нескольких организаций)
- [x] **Архитектурный guard** `test/architecture/time_boundary_test.dart`: сканирует рукописный `lib/**/*.dart` (кроме `.g.dart`/`.freezed.dart`/`.gr.dart`, генерируемой `lib/l10n/app_localizations*.dart` и трёх задокументированных исключений — `app_time.dart`, `org_timezone.dart`, `date_range_picker_page.dart`) на прямой `import 'package:intl/intl.dart'`/`.toLocal()`/`DateFormat(`; проверен внедрённой нарушающей фикстурой (поймал все 3 паттерна, файл удалён)
- [x] **TDD**: `test/core/time/app_time_test.dart` (Москва/Berlin зима-лето/23-25ч DST-сутки/невалидная зона/device — 17 тестов, зелёные под `TZ=UTC|Europe/Moscow|America/Los_Angeles|Pacific/Kiritimati` без расхождений), `test/data/shift/shift_organization_timezone_mapper_test.dart` (rolling-deploy совместимость DTO)
- [x] Никаких non-null assertion (`!`) в рукописном diff (проверено построчно)
- [x] `make check` зелёный (477/477), `make gen` прогнан после каждого изменения freezed-моделей
- [ ] **Backend/admin**: backend review clean, но требуется повторный broad final review и чистый полный `make test`; admin — fix round 2 по ESLint-guard регрессу перед merge (см. `HANDOFF.md`/`STATUS.md`)
- [ ] **End-to-end**: мерж `feature/shift-timezone-display` (backend → admin/mobile web), деплой и read-only проверка прод-кейса `04:39:06Z–18:00:00Z` + `Europe/Moscow` → `07:39–21:00` — за оркестратором (корень)

---

## Фича — Явный выбор рабочей точки при старте смены + точность геолокации (shift_start_location_choice) `[~]` (`../docs/tasks/shift_start_location_choice/mobile.md`)
- [x] **Прод-баг**: сервер молча резолвил ближайшую точку из пересекающихся зон, клиент даже не показывал, что подходящих точек было несколько; вторая проблема — web всегда запрашивал только `LocationAccuracy.medium`, из-за чего мобильный браузер отдавал устаревшую позицию по Wi-Fi/вышкам и сотрудникам на месте писало «вы вне зоны»
- [x] **Новый эндпоинт** `GET /organizations/{org_id}/work-locations/nearby` — `OrganizationDataSource`/`OrganizationRepository.getNearbyWorkLocations` → `Task<NearbyWorkLocations>`; домен `NearbyWorkLocation`/`NearestOutsideWorkLocation`/`NearbyWorkLocations` (freezed + DTO + mapper, по канону остальных сущностей организации)
- [x] **`ShiftTrackerCubit.startShift()`**: новый шаг между геолокацией и резолвом графика — `_resolveWorkLocationForGeoStart` по свежим координатам; 0 точек → `noNearbyWorkLocation` (диалог + подсказка о ближайшей точке вне радиуса, «Повторить» перезапускает весь сценарий с нуля), 1 → подставляется молча без лишнего шага, >1 → `workLocationSelectionRequired` + `NearbyWorkLocationPickerRoute` (bottom-sheet, порядок сервера, бейдж «Ближайшая»), `continueStartAfterWorkLocationSelection` продолжает с выбранной (не обязательно ближайшей) точкой без повторного GPS
- [x] **Резолв графика — по явной точке, не по сырым координатам**: `_resolveScheduleForGeoStart(orgId, workLocationId)` вместо `lat`/`lng` — иначе выбор НЕ ближайшей точки в модалке разошёлся бы с тем, какую точку резолвит бэк для location-only графиков
- [x] **`WORK_LOCATION_OUT_OF_RANGE`** (новый код 403, «гонка «список устарел»») замаплен в `error_localization.dart`; точка/график сбрасываются, сценарий целиком начинается заново со следующего тапа «Начать»
- [x] **Точность на web**: `GeoService` — первая попытка `LocationAccuracy.high` с коротким `webHighAccuracyTimeout` (6с, константа рядом с прочими таймаутами), любая ошибка/таймаут — внутренний шаг (не долетает до пользователя), молчаливый фолбэк на прежний `LocationAccuracy.medium`/`webTimeout` (20с) без изменений. Блокировку старта по погрешности координат НЕ вводили (осознанное решение владельца)
- [x] **Индикатор «Определяем местоположение…»** (`ShiftTrackerState.isLocating`, `_LocatingIndicator`) — только на время самого запроса координат
- [x] **Обновление контекста организации**: `_refreshVisibleContext` (общий хвост `onAppResumed`/`onScreenVisible`) теперь также перечитывает организации — переключение `geoCheckEnabled` админом подхватывается без выхода из приложения, не только pull-to-refresh
- [x] Никаких `!` на nullable в рукописном коде; строковых хардкодов контрактных значений нет (единственный новый код ошибки сравнивается как есть — по образцу существующих `SCHEDULE_NOT_AVAILABLE`/`SCHEDULE_NOT_FOUND` в этом же файле)
- [x] `make gen`/`make loc` прогнаны, `make check` зелёный (см. STATUS.md за числами), `flutter build web --release --csp --no-tree-shake-icons --base-href=/` собирается
- [ ] **Backend**: параллельная дорожка того же ТЗ — контракт `nearby`/`WORK_LOCATION_OUT_OF_RANGE` согласован из `docs/tasks/shift_start_location_choice/backend.md`, но нужно дождаться и смержить
- [ ] **Мерж в `main` + деплой** — за оркестратором (корень)

## Фича — Окно дозаполнения чек-листа после завершения смены (checklist_grace_period) `[~]` (`../docs/tasks/checklist_grace_period/mobile.md`)
- [x] **Read-only по контракту, не по статусу**: `ChecklistFillCubit.readOnly` теперь берётся из серверного `fillAllowed` детали (`loadInstance()`), а не из `shift.status == ShiftStatus.finished`; навигация из истории смен (`_DetailChecklistsSection`) и списка чек-листов (`ShiftChecklistsPage`) переведена с той же заменой на уровне списка (`ChecklistInstance.fillAllowed`)
- [x] **Обратный отсчёт от серверного `fill_deadline_at`**: шапка `ChecklistFillPage` (`_FillDeadlineBanner`) и блок idle-экрана (`_ChecklistGraceBlock`) тикают раз в секунду по инъецируемому `now`, не по «часам устройства напрямую» в смысле вычисления самого окна — окно целиком приходит с сервера
- [x] **Истечение во время заполнения**: клиентский тик по достижении дедлайна локально переводит экран в read-only тем же `PhotoNotice.shiftFinished`, что уже обрабатывает серверный `SHIFT_FINISHED` (фото/отметка пункта) — второй механизм не заводили
- [x] **Точка входа после завершения**: `ShiftTrackerCubit` проверяет последнюю завершённую смену (`Shift.hasIncompleteRequiredChecklists` — дешёвый предфильтр) и, если окно ещё открыто, показывает на idle-экране заметный блок со ссылкой на существующий `ShiftChecklistsRoute`; хук стоит на cold-старте, ручном `finishShift()` и авто-завершении фоновым поллингом
- [x] **Предупреждение при завершении** дополнено фразой про минуты окна (`Organization.checklistGraceMinutes`, additive `int?` по прецеденту `overtimeRequestDays` — контракт явно не гарантирует поле на `GET /organizations`, при `null` фраза просто не показывается)
- [x] `make gen`/`make loc` прогнаны, `make check` зелёный (520/520, из них 6 новых в `shift_tracker_cubit_test.dart` + 5 новых в `checklist_fill_cubit_test.dart`), `flutter build web --release --csp --no-tree-shake-icons --base-href=/` собирается
- [ ] **Backend/admin**: бэкенд-трек (`fill_allowed`/`fill_deadline_at`, `checklist_grace_minutes` в `OrganizationSettings`, финализация статусов на границе окна) делается параллельно другим треком по тому же ТЗ — мобилка на контракте, реальная сквозная проверка возможна только после его готовности
- [ ] **End-to-end**: мерж веток, деплой, проверка на проде трёх состояний (окно открыто/закрыто/истекло во время заполнения) — за оркестратором (корень)

## Фича — Срок хранения фото чек-листов (checklist_photo_retention) `[~]` (`../docs/tasks/checklist_photo_retention/mobile.md`)
- [x] **Контракт**: `ChecklistItemPhoto`/`ChecklistItemPhotoDto` — новые аддитивные поля `purgedAt?`/`expiresAt?` (UTC); отсутствие в ответе старого бэка → `null` (обратная совместимость); маппер прокидывает оба поля без пересчёта
- [x] **Заглушка вместо удалённого фото**: новый общий виджет `PurgedPhotoTile` (иконка + подпись «Удалено», без сети) — используется в трёх местах:
  - `_ItemPhotosSection`/`_PhotoThumb` — для `purgedAt != null` показывает плитку вместо `StorageImage` (GET `/files/{file_id}` не вызывается вовсе), тап показывает пояснение про срок хранения (`context.modals.showInfo`) вместо открытия полноэкранного просмотра
  - `ChecklistPhotoViewerPage` — покрытое свайпом между фото пункта purged-фото показывает ту же заглушку, а не ошибку загрузки
  - `StorageImage` — 410 `FILE_PURGED` при перезапросе ссылки → заглушка вместо общего состояния ошибки, повтор не предпринимается (файл реально удалён); прочие коды ошибки не затронуты — виджет общий, им пользуется и база знаний
- [x] `expiresAt` в модели есть, но в UI сотруднику не показывается (по ТЗ) — прогресс/бейджи (`satisfiedCount`/`photosRequiredMissing`) берутся с сервера как есть, клиентских пересчётов не добавляли
- [x] **Побочная правка**: `checklist_fill_page.dart`/`checklist_photo_viewer_page.dart` перестали импортировать баррель `lib/widgets/_widgets.dart` целиком (перешли на точечные импорты `StorageImage`/`PurgedPhotoTile`/`_section_data.dart`) — баррель тянет `notification_bell_button.dart`/`pwa_install_button.dart` → `core/router/app_router.dart` → `login_page.dart` → `google_sign_in_web/web_only.dart`, что не компилируется под VM-таргет `flutter test`; без сужения виджет-тест `ChecklistPhotoViewerPage` не собирался
- [x] `make gen`/`make loc` прогнаны, `make check` зелёный (550/550, из них 2 новых теста маппера + 2 в `storage_image_test.dart` + 2 в `checklist_photo_viewer_page_test.dart`), `flutter build web --release --csp --base-href=/` собирается
- [ ] **Не покрыто автотестом**: тап-диспетчеризация в `_ItemPhotosSection` (приватный `part of checklist_fill_page.dart`) — та же проблема баррель/роутера у `checklist_fill_page.dart` не решаема сужением импорта (файл напрямую использует `core/router/app_router.dart` для навигации в просмотр), поэтому виджет-тест поверх всей страницы в этом репозитории не собирается на VM-таргете; поведение проверено вручную (тривиальный тернарный диспетч без побочных эффектов) и покрыто тестом `StorageImage`/`ChecklistPhotoViewerPage` на уровне общих виджетов
- [ ] **Backend**: параллельная дорожка того же ТЗ (`purged_at` в БД, Celery-задача `purge_expired_checklist_photos`, 410 `FILE_PURGED`) — мобилка на контракте, реальная сквозная проверка возможна только после его готовности
- [ ] **End-to-end**: мерж веток, деплой, проверка на проде (первые удаления ожидаются ~2026-09-24) — за оркестратором (корень)

## Фича — Смена сотрудника не уходит в персональные молча (shift_personal_guard) `[~]` (`../docs/tasks/shift_personal_guard/mobile.md`)
- [x] **Предвыбор как инвариант** (A1–A4): `ShiftTrackerCubit._ensureContextSelection` вместо разового `_maybePreselectContext`. Выбор восстанавливается после init, на каждый эмит организаций, после ручного завершения и авто-завершения смены (поллинг/сверка), после сверки без активной смены и после 409. Ручной выбор живёт, пока организация доступна; после орг-смены выбор остаётся на её организации; пропавшая организация → правило A, все пропали → персональный контекст
- [x] **Организации не держат init**: предвыбор ждёт только загрузку активной смены, сбой или зависание первого `GET /organizations` (у Dio нет таймаутов) больше не отключают его — список из pull-to-refresh/возврата из фона применяется (правка по ревью)
- [x] **«Начать» без выбора закрыта** при доступных организациях (`ShiftTrackerState.awaitsOrganizationSelection`); без организаций — прежнее поведение (A6)
- [x] **`startShift()` проверяет `canStartShift` целиком** (правка по ревью): «Повторить», «Начать в «X»» модалки и гео-повторы больше не обходят кнопку; при закрытом старте — `StartShiftResult.notStartable`, запрос не уходит
- [x] **Тупик после 409** (правка по ревью): если после перечитки (≤10 с) доступных организаций нет — `personalConfirmationRequired`, ссылка «Начать персональную смену» с модалкой подтверждения и отдельный тост (`errorPersonalShiftNoOrganizations`); флаг снимается при загрузке организаций
- [x] **Плашка и селектор показывают фактический выбор** (A5, решение владельца): `ShiftOrgContext` в отдельной библиотеке `widgets/shift_org_context.dart`; без выбора — индикатор в блоке того же размера, название не показывается; модалка «Начать в «X»» тоже берёт название из выбора
- [x] **`personal_confirmed: true`** только из `startPersonalShift` (B1): `ShiftRepository`/`ShiftDataSource.startShift(personalConfirmed:)`, обычный старт и старт по фото поле не шлют
- [x] **409 `PERSONAL_SHIFT_NOT_CONFIRMED`** (B2): код в состоянии, локализованный тост (`errorPersonalShiftNotConfirmed`), перечитка организаций + предвыбор, без автоповтора старта
- [x] **Вторая правка по ревью**: `canStartShift` проверяет графики только у организаций без гео-проверки (закрытый свайпом выбор графика у гео-организации больше не запирает «Начать»); ошибка действия после 409 пишется в `finally` (не-`Exception` при перечитке не оставляет loading навсегда); повторный старт во время идущего ничего не шлёт, ссылка на персональную смену в это время неактивна; в тупике модалка без «Выбрать организацию» (`offerOrganization`)
- [x] `make loc` и `make gen` (поле состояния, аргумент роута модалки) прогнаны, `make check` зелёный (584/584, из них 34 новых: 22 в `shift_tracker_cubit_test.dart`, 4 в `shift_org_context_test.dart`, 2 в `personal_shift_confirm_page_test.dart`, 4 в `shift_datasource_test.dart`, 2 в `shift_repository_impl_test.dart`); каждый набор новых кейсов кубита падает на версии до соответствующей правки
- [ ] **Не покрыто автотестом**: сборка `_IdleShiftContent` целиком — передача `state.selectedOrganization` в `ShiftOrgContext`, название в модалке «Начать в «X»», показ ссылки по `showPersonalShiftLink`, выбор текста тоста в `BlocListener` (страница не компилируется под VM из-за роутера) — покрыты `ShiftOrgContext` и состояние кубита
- [ ] **Backend**: параллельная дорожка того же ТЗ (`personal_confirmed`, 409 `PERSONAL_SHIFT_NOT_CONFIRMED`) — сквозная проверка после её готовности; порядок выкладки mobile (web) → backend
- [ ] **End-to-end**: мерж ветки, автодеплой web, проверка на проде сценария «экран открыт при смене → завершение → «Начать»» — за оркестратором (корень)

## Фича — Уведомления по чек-листам (checklist_notifications) `[~]` (`../docs/tasks/checklist_notifications/mobile.md`)
- [x] **Навигация новых типов**: `checklist_reminder` → проверка детали экземпляра (`fill_allowed`) → заполнение чек-листа (root-дубль `ChecklistFillRoute`, `/checklist-fill/:shiftId/:instanceId`); окно дозаполнения прошло или экран отвечает ошибкой → тост по коду (`SHIFT_FINISHED`/`error.code`) и история смен; сетевой сбой → только тост. `checklist_overdue`/`checklist_incomplete` → только отметка прочитанным
- [x] **Разбор payload без падений**: чистый `resolveNotificationTarget` (`notification_target.dart`, pattern matching вместо `as String?`); отсутствующий или битый payload любого типа → без перехода. Прежние типы (`test_assigned`, `shift_manual_changed`, `payroll_adjustment_changed`) переведены на тот же разбор без изменения поведения
- [x] **Автообновление счётчика**: `NotificationsCubit` опрашивает `unread-count` раз в 60 с, пока пользователь авторизован и приложение на переднем плане (`AppForegroundSource` на `AppLifecycleState`; на web — Page Visibility через движок Flutter), и сразу при возврате; в фоне и без авторизации не опрашивает; ошибки молча игнорируются; устаревший ответ после `read`/`read-all` отбрасывается
- [x] **Лента при возврате**: открытая `NotificationsPage` (`openFeed`/`closeFeed`) обновляется при возврате в приложение, pull-to-refresh остаётся
- [x] **Выход из аккаунта** останавливает опрос и сбрасывает состояние глобального кубита (данные прошлого пользователя не мелькают следующему)
- [x] `make gen` прогнан (doc-комментарий freezed-состояния), строк не добавлено (`make loc` не нужен); `make check` зелёный (622/622, из них 38 новых: 26 в `notification_target_test.dart`, 9 в `notifications_cubit_test.dart`, 2 в `app_foreground_test.dart`, 1 в `app_router_test.dart`); мутация «опрос без учёта переднего плана» роняет 3 теста кубита
- [x] **Правка по ревью** (6 замечаний; `make gen` — роутер, `make check` 638/638, из них 16 новых; новые тесты падают на коде до правки):
  - сессия авторизации в `NotificationsCubit`: любая смена входа сбрасывает состояние, ответы прошлой сессии (лента через `fetchPaginated(isStale:)`, счётчик, read) отбрасываются — лента прошлого пользователя больше не возвращается после 401 на обновлении;
  - `AuthInterceptor` и несколько вкладок web: перед refresh и перед выходом пара перечитывается из общего хранилища (`AuthTokenStorage.reload()`), обновлённая другой вкладкой пара → повтор без ротации и без выхода; очередь 401 — одна ротация;
  - `checklist_reminder` уводит в историю только по кодам недоступности, 5xx/`INTERNAL_ERROR`/незнакомый код — только сообщение;
  - `_unreadEpoch` растёт до и после `markRead`/`markAllRead` — нет двойного декремента бейджа;
  - `organizationId` у `ChecklistFillPage` — `@queryParam` (переживает F5), при входе без стека «Закрыть» → главная;
  - web: передний план по Page Visibility API (`document.visibilityState` + `visibilitychange`), вкладка, открытая в фоне, не опрашивает
- [x] **Правка по ревью, блокеры выкатки (`AuthInterceptor`)**:
  - выход только при окончательном отказе в refresh (`401 INVALID_TOKEN`); сеть, таймаут, 5xx/502 на автодеплое — без выхода, токены на месте, запрос завершается сетевой/серверной ошибкой;
  - дедлок `QueuedInterceptor` доказан тестом на настоящем `Dio` (повтор с 401/500/сетью висел, вместе с ним — вся очередь ошибок) и устранён: refresh и повтор через отдельные `Dio` без auth-интерсептора; тест оставлен регрессионным
- [x] **Правка по ревью авторизации** (7 пунктов; `make check` 689/689, из них 41 новый; сценарии S1–S5 ревьюера перенесены в `auth_interceptor_sessions_test.dart` с проверками, каждая правка снимается мутацией и роняет свой сценарий):
  - пара из общего хранилища берётся только того же пользователя (`sub` JWT); пара другого пользователя → вкладка `unauthenticated` без `clearTokens`, запрос не повторяется (S4);
  - повтор с парой из хранилища вернул 401 → один refresh её refresh-токеном (S1);
  - повтор `FormData` клонирует тело, тело-поток не повторяется (S2);
  - поколение сессии вкладки (`AuthTokenStorage.sessionGeneration`): ответ запроса прошлой сессии ни на что не влияет; выход/вход во время refresh, а также выход или вход под другим пользователем в другой вкладке — пара не сохраняется, её refresh отзывается (S3);
  - сбой записи пары → кэш источник правды до следующей успешной записи, `reload()` его не откатывает (S5);
  - `logout()` перечитывает хранилище перед отзывом refresh, закрывает сессию локально до сетевого запроса и не стирает чужую сессию;
  - чек-лист, заполненный из уведомления, сразу виден выполненным: сигнал `ChecklistRepository.shiftChecklistsChanged` → плитка вкладки «Смена», экран чек-листов смены, блок окна дозаполнения
- [x] **Повторное ревью авторизации** (4 узкие находки; `make check` 705/705, из них 16 новых; пробы P1–P3 ревьюера перенесены тестами, каждая правка снимается мутацией и роняет свой тест):
  - мутации `AuthTokenStorage` идут очередью: выход во время записи ротированной пары удаляет ключи после неё, пара не остаётся в `localStorage` (P1); `logout` не ждёт записи;
  - refresh отклонён, а в хранилище тот же refresh → выходит только эта вкладка, без `clearTokens`; пару, которую так никто и не сменил, через 30 с стирает `removeStalePair` (P2);
  - `reload`: хранилище без access — пустое, access без refresh — кэш остаётся, `sub` сверяется и у refresh (P3);
  - `ShiftChecklistsCubit` и проверка окна дозаполнения игнорируют устаревшие ответы по номеру загрузки; фоновый сбой оставляет последнее известное состояние
- [ ] **Не покрыто автотестом**: исполнение переходов в `notification_navigation.dart` (push/navigate/тосты) и кнопка «Закрыть» у `ChecklistFillPage` — файлы тянут роутер и не компилируются на VM-таргете; решения покрыты через `notification_target.dart`. DOM-слой `page_visibility_web.dart` — только анализатор
- [ ] **Backend**: параллельная дорожка того же ТЗ (типы и payload уведомлений, Beat-рассылка) — сквозная проверка после её готовности
- [ ] **End-to-end**: мерж ветки, автодеплой web, проверка на проде (напоминание → заполнение; закрытая смена → история; бейдж обновляется без перезахода) — за оркестратором (корень)

## Фича — Web push в PWA и браузере (web_push) `[~]` (`../docs/tasks/web_push/mobile.md`)
- [x] **FCM**: `firebase_messaging 16.3.0` — наименьшая версия без сдвига `firebase_core 4.10.0`, Firebase JS SDK 12.14.0 и нативных SDK; Flutter 3.41.2 не менялся
- [x] **Service worker** `web/firebase-messaging-sw.js` на scope `/firebase-cloud-messaging-push-scope` (регистрирует SDK, с `flutter_service_worker.js` не пересекается): показ из data при скрытом окне, `tag` заменяет уведомление, при видимом окне — без показа; в WebKit — ровно одно уведомление на каждый push (ветка по user agent), нажатие — `focus()` + `postMessage` окну или `openWindow('/?push_notification_id=<id>')`; `no-cache` в `nginx.conf`; версия SDK и web-конфиг сверяются тестом с `firebase_core_web` и `firebase_options.dart`
- [x] **Регистрация устройства** (`PushCubit`): после входа и на каждом запуске при выданном разрешении, Web Locks между вкладками, сессия входа против записи устройства за вышедшего; флаг «выключено» — по пользователю (`sub` JWT), выход его не сбрасывает; устаревшая вкладка (в другой вошёл другой пользователь) сверяет сессию с общим хранилищем и не регистрирует и не удаляет устройство; повтор после сети и 5xx через 1, 5, 15 мин и при возврате во вкладку; `getToken` ограничен 60 с (свежий профиль), `deleteToken`, `POST`/`DELETE` устройства и захват блокировки в `disable()` — ~20 с, ожидание идущей регистрации в `disable()` — 60 + 20 с; пока идёт включение, UI показывает загрузку (таймаут не отменяет операцию браузера — известное ограничение)
- [x] **Выход**: ждёт идущую регистрацию (до 2 с) и передаёт `push_token` в `POST /auth/logout`; отписка браузера (`deleteToken`) и очистка устройства — по концу сессии в браузере (`clearTokens`, отложенная очистка мёртвой пары); выход одной вкладки (`forgetSession`) устройство не трогает; без сети подписка браузера снимается напрямую (`PushSubscription.unsubscribe()`), запись остаётся с пометкой «нужна отписка» для удаления токена в FCM, повтор — во вкладке без входа (запуск, возврат во вкладку, `online`) и при входе; показанные уведомления закрываются
- [x] **Нажатие**: холодный старт по `push_notification_id` (только UUID; параметр стирается до старта роутера), сообщение SW открытому окну, ожидание входа; `GET /notifications/{id}` → тот же переход, что из ленты, чужое — лента
- [x] **Счётчик**: push при видимом окне сразу обновляет бейдж и открытую ленту (пачка — один запрос, скрытые вкладки пропускают)
- [x] **Плашка** на вкладке «Смена» («Включите уведомления» / «Установите на экран „Домой“» на iPhone в Safari, «Не сейчас» на 7 дней) и **переключатель** в профиле (включён / выключен / запрещён в браузере с подсказкой / скрыт)
- [x] `make gen`, `make loc`; `make check` зелёный (844/844); `/code-review` и `/simplify` пройдены, перекрёстное, независимое и повторное ревью учтены
- [x] **Проверка SW**: Node-стенд `test/web/firebase_messaging_sw.test.mjs` (`make test-sw`, вне `make check` — в CI нет Node) и вручную в headless Chrome (CDP `ServiceWorker.deliverPushMessage`, desktop и iPhone UA) — результат в `../docs/tasks/web_push/STATUS.md`
- [ ] **Проверка на проде** после backend-дорожки и ключей Firebase: настоящий токен FCM, доставка, нажатие с переходом и `openWindow`, iPhone в standalone PWA
- [ ] **Нативные push** (APNs, Android) — вне scope; `Podfile.lock` не обновлялся, нативная сборка с `firebase_messaging` не проверялась

## Фича — Уведомления о штрафах (penalty_notifications) `[~]` (`../docs/tasks/penalty_notifications/mobile.md`)
- [x] **Тип `penalty_changed`** → «Мои штрафы» организации из `organization_id` уведомления (`MyPenaltiesTarget` в `notification_target.dart`, `case` в `notification_navigation.dart`); любое `action`, включая `deleted`; без `organization_id` — только отметка прочитанным. Тап по web push — тем же путём (`openNotificationFromPush` → `navigateForNotification`)
- [x] **Расхождение с ТЗ №1**: `AppNotification`/`NotificationDto` не читали `organization_id` из `NotificationOut` — добавлено опциональное `organizationId` (DTO + домен + маппер, `make gen`), контракт API не менялся
- [x] **Расхождение с ТЗ №2**: `MyPenaltiesRoute` был только во вкладке history и в орг-деталях; `context.router.root.push` без регистрации у root строит путь через buildPathTo и кладёт второй шелл `MainRouterRoute` с экраном во вкладке history вместо экрана поверх ленты — добавлен root-дубль `/my-penalties/:orgId` по образцу `/my-adjustments/:orgId`
- [x] **Ревью**: «Свой период» на «Моих штрафах»/«Моих начислениях», открытых с root, пушил `DateRangePickerRoute` в root, где его не было: второй шелл, URL `/history/date-range`, после «Применить» период не применялся, пользователь оказывался на главной второго шелла (у `/my-adjustments/:orgId` — с `manual_time_entry`). Пикер зарегистрирован и у root (`/date-range`, модальный bottom sheet) + тест в `app_router_test.dart`. В браузере (debug web, API подменены): лента → «Мои штрафы»/«Мои начисления» → «Произвольный период» → пикер модально на `/date-range` → период применён (запрос с `date_from`/`date_to`) → «Назад» в ленту; во вкладке «История» пикер по-прежнему на `/history/date-range`
- [x] Тесты: `notification_target_test.dart` (4 действия, payload не нужен, нет/пустой `organization_id`, организация только в payload не используется, `decidePushOpen`), `notification_mapper_test.dart` (`organization_id` есть/нет/null), `app_router_test.dart` (root-регистрация + `@pathParam orgId`); `make check` зелёный (857/857)
- [x] **Проверка в браузере** (debug web, headless Chrome, ответы API подменены): тап по `penalty_changed` в ленте → `/my-penalties/<org>` (отметка прочитанным + `GET .../my-penalties`, экран «Мои штрафы»); холодный старт `/?push_notification_id=<id>` → тот же экран; без `organization_id` — остаёмся в ленте, только отметка прочитанным; смена URL на `/my-penalties/<org>` без входа → `/login`, со входом → экран (как у `/my-adjustments`)
- [ ] Проверка на проде после выкатки backend-дорожки: штраф с админки → уведомление в ленте и push → «Мои штрафы» нужной организации

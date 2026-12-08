import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('ru')];

  /// No description provided for @success.
  ///
  /// In ru, this message translates to:
  /// **'Успешно'**
  String get success;

  /// No description provided for @error.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка'**
  String get error;

  /// No description provided for @loading.
  ///
  /// In ru, this message translates to:
  /// **'Загрузка'**
  String get loading;

  /// No description provided for @techWorks.
  ///
  /// In ru, this message translates to:
  /// **'Технические работы'**
  String get techWorks;

  /// No description provided for @techWorksDescription.
  ///
  /// In ru, this message translates to:
  /// **'В данный момент в приложении производятся технические работы. Приложение будет доступно после их окончания.'**
  String get techWorksDescription;

  /// No description provided for @refresh.
  ///
  /// In ru, this message translates to:
  /// **'Обновить'**
  String get refresh;

  /// No description provided for @attention.
  ///
  /// In ru, this message translates to:
  /// **'Внимание'**
  String get attention;

  /// No description provided for @close.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть'**
  String get close;

  /// No description provided for @deviceNotConnected.
  ///
  /// In ru, this message translates to:
  /// **'Устройство не подключено к сети. Проверьте соединение.'**
  String get deviceNotConnected;

  /// No description provided for @vpnEnabled.
  ///
  /// In ru, this message translates to:
  /// **'VPN включён. Это может повлиять на работу приложения.'**
  String get vpnEnabled;

  /// No description provided for @home.
  ///
  /// In ru, this message translates to:
  /// **'Главная'**
  String get home;

  /// No description provided for @settings.
  ///
  /// In ru, this message translates to:
  /// **'Настройки'**
  String get settings;

  /// No description provided for @enterInDebugMode.
  ///
  /// In ru, this message translates to:
  /// **'Вход в режим разработчика'**
  String get enterInDebugMode;

  /// No description provided for @password.
  ///
  /// In ru, this message translates to:
  /// **'Пароль'**
  String get password;

  /// No description provided for @login.
  ///
  /// In ru, this message translates to:
  /// **'Войти'**
  String get login;

  /// No description provided for @logout.
  ///
  /// In ru, this message translates to:
  /// **'Выйти'**
  String get logout;

  /// No description provided for @cancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get cancel;

  /// No description provided for @passwordIncorrect.
  ///
  /// In ru, this message translates to:
  /// **'Неверный пароль'**
  String get passwordIncorrect;

  /// No description provided for @debugMode.
  ///
  /// In ru, this message translates to:
  /// **'Режим разработчика'**
  String get debugMode;

  /// No description provided for @flavor.
  ///
  /// In ru, this message translates to:
  /// **'Среда'**
  String get flavor;

  /// No description provided for @logs.
  ///
  /// In ru, this message translates to:
  /// **'Логи'**
  String get logs;

  /// No description provided for @azkars.
  ///
  /// In ru, this message translates to:
  /// **'Азкары'**
  String get azkars;

  /// No description provided for @errorOccurred.
  ///
  /// In ru, this message translates to:
  /// **'Произошла ошибка'**
  String get errorOccurred;

  /// No description provided for @errorDescription.
  ///
  /// In ru, this message translates to:
  /// **'К сожалению, что-то пошло не так. Мы уже работаем над исправлением этой проблемы.'**
  String get errorDescription;

  /// No description provided for @tryAgain.
  ///
  /// In ru, this message translates to:
  /// **'Попробовать снова'**
  String get tryAgain;

  /// No description provided for @errorDetails.
  ///
  /// In ru, this message translates to:
  /// **'Детали ошибки'**
  String get errorDetails;

  /// No description provided for @errorVpnDescription.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить необходимые данные для работы приложения. Пожалуйста, выключите VPN и повторите попытку.'**
  String get errorVpnDescription;

  /// No description provided for @light.
  ///
  /// In ru, this message translates to:
  /// **'Светлая'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In ru, this message translates to:
  /// **'Тёмная'**
  String get dark;

  /// No description provided for @system.
  ///
  /// In ru, this message translates to:
  /// **'Системная'**
  String get system;

  /// No description provided for @noData.
  ///
  /// In ru, this message translates to:
  /// **'Нет данных'**
  String get noData;

  /// No description provided for @retry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get retry;

  /// No description provided for @authLogin.
  ///
  /// In ru, this message translates to:
  /// **'Войти'**
  String get authLogin;

  /// No description provided for @authRegister.
  ///
  /// In ru, this message translates to:
  /// **'Зарегистрироваться'**
  String get authRegister;

  /// No description provided for @authEmail.
  ///
  /// In ru, this message translates to:
  /// **'Email'**
  String get authEmail;

  /// No description provided for @authEmailHint.
  ///
  /// In ru, this message translates to:
  /// **'example@mail.com'**
  String get authEmailHint;

  /// No description provided for @authLoginOrEmail.
  ///
  /// In ru, this message translates to:
  /// **'Email или логин'**
  String get authLoginOrEmail;

  /// No description provided for @authLoginOrEmailHint.
  ///
  /// In ru, this message translates to:
  /// **'example@mail.com или логин'**
  String get authLoginOrEmailHint;

  /// No description provided for @authPassword.
  ///
  /// In ru, this message translates to:
  /// **'Пароль'**
  String get authPassword;

  /// No description provided for @authName.
  ///
  /// In ru, this message translates to:
  /// **'Имя'**
  String get authName;

  /// No description provided for @authNameHint.
  ///
  /// In ru, this message translates to:
  /// **'Иван Иванов'**
  String get authNameHint;

  /// No description provided for @authNoAccount.
  ///
  /// In ru, this message translates to:
  /// **'Нет аккаунта? Зарегистрироваться'**
  String get authNoAccount;

  /// No description provided for @authHasAccount.
  ///
  /// In ru, this message translates to:
  /// **'Уже есть аккаунт? Войти'**
  String get authHasAccount;

  /// No description provided for @authOrDivider.
  ///
  /// In ru, this message translates to:
  /// **'или'**
  String get authOrDivider;

  /// No description provided for @authContinueWithGoogle.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить с Google'**
  String get authContinueWithGoogle;

  /// No description provided for @authContinueWithApple.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить с Apple'**
  String get authContinueWithApple;

  /// No description provided for @authVerifyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Подтверждение email'**
  String get authVerifyTitle;

  /// No description provided for @authVerifySubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Код отправлен на {email}'**
  String authVerifySubtitle(String email);

  /// No description provided for @authResendCode.
  ///
  /// In ru, this message translates to:
  /// **'Отправить повторно'**
  String get authResendCode;

  /// No description provided for @authResendCodeTimer.
  ///
  /// In ru, this message translates to:
  /// **'Отправить повторно ({seconds}с)'**
  String authResendCodeTimer(int seconds);

  /// No description provided for @authPasswordMinLength.
  ///
  /// In ru, this message translates to:
  /// **'Минимум 8 символов'**
  String get authPasswordMinLength;

  /// No description provided for @authPasswordNeedLetter.
  ///
  /// In ru, this message translates to:
  /// **'Хотя бы одна буква'**
  String get authPasswordNeedLetter;

  /// No description provided for @authPasswordNeedDigit.
  ///
  /// In ru, this message translates to:
  /// **'Хотя бы одна цифра'**
  String get authPasswordNeedDigit;

  /// No description provided for @authCodeSent.
  ///
  /// In ru, this message translates to:
  /// **'Код отправлен на почту'**
  String get authCodeSent;

  /// No description provided for @authCodeResent.
  ///
  /// In ru, this message translates to:
  /// **'Код отправлен повторно'**
  String get authCodeResent;

  /// No description provided for @authEmailTaken.
  ///
  /// In ru, this message translates to:
  /// **'Пользователь с таким email уже существует'**
  String get authEmailTaken;

  /// No description provided for @authInvalidCredentials.
  ///
  /// In ru, this message translates to:
  /// **'Неверный логин или пароль'**
  String get authInvalidCredentials;

  /// No description provided for @authInvalidCode.
  ///
  /// In ru, this message translates to:
  /// **'Неверный или просроченный код'**
  String get authInvalidCode;

  /// No description provided for @authEmailNotVerified.
  ///
  /// In ru, this message translates to:
  /// **'Email не подтверждён, введите код'**
  String get authEmailNotVerified;

  /// No description provided for @shiftTracker.
  ///
  /// In ru, this message translates to:
  /// **'Смена'**
  String get shiftTracker;

  /// No description provided for @shiftHistory.
  ///
  /// In ru, this message translates to:
  /// **'История'**
  String get shiftHistory;

  /// No description provided for @shiftProfile.
  ///
  /// In ru, this message translates to:
  /// **'Профиль'**
  String get shiftProfile;

  /// No description provided for @shiftStart.
  ///
  /// In ru, this message translates to:
  /// **'Начать смену'**
  String get shiftStart;

  /// No description provided for @shiftPause.
  ///
  /// In ru, this message translates to:
  /// **'Пауза'**
  String get shiftPause;

  /// No description provided for @shiftResume.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить'**
  String get shiftResume;

  /// No description provided for @shiftFinish.
  ///
  /// In ru, this message translates to:
  /// **'Завершить'**
  String get shiftFinish;

  /// No description provided for @shiftSelectOrg.
  ///
  /// In ru, this message translates to:
  /// **'Организация'**
  String get shiftSelectOrg;

  /// No description provided for @shiftOrgBadge.
  ///
  /// In ru, this message translates to:
  /// **'Смена в: {orgName}'**
  String shiftOrgBadge(String orgName);

  /// No description provided for @shiftStartPersonalLink.
  ///
  /// In ru, this message translates to:
  /// **'Начать персональную смену'**
  String get shiftStartPersonalLink;

  /// No description provided for @shiftPersonalConfirmTitle.
  ///
  /// In ru, this message translates to:
  /// **'Начать персональную смену?'**
  String get shiftPersonalConfirmTitle;

  /// No description provided for @shiftPersonalConfirmBody.
  ///
  /// In ru, this message translates to:
  /// **'Персональная смена не привязана к организации: руководитель её не увидит, в отчёты и начисления она не попадёт.'**
  String get shiftPersonalConfirmBody;

  /// No description provided for @shiftPersonalConfirmStartOrg.
  ///
  /// In ru, this message translates to:
  /// **'Начать в «{orgName}»'**
  String shiftPersonalConfirmStartOrg(String orgName);

  /// No description provided for @shiftPersonalConfirmChooseOrg.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать организацию'**
  String get shiftPersonalConfirmChooseOrg;

  /// No description provided for @shiftPersonalConfirmStartPersonal.
  ///
  /// In ru, this message translates to:
  /// **'Всё равно персональную'**
  String get shiftPersonalConfirmStartPersonal;

  /// No description provided for @shiftActive.
  ///
  /// In ru, this message translates to:
  /// **'Смена активна'**
  String get shiftActive;

  /// No description provided for @shiftPaused.
  ///
  /// In ru, this message translates to:
  /// **'Смена на паузе'**
  String get shiftPaused;

  /// No description provided for @shiftElapsed.
  ///
  /// In ru, this message translates to:
  /// **'Время работы'**
  String get shiftElapsed;

  /// No description provided for @shiftPauses.
  ///
  /// In ru, this message translates to:
  /// **'Паузы'**
  String get shiftPauses;

  /// No description provided for @shiftPauseNumber.
  ///
  /// In ru, this message translates to:
  /// **'Пауза {number}'**
  String shiftPauseNumber(int number);

  /// No description provided for @shiftNoPauses.
  ///
  /// In ru, this message translates to:
  /// **'Пауз нет'**
  String get shiftNoPauses;

  /// No description provided for @shiftStarted.
  ///
  /// In ru, this message translates to:
  /// **'Смена начата'**
  String get shiftStarted;

  /// No description provided for @shiftFinished.
  ///
  /// In ru, this message translates to:
  /// **'Смена завершена'**
  String get shiftFinished;

  /// No description provided for @shiftAutoFinishedNotice.
  ///
  /// In ru, this message translates to:
  /// **'Смена завершена автоматически'**
  String get shiftAutoFinishedNotice;

  /// No description provided for @shiftPauseStarted.
  ///
  /// In ru, this message translates to:
  /// **'Пауза начата'**
  String get shiftPauseStarted;

  /// No description provided for @shiftResumed.
  ///
  /// In ru, this message translates to:
  /// **'Смена продолжена'**
  String get shiftResumed;

  /// No description provided for @shiftLocationRequired.
  ///
  /// In ru, this message translates to:
  /// **'Для этой организации требуется геопроверка'**
  String get shiftLocationRequired;

  /// No description provided for @shiftLocationDenied.
  ///
  /// In ru, this message translates to:
  /// **'Доступ к геолокации запрещён'**
  String get shiftLocationDenied;

  /// No description provided for @shiftLocationOutOfRange.
  ///
  /// In ru, this message translates to:
  /// **'Вы находитесь за пределами рабочей зоны'**
  String get shiftLocationOutOfRange;

  /// No description provided for @shiftWorkLocation.
  ///
  /// In ru, this message translates to:
  /// **'Рабочая точка'**
  String get shiftWorkLocation;

  /// No description provided for @shiftWorkLocationSelect.
  ///
  /// In ru, this message translates to:
  /// **'Выберите рабочую точку'**
  String get shiftWorkLocationSelect;

  /// No description provided for @shiftWorkLocationPickerTitle.
  ///
  /// In ru, this message translates to:
  /// **'Рабочая точка'**
  String get shiftWorkLocationPickerTitle;

  /// No description provided for @shiftWorkLocationPickerNone.
  ///
  /// In ru, this message translates to:
  /// **'Без точки'**
  String get shiftWorkLocationPickerNone;

  /// No description provided for @shiftWorkLocationPickerEmpty.
  ///
  /// In ru, this message translates to:
  /// **'У организации нет рабочих точек'**
  String get shiftWorkLocationPickerEmpty;

  /// No description provided for @shiftLocatingIndicator.
  ///
  /// In ru, this message translates to:
  /// **'Определяем местоположение…'**
  String get shiftLocatingIndicator;

  /// No description provided for @shiftNearbyLocationsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Вы рядом с несколькими точками'**
  String get shiftNearbyLocationsTitle;

  /// No description provided for @shiftNearbyIsNearestBadge.
  ///
  /// In ru, this message translates to:
  /// **'Ближайшая'**
  String get shiftNearbyIsNearestBadge;

  /// No description provided for @shiftNearbyDistanceMeters.
  ///
  /// In ru, this message translates to:
  /// **'~{meters} м'**
  String shiftNearbyDistanceMeters(int meters);

  /// No description provided for @shiftNoNearbyLocationTitle.
  ///
  /// In ru, this message translates to:
  /// **'Вы вне рабочих зон'**
  String get shiftNoNearbyLocationTitle;

  /// No description provided for @shiftNoNearbyLocationMessage.
  ///
  /// In ru, this message translates to:
  /// **'Рядом нет ни одной рабочей точки. Подойдите ближе и повторите попытку.'**
  String get shiftNoNearbyLocationMessage;

  /// No description provided for @shiftNoNearbyLocationHint.
  ///
  /// In ru, this message translates to:
  /// **'До ближайшей точки «{name}» ~{meters} м'**
  String shiftNoNearbyLocationHint(String name, int meters);

  /// No description provided for @workScheduleFieldLabel.
  ///
  /// In ru, this message translates to:
  /// **'График'**
  String get workScheduleFieldLabel;

  /// No description provided for @workScheduleSelectPlaceholder.
  ///
  /// In ru, this message translates to:
  /// **'Выберите график'**
  String get workScheduleSelectPlaceholder;

  /// No description provided for @workSchedulePickerTitle.
  ///
  /// In ru, this message translates to:
  /// **'График работы'**
  String get workSchedulePickerTitle;

  /// No description provided for @workScheduleRequiredEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Для вас не настроен график работы. Обратитесь к администратору.'**
  String get workScheduleRequiredEmpty;

  /// No description provided for @workScheduleCrossesMidnight.
  ///
  /// In ru, this message translates to:
  /// **'через полночь'**
  String get workScheduleCrossesMidnight;

  /// No description provided for @workScheduleBadgeCurrent.
  ///
  /// In ru, this message translates to:
  /// **'Идёт сейчас'**
  String get workScheduleBadgeCurrent;

  /// No description provided for @workScheduleStartedMinutesAgo.
  ///
  /// In ru, this message translates to:
  /// **'начался {minutes} мин назад'**
  String workScheduleStartedMinutesAgo(int minutes);

  /// No description provided for @workScheduleStartsInMinutes.
  ///
  /// In ru, this message translates to:
  /// **'Начнётся через {minutes} мин'**
  String workScheduleStartsInMinutes(int minutes);

  /// No description provided for @workScheduleStartsInHours.
  ///
  /// In ru, this message translates to:
  /// **'Начнётся через {hours} ч'**
  String workScheduleStartsInHours(int hours);

  /// No description provided for @workScheduleStartsTodayAt.
  ///
  /// In ru, this message translates to:
  /// **'Начнётся сегодня в {time}'**
  String workScheduleStartsTodayAt(String time);

  /// No description provided for @workScheduleStartsTomorrowAt.
  ///
  /// In ru, this message translates to:
  /// **'Начнётся завтра в {time}'**
  String workScheduleStartsTomorrowAt(String time);

  /// No description provided for @workScheduleStartsOnDateAt.
  ///
  /// In ru, this message translates to:
  /// **'Начнётся {date} в {time}'**
  String workScheduleStartsOnDateAt(String date, String time);

  /// No description provided for @workScheduleAvailableFrom.
  ///
  /// In ru, this message translates to:
  /// **'Смену можно начать с {time}'**
  String workScheduleAvailableFrom(String time);

  /// No description provided for @workScheduleClosedNextTomorrowAt.
  ///
  /// In ru, this message translates to:
  /// **'График «{name}» закончился. Ближайший старт — завтра в {time}'**
  String workScheduleClosedNextTomorrowAt(String name, String time);

  /// No description provided for @shiftPlannedSchedule.
  ///
  /// In ru, this message translates to:
  /// **'По графику: {schedule}, до {time}'**
  String shiftPlannedSchedule(String schedule, String time);

  /// No description provided for @shiftPlannedUntil.
  ///
  /// In ru, this message translates to:
  /// **'По графику: до {time}'**
  String shiftPlannedUntil(String time);

  /// No description provided for @shiftLateNotice.
  ///
  /// In ru, this message translates to:
  /// **'Начало по графику {time}, опоздание {minutes} мин'**
  String shiftLateNotice(String time, int minutes);

  /// No description provided for @overtimeSectionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Переработка'**
  String get overtimeSectionTitle;

  /// No description provided for @overtimeAddButton.
  ///
  /// In ru, this message translates to:
  /// **'Добавить переработку'**
  String get overtimeAddButton;

  /// No description provided for @overtimeCancelButton.
  ///
  /// In ru, this message translates to:
  /// **'Отменить заявку'**
  String get overtimeCancelButton;

  /// No description provided for @overtimeCancelConfirmTitle.
  ///
  /// In ru, this message translates to:
  /// **'Отменить заявку на переработку?'**
  String get overtimeCancelConfirmTitle;

  /// No description provided for @overtimeStatusPending.
  ///
  /// In ru, this message translates to:
  /// **'Переработка {minutes} мин · на согласовании'**
  String overtimeStatusPending(int minutes);

  /// No description provided for @overtimeStatusApproved.
  ///
  /// In ru, this message translates to:
  /// **'Переработка {minutes} мин · согласована'**
  String overtimeStatusApproved(int minutes);

  /// No description provided for @overtimeStatusRejected.
  ///
  /// In ru, this message translates to:
  /// **'Переработка отклонена'**
  String get overtimeStatusRejected;

  /// No description provided for @overtimeFormTitle.
  ///
  /// In ru, this message translates to:
  /// **'Добавить переработку'**
  String get overtimeFormTitle;

  /// No description provided for @overtimeMinutesLabel.
  ///
  /// In ru, this message translates to:
  /// **'Минуты переработки'**
  String get overtimeMinutesLabel;

  /// No description provided for @overtimeMinutesPreset.
  ///
  /// In ru, this message translates to:
  /// **'{minutes} мин'**
  String overtimeMinutesPreset(int minutes);

  /// No description provided for @overtimeCommentLabel.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий'**
  String get overtimeCommentLabel;

  /// No description provided for @overtimeMinutesInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Укажите от 1 до 1440 минут'**
  String get overtimeMinutesInvalid;

  /// No description provided for @overtimeCommentRequired.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте комментарий'**
  String get overtimeCommentRequired;

  /// No description provided for @overtimeSubmit.
  ///
  /// In ru, this message translates to:
  /// **'Отправить'**
  String get overtimeSubmit;

  /// No description provided for @geoPermissionDenied.
  ///
  /// In ru, this message translates to:
  /// **'Для начала смены необходим доступ к геолокации'**
  String get geoPermissionDenied;

  /// No description provided for @geoPermissionDeniedForeverTitle.
  ///
  /// In ru, this message translates to:
  /// **'Геолокация недоступна'**
  String get geoPermissionDeniedForeverTitle;

  /// No description provided for @geoPermissionDeniedForeverMessage.
  ///
  /// In ru, this message translates to:
  /// **'Вы запретили доступ к геолокации. Откройте настройки приложения и разрешите доступ к местоположению.'**
  String get geoPermissionDeniedForeverMessage;

  /// No description provided for @geoOpenAppSettings.
  ///
  /// In ru, this message translates to:
  /// **'Открыть настройки'**
  String get geoOpenAppSettings;

  /// No description provided for @geoServiceDisabledTitle.
  ///
  /// In ru, this message translates to:
  /// **'Геолокация выключена'**
  String get geoServiceDisabledTitle;

  /// No description provided for @geoServiceDisabledMessage.
  ///
  /// In ru, this message translates to:
  /// **'Включите геолокацию на устройстве для начала смены.'**
  String get geoServiceDisabledMessage;

  /// No description provided for @geoOpenSettings.
  ///
  /// In ru, this message translates to:
  /// **'Включить'**
  String get geoOpenSettings;

  /// No description provided for @geoLowAccuracy.
  ///
  /// In ru, this message translates to:
  /// **'Низкая точность GPS — координаты могут быть неточными'**
  String get geoLowAccuracy;

  /// No description provided for @geoPermissionWebTitle.
  ///
  /// In ru, this message translates to:
  /// **'Доступ к геолокации заблокирован'**
  String get geoPermissionWebTitle;

  /// No description provided for @geoPermissionWebMessage.
  ///
  /// In ru, this message translates to:
  /// **'Разрешите доступ к геолокации в настройках сайта (значок 🔒 или ⓘ слева от адреса) и повторите.'**
  String get geoPermissionWebMessage;

  /// No description provided for @geoRetry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get geoRetry;

  /// No description provided for @geoUnsupportedMessage.
  ///
  /// In ru, this message translates to:
  /// **'Геолокация не поддерживается этим браузером. Обновите браузер или используйте другой.'**
  String get geoUnsupportedMessage;

  /// No description provided for @geoInsecureContextMessage.
  ///
  /// In ru, this message translates to:
  /// **'Для доступа к геолокации откройте сайт по защищённому соединению (HTTPS).'**
  String get geoInsecureContextMessage;

  /// No description provided for @geoPermissionDeniedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Нужен доступ к геолокации'**
  String get geoPermissionDeniedTitle;

  /// No description provided for @geoUnavailableTitle.
  ///
  /// In ru, this message translates to:
  /// **'Геопозиция не определена'**
  String get geoUnavailableTitle;

  /// No description provided for @geoUnsupportedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Геолокация не поддерживается'**
  String get geoUnsupportedTitle;

  /// No description provided for @geoInsecureContextTitle.
  ///
  /// In ru, this message translates to:
  /// **'Небезопасное соединение'**
  String get geoInsecureContextTitle;

  /// No description provided for @geoBlockedBySystemTitle.
  ///
  /// In ru, this message translates to:
  /// **'Геолокацию запрещает система'**
  String get geoBlockedBySystemTitle;

  /// No description provided for @geoBlockedBySystemMessage.
  ///
  /// In ru, this message translates to:
  /// **'В браузере доступ разрешён, но система запрещает геолокацию самому браузеру. Включите доступ к геопозиции для браузера в настройках операционной системы.'**
  String get geoBlockedBySystemMessage;

  /// No description provided for @geoBlockedUnknownLevelMessage.
  ///
  /// In ru, this message translates to:
  /// **'Доступ к геолокации заблокирован. Проверьте два уровня: настройки сайта в браузере (значок 🔒 слева от адреса) и разрешение геолокации для браузера в настройках системы.'**
  String get geoBlockedUnknownLevelMessage;

  /// No description provided for @geoHowToFix.
  ///
  /// In ru, this message translates to:
  /// **'Как исправить'**
  String get geoHowToFix;

  /// No description provided for @geoDiagnosticsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Проверка геолокации'**
  String get geoDiagnosticsTitle;

  /// No description provided for @geoDiagnosticsStatusSection.
  ///
  /// In ru, this message translates to:
  /// **'Статус'**
  String get geoDiagnosticsStatusSection;

  /// No description provided for @geoDiagnosticsPermissionSiteLabel.
  ///
  /// In ru, this message translates to:
  /// **'Доступ сайта к геолокации'**
  String get geoDiagnosticsPermissionSiteLabel;

  /// No description provided for @geoDiagnosticsPermissionAppLabel.
  ///
  /// In ru, this message translates to:
  /// **'Доступ приложения к геолокации'**
  String get geoDiagnosticsPermissionAppLabel;

  /// No description provided for @geoDiagnosticsServiceLabel.
  ///
  /// In ru, this message translates to:
  /// **'Службы геолокации устройства'**
  String get geoDiagnosticsServiceLabel;

  /// No description provided for @geoDiagnosticsStateGranted.
  ///
  /// In ru, this message translates to:
  /// **'Разрешено'**
  String get geoDiagnosticsStateGranted;

  /// No description provided for @geoDiagnosticsStateBlocked.
  ///
  /// In ru, this message translates to:
  /// **'Заблокировано'**
  String get geoDiagnosticsStateBlocked;

  /// No description provided for @geoDiagnosticsStateNotRequested.
  ///
  /// In ru, this message translates to:
  /// **'Не запрошено'**
  String get geoDiagnosticsStateNotRequested;

  /// No description provided for @geoDiagnosticsStateUnknown.
  ///
  /// In ru, this message translates to:
  /// **'Неизвестно'**
  String get geoDiagnosticsStateUnknown;

  /// No description provided for @geoDiagnosticsStateOn.
  ///
  /// In ru, this message translates to:
  /// **'Включены'**
  String get geoDiagnosticsStateOn;

  /// No description provided for @geoDiagnosticsStateOff.
  ///
  /// In ru, this message translates to:
  /// **'Выключены'**
  String get geoDiagnosticsStateOff;

  /// No description provided for @geoDiagnosticsRefreshStatus.
  ///
  /// In ru, this message translates to:
  /// **'Обновить статус'**
  String get geoDiagnosticsRefreshStatus;

  /// No description provided for @geoDiagnosticsTestSection.
  ///
  /// In ru, this message translates to:
  /// **'Тест'**
  String get geoDiagnosticsTestSection;

  /// No description provided for @geoDiagnosticsRunTest.
  ///
  /// In ru, this message translates to:
  /// **'Проверить геолокацию'**
  String get geoDiagnosticsRunTest;

  /// No description provided for @geoDiagnosticsTestRunning.
  ///
  /// In ru, this message translates to:
  /// **'Определяем геопозицию…'**
  String get geoDiagnosticsTestRunning;

  /// No description provided for @geoDiagnosticsTestSuccess.
  ///
  /// In ru, this message translates to:
  /// **'Геопозиция получена'**
  String get geoDiagnosticsTestSuccess;

  /// No description provided for @geoDiagnosticsTestCoords.
  ///
  /// In ru, this message translates to:
  /// **'Координаты: {coords}'**
  String geoDiagnosticsTestCoords(String coords);

  /// No description provided for @geoDiagnosticsTestAccuracy.
  ///
  /// In ru, this message translates to:
  /// **'Точность: ±{meters} м'**
  String geoDiagnosticsTestAccuracy(String meters);

  /// No description provided for @geoDiagnosticsInstructionsSection.
  ///
  /// In ru, this message translates to:
  /// **'Что делать'**
  String get geoDiagnosticsInstructionsSection;

  /// No description provided for @geoDiagnosticsSiteStepTitle.
  ///
  /// In ru, this message translates to:
  /// **'Шаг 1. Доступ в браузере'**
  String get geoDiagnosticsSiteStepTitle;

  /// No description provided for @geoDiagnosticsSiteStepBody.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите значок 🔒 (или ⓘ) слева от адреса сайта → «Настройки сайтов» → «Геопозиция» → «Разрешить». Затем обновите страницу.'**
  String get geoDiagnosticsSiteStepBody;

  /// No description provided for @geoDiagnosticsSystemStepTitle.
  ///
  /// In ru, this message translates to:
  /// **'Шаг 2. Доступ в системе'**
  String get geoDiagnosticsSystemStepTitle;

  /// No description provided for @geoDiagnosticsSystemStepMacOs.
  ///
  /// In ru, this message translates to:
  /// **'Системные настройки → Конфиденциальность и безопасность → Службы геолокации: включите службы и разрешите доступ вашему браузеру.'**
  String get geoDiagnosticsSystemStepMacOs;

  /// No description provided for @geoDiagnosticsSystemStepWindows.
  ///
  /// In ru, this message translates to:
  /// **'Параметры → Конфиденциальность и защита → Расположение: включите «Службы определения местоположения» для устройства и доступ для вашего браузера.'**
  String get geoDiagnosticsSystemStepWindows;

  /// No description provided for @geoDiagnosticsSystemStepAndroid.
  ///
  /// In ru, this message translates to:
  /// **'Настройки → Приложения → ваш браузер → Разрешения → «Местоположение» → «Разрешить». Проверьте, что геолокация включена в шторке устройства.'**
  String get geoDiagnosticsSystemStepAndroid;

  /// No description provided for @geoDiagnosticsSystemStepIos.
  ///
  /// In ru, this message translates to:
  /// **'Настройки → Конфиденциальность и безопасность → Службы геолокации: включите службы, затем Настройки → Приложения → Safari → «Геопозиция» → «Спросить» или «Разрешить».'**
  String get geoDiagnosticsSystemStepIos;

  /// No description provided for @geoDiagnosticsSystemStepOther.
  ///
  /// In ru, this message translates to:
  /// **'Разрешите геолокацию вашему браузеру в настройках операционной системы — раздел конфиденциальности или местоположения.'**
  String get geoDiagnosticsSystemStepOther;

  /// No description provided for @geoDiagnosticsNativeStepTitle.
  ///
  /// In ru, this message translates to:
  /// **'Настройки приложения'**
  String get geoDiagnosticsNativeStepTitle;

  /// No description provided for @geoDiagnosticsNativeStepBody.
  ///
  /// In ru, this message translates to:
  /// **'Разрешите доступ к геопозиции для приложения и убедитесь, что службы геолокации устройства включены.'**
  String get geoDiagnosticsNativeStepBody;

  /// No description provided for @geoDiagnosticsOpenLocationSettings.
  ///
  /// In ru, this message translates to:
  /// **'Открыть настройки геолокации'**
  String get geoDiagnosticsOpenLocationSettings;

  /// No description provided for @shiftStartWithPhoto.
  ///
  /// In ru, this message translates to:
  /// **'Начать по фото'**
  String get shiftStartWithPhoto;

  /// No description provided for @geoFallbackTitle.
  ///
  /// In ru, this message translates to:
  /// **'Старт смены по фото'**
  String get geoFallbackTitle;

  /// No description provided for @geoFallbackIntro.
  ///
  /// In ru, this message translates to:
  /// **'Геолокация недоступна. Чтобы не терять учёт времени, выберите рабочую точку и приложите фото — администратор увидит пометку и разберётся.'**
  String get geoFallbackIntro;

  /// No description provided for @geoFallbackLocationStep.
  ///
  /// In ru, this message translates to:
  /// **'1. Рабочая точка'**
  String get geoFallbackLocationStep;

  /// No description provided for @geoFallbackScheduleStep.
  ///
  /// In ru, this message translates to:
  /// **'2. График работы'**
  String get geoFallbackScheduleStep;

  /// No description provided for @geoFallbackPhotoStep.
  ///
  /// In ru, this message translates to:
  /// **'3. Фото'**
  String get geoFallbackPhotoStep;

  /// No description provided for @geoFallbackLocationSelect.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать точку'**
  String get geoFallbackLocationSelect;

  /// No description provided for @geoFallbackScheduleSelect.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать график'**
  String get geoFallbackScheduleSelect;

  /// No description provided for @geoFallbackScheduleLocationFirst.
  ///
  /// In ru, this message translates to:
  /// **'Сначала выберите рабочую точку'**
  String get geoFallbackScheduleLocationFirst;

  /// No description provided for @geoFallbackScheduleEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Доступных графиков нет — обратитесь к администратору'**
  String get geoFallbackScheduleEmpty;

  /// No description provided for @geoFallbackScheduleNotRequired.
  ///
  /// In ru, this message translates to:
  /// **'График не требуется'**
  String get geoFallbackScheduleNotRequired;

  /// No description provided for @geoFallbackCameraPreparing.
  ///
  /// In ru, this message translates to:
  /// **'Проверяем камеру…'**
  String get geoFallbackCameraPreparing;

  /// No description provided for @geoFallbackCameraHint.
  ///
  /// In ru, this message translates to:
  /// **'Сделайте снимок — он подтвердит, что вы на месте.'**
  String get geoFallbackCameraHint;

  /// No description provided for @geoFallbackCameraShoot.
  ///
  /// In ru, this message translates to:
  /// **'Снять'**
  String get geoFallbackCameraShoot;

  /// No description provided for @geoFallbackCameraUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Камера недоступна — приложите файл с изображением.'**
  String get geoFallbackCameraUnavailable;

  /// No description provided for @geoFallbackPickFile.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать файл'**
  String get geoFallbackPickFile;

  /// No description provided for @geoFallbackRetakePhoto.
  ///
  /// In ru, this message translates to:
  /// **'Переснять'**
  String get geoFallbackRetakePhoto;

  /// No description provided for @geoFallbackPhotoProcessing.
  ///
  /// In ru, this message translates to:
  /// **'Готовим снимок…'**
  String get geoFallbackPhotoProcessing;

  /// No description provided for @geoFallbackSubmit.
  ///
  /// In ru, this message translates to:
  /// **'Начать смену'**
  String get geoFallbackSubmit;

  /// No description provided for @geoFallbackStarted.
  ///
  /// In ru, this message translates to:
  /// **'Смена начата, старт помечен как без геопроверки'**
  String get geoFallbackStarted;

  /// No description provided for @errorGeoFallbackPhotoInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось прикрепить фото, попробуйте снять заново'**
  String get errorGeoFallbackPhotoInvalid;

  /// No description provided for @shiftConfirmFinish.
  ///
  /// In ru, this message translates to:
  /// **'Завершить смену?'**
  String get shiftConfirmFinish;

  /// No description provided for @shiftConfirmFinishBody.
  ///
  /// In ru, this message translates to:
  /// **'Вы уверены, что хотите завершить текущую смену?'**
  String get shiftConfirmFinishBody;

  /// No description provided for @confirm.
  ///
  /// In ru, this message translates to:
  /// **'Подтвердить'**
  String get confirm;

  /// No description provided for @historyTitle.
  ///
  /// In ru, this message translates to:
  /// **'История смен'**
  String get historyTitle;

  /// No description provided for @historyEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Нет смен'**
  String get historyEmpty;

  /// No description provided for @historyFilterAll.
  ///
  /// In ru, this message translates to:
  /// **'Все'**
  String get historyFilterAll;

  /// No description provided for @historyFilterActive.
  ///
  /// In ru, this message translates to:
  /// **'Активные'**
  String get historyFilterActive;

  /// No description provided for @historyFilterPaused.
  ///
  /// In ru, this message translates to:
  /// **'На паузе'**
  String get historyFilterPaused;

  /// No description provided for @historyFilterFinished.
  ///
  /// In ru, this message translates to:
  /// **'Завершённые'**
  String get historyFilterFinished;

  /// No description provided for @historyDateFrom.
  ///
  /// In ru, this message translates to:
  /// **'Дата от'**
  String get historyDateFrom;

  /// No description provided for @historyDateTo.
  ///
  /// In ru, this message translates to:
  /// **'Дата до'**
  String get historyDateTo;

  /// No description provided for @historyResetFilters.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить'**
  String get historyResetFilters;

  /// No description provided for @historyContextLabel.
  ///
  /// In ru, this message translates to:
  /// **'Контекст истории'**
  String get historyContextLabel;

  /// No description provided for @historyContextPersonal.
  ///
  /// In ru, this message translates to:
  /// **'Персональные'**
  String get historyContextPersonal;

  /// No description provided for @historyContextAll.
  ///
  /// In ru, this message translates to:
  /// **'Все смены'**
  String get historyContextAll;

  /// No description provided for @historyEmptyOrganization.
  ///
  /// In ru, this message translates to:
  /// **'В этой организации смен пока нет'**
  String get historyEmptyOrganization;

  /// No description provided for @historyEmptyPersonal.
  ///
  /// In ru, this message translates to:
  /// **'Персональных смен пока нет'**
  String get historyEmptyPersonal;

  /// No description provided for @historyEmptyContextHint.
  ///
  /// In ru, this message translates to:
  /// **'Переключите контекст выше, чтобы увидеть другие смены'**
  String get historyEmptyContextHint;

  /// No description provided for @historyEarned.
  ///
  /// In ru, this message translates to:
  /// **'Заработано'**
  String get historyEarned;

  /// No description provided for @historyByRate.
  ///
  /// In ru, this message translates to:
  /// **'По ставке'**
  String get historyByRate;

  /// No description provided for @statsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Статистика'**
  String get statsTitle;

  /// No description provided for @statsPeriodDay.
  ///
  /// In ru, this message translates to:
  /// **'День'**
  String get statsPeriodDay;

  /// No description provided for @statsPeriodWeek.
  ///
  /// In ru, this message translates to:
  /// **'Неделя'**
  String get statsPeriodWeek;

  /// No description provided for @statsPeriodMonth.
  ///
  /// In ru, this message translates to:
  /// **'Месяц'**
  String get statsPeriodMonth;

  /// No description provided for @statsTotalWorked.
  ///
  /// In ru, this message translates to:
  /// **'Отработано'**
  String get statsTotalWorked;

  /// No description provided for @statsShiftCount.
  ///
  /// In ru, this message translates to:
  /// **'Смен'**
  String get statsShiftCount;

  /// No description provided for @statsAverage.
  ///
  /// In ru, this message translates to:
  /// **'Среднее'**
  String get statsAverage;

  /// No description provided for @statsHours.
  ///
  /// In ru, this message translates to:
  /// **'{hours} ч {minutes} мин'**
  String statsHours(int hours, int minutes);

  /// No description provided for @detailTitle.
  ///
  /// In ru, this message translates to:
  /// **'Детали смены'**
  String get detailTitle;

  /// No description provided for @detailStarted.
  ///
  /// In ru, this message translates to:
  /// **'Начало'**
  String get detailStarted;

  /// No description provided for @detailFinished.
  ///
  /// In ru, this message translates to:
  /// **'Конец'**
  String get detailFinished;

  /// No description provided for @detailDuration.
  ///
  /// In ru, this message translates to:
  /// **'Длительность'**
  String get detailDuration;

  /// No description provided for @detailStatus.
  ///
  /// In ru, this message translates to:
  /// **'Статус'**
  String get detailStatus;

  /// No description provided for @detailOrganization.
  ///
  /// In ru, this message translates to:
  /// **'Организация'**
  String get detailOrganization;

  /// No description provided for @detailWorkLocation.
  ///
  /// In ru, this message translates to:
  /// **'Рабочая точка'**
  String get detailWorkLocation;

  /// No description provided for @detailPauses.
  ///
  /// In ru, this message translates to:
  /// **'Паузы'**
  String get detailPauses;

  /// No description provided for @detailPersonal.
  ///
  /// In ru, this message translates to:
  /// **'Персональная'**
  String get detailPersonal;

  /// No description provided for @detailInProgress.
  ///
  /// In ru, this message translates to:
  /// **'В процессе'**
  String get detailInProgress;

  /// No description provided for @detailPlan.
  ///
  /// In ru, this message translates to:
  /// **'План'**
  String get detailPlan;

  /// No description provided for @detailLate.
  ///
  /// In ru, this message translates to:
  /// **'Опоздание'**
  String get detailLate;

  /// No description provided for @detailLateMinutes.
  ///
  /// In ru, this message translates to:
  /// **'{minutes} мин'**
  String detailLateMinutes(int minutes);

  /// No description provided for @detailFinishReason.
  ///
  /// In ru, this message translates to:
  /// **'Причина завершения'**
  String get detailFinishReason;

  /// No description provided for @detailFinishReasonAutoSchedule.
  ///
  /// In ru, this message translates to:
  /// **'Завершена автоматически по графику'**
  String get detailFinishReasonAutoSchedule;

  /// No description provided for @shiftManualAddedBadge.
  ///
  /// In ru, this message translates to:
  /// **'Добавлена администратором'**
  String get shiftManualAddedBadge;

  /// No description provided for @shiftManualEditedBadge.
  ///
  /// In ru, this message translates to:
  /// **'Изменена администратором'**
  String get shiftManualEditedBadge;

  /// No description provided for @shiftManualAddedNotice.
  ///
  /// In ru, this message translates to:
  /// **'Смену добавил администратор'**
  String get shiftManualAddedNotice;

  /// No description provided for @shiftManualEditedNotice.
  ///
  /// In ru, this message translates to:
  /// **'Смену изменил администратор, {date}'**
  String shiftManualEditedNotice(String date);

  /// No description provided for @statusActive.
  ///
  /// In ru, this message translates to:
  /// **'Активна'**
  String get statusActive;

  /// No description provided for @statusPaused.
  ///
  /// In ru, this message translates to:
  /// **'На паузе'**
  String get statusPaused;

  /// No description provided for @statusFinished.
  ///
  /// In ru, this message translates to:
  /// **'Завершена'**
  String get statusFinished;

  /// No description provided for @profileTitle.
  ///
  /// In ru, this message translates to:
  /// **'Профиль'**
  String get profileTitle;

  /// No description provided for @personalInfo.
  ///
  /// In ru, this message translates to:
  /// **'Личные данные'**
  String get personalInfo;

  /// No description provided for @editProfile.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать'**
  String get editProfile;

  /// No description provided for @profileLogin.
  ///
  /// In ru, this message translates to:
  /// **'Логин'**
  String get profileLogin;

  /// No description provided for @myOrganizations.
  ///
  /// In ru, this message translates to:
  /// **'Мои организации'**
  String get myOrganizations;

  /// No description provided for @noOrganizations.
  ///
  /// In ru, this message translates to:
  /// **'Вы не состоите в организациях'**
  String get noOrganizations;

  /// No description provided for @logoutConfirmTitle.
  ///
  /// In ru, this message translates to:
  /// **'Выход'**
  String get logoutConfirmTitle;

  /// No description provided for @logoutConfirmMessage.
  ///
  /// In ru, this message translates to:
  /// **'Вы уверены, что хотите выйти?'**
  String get logoutConfirmMessage;

  /// No description provided for @save.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get save;

  /// No description provided for @phone.
  ///
  /// In ru, this message translates to:
  /// **'Телефон'**
  String get phone;

  /// No description provided for @phoneHint.
  ///
  /// In ru, this message translates to:
  /// **'+7 999 123 45 67'**
  String get phoneHint;

  /// No description provided for @phoneNotSpecified.
  ///
  /// In ru, this message translates to:
  /// **'Не указан'**
  String get phoneNotSpecified;

  /// No description provided for @memberSince.
  ///
  /// In ru, this message translates to:
  /// **'Зарегистрирован с {date}'**
  String memberSince(String date);

  /// No description provided for @profileUpdated.
  ///
  /// In ru, this message translates to:
  /// **'Профиль обновлён'**
  String get profileUpdated;

  /// No description provided for @theme.
  ///
  /// In ru, this message translates to:
  /// **'Тема'**
  String get theme;

  /// No description provided for @roleOwner.
  ///
  /// In ru, this message translates to:
  /// **'Владелец'**
  String get roleOwner;

  /// No description provided for @roleMember.
  ///
  /// In ru, this message translates to:
  /// **'Участник'**
  String get roleMember;

  /// No description provided for @nameRequired.
  ///
  /// In ru, this message translates to:
  /// **'Имя не может быть пустым'**
  String get nameRequired;

  /// No description provided for @organizationsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Организации'**
  String get organizationsTitle;

  /// No description provided for @organizationsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Вы не состоите ни в одной организации'**
  String get organizationsEmpty;

  /// No description provided for @organizationsJoin.
  ///
  /// In ru, this message translates to:
  /// **'Присоединиться'**
  String get organizationsJoin;

  /// No description provided for @organizationsJoinByCode.
  ///
  /// In ru, this message translates to:
  /// **'Присоединиться по коду'**
  String get organizationsJoinByCode;

  /// No description provided for @createOrgTitle.
  ///
  /// In ru, this message translates to:
  /// **'Новая организация'**
  String get createOrgTitle;

  /// No description provided for @createOrgNameLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название организации'**
  String get createOrgNameLabel;

  /// No description provided for @createOrgNameHint.
  ///
  /// In ru, this message translates to:
  /// **'Введите название'**
  String get createOrgNameHint;

  /// No description provided for @createOrgNameRequired.
  ///
  /// In ru, this message translates to:
  /// **'Название не может быть пустым'**
  String get createOrgNameRequired;

  /// No description provided for @createOrgSuccess.
  ///
  /// In ru, this message translates to:
  /// **'Организация создана'**
  String get createOrgSuccess;

  /// No description provided for @joinOrgTitle.
  ///
  /// In ru, this message translates to:
  /// **'Присоединиться к организации'**
  String get joinOrgTitle;

  /// No description provided for @joinOrgCodeLabel.
  ///
  /// In ru, this message translates to:
  /// **'Инвайт-код'**
  String get joinOrgCodeLabel;

  /// No description provided for @joinOrgCodeHint.
  ///
  /// In ru, this message translates to:
  /// **'Введите 8-значный код'**
  String get joinOrgCodeHint;

  /// No description provided for @joinOrgCodeRequired.
  ///
  /// In ru, this message translates to:
  /// **'Код не может быть пустым'**
  String get joinOrgCodeRequired;

  /// No description provided for @joinOrgSuccess.
  ///
  /// In ru, this message translates to:
  /// **'Вы присоединились к {orgName}'**
  String joinOrgSuccess(String orgName);

  /// No description provided for @orgDetailTitle.
  ///
  /// In ru, this message translates to:
  /// **'Организация'**
  String get orgDetailTitle;

  /// No description provided for @orgDetailMembers.
  ///
  /// In ru, this message translates to:
  /// **'Участники'**
  String get orgDetailMembers;

  /// No description provided for @orgDetailMembersCount.
  ///
  /// In ru, this message translates to:
  /// **'{count} участников'**
  String orgDetailMembersCount(int count);

  /// No description provided for @orgDetailLeave.
  ///
  /// In ru, this message translates to:
  /// **'Покинуть организацию'**
  String get orgDetailLeave;

  /// No description provided for @orgDetailLeaveConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Вы уверены, что хотите покинуть организацию?'**
  String get orgDetailLeaveConfirm;

  /// No description provided for @orgDetailLeft.
  ///
  /// In ru, this message translates to:
  /// **'Вы покинули организацию'**
  String get orgDetailLeft;

  /// No description provided for @orgDetailShifts.
  ///
  /// In ru, this message translates to:
  /// **'Смены сотрудников'**
  String get orgDetailShifts;

  /// No description provided for @orgDetailStats.
  ///
  /// In ru, this message translates to:
  /// **'Статистика'**
  String get orgDetailStats;

  /// No description provided for @roleOwnerFull.
  ///
  /// In ru, this message translates to:
  /// **'Владелец'**
  String get roleOwnerFull;

  /// No description provided for @roleAdmin.
  ///
  /// In ru, this message translates to:
  /// **'Администратор'**
  String get roleAdmin;

  /// No description provided for @roleEmployee.
  ///
  /// In ru, this message translates to:
  /// **'Сотрудник'**
  String get roleEmployee;

  /// No description provided for @memberSinceDate.
  ///
  /// In ru, this message translates to:
  /// **'С {date}'**
  String memberSinceDate(String date);

  /// No description provided for @membersTitle.
  ///
  /// In ru, this message translates to:
  /// **'Участники'**
  String get membersTitle;

  /// No description provided for @membersEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Нет участников'**
  String get membersEmpty;

  /// No description provided for @membersMakeAdmin.
  ///
  /// In ru, this message translates to:
  /// **'Назначить администратором'**
  String get membersMakeAdmin;

  /// No description provided for @membersMakeEmployee.
  ///
  /// In ru, this message translates to:
  /// **'Снять администратора'**
  String get membersMakeEmployee;

  /// No description provided for @membersRoleChanged.
  ///
  /// In ru, this message translates to:
  /// **'Роль изменена'**
  String get membersRoleChanged;

  /// No description provided for @membersCantEditSelf.
  ///
  /// In ru, this message translates to:
  /// **'Нельзя изменить свою роль'**
  String get membersCantEditSelf;

  /// No description provided for @membersJoinedAt.
  ///
  /// In ru, this message translates to:
  /// **'С {date}'**
  String membersJoinedAt(String date);

  /// No description provided for @orgShiftsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Смены сотрудников'**
  String get orgShiftsTitle;

  /// No description provided for @orgShiftsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Нет смен'**
  String get orgShiftsEmpty;

  /// No description provided for @orgShiftsEmptyForEmployee.
  ///
  /// In ru, this message translates to:
  /// **'У сотрудника нет смен за период'**
  String get orgShiftsEmptyForEmployee;

  /// No description provided for @orgShiftsFilterEmployee.
  ///
  /// In ru, this message translates to:
  /// **'Сотрудник'**
  String get orgShiftsFilterEmployee;

  /// No description provided for @orgShiftsAllEmployees.
  ///
  /// In ru, this message translates to:
  /// **'Все сотрудники'**
  String get orgShiftsAllEmployees;

  /// No description provided for @shiftFilterByEmployee.
  ///
  /// In ru, this message translates to:
  /// **'Фильтр по сотруднику'**
  String get shiftFilterByEmployee;

  /// No description provided for @shiftFilterReset.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить фильтр'**
  String get shiftFilterReset;

  /// No description provided for @shiftEmployeePickerTitle.
  ///
  /// In ru, this message translates to:
  /// **'Выбор сотрудника'**
  String get shiftEmployeePickerTitle;

  /// No description provided for @shiftEmployeePickerEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Сотрудников нет'**
  String get shiftEmployeePickerEmpty;

  /// No description provided for @shiftAuthorFormerEmployee.
  ///
  /// In ru, this message translates to:
  /// **'Бывший сотрудник'**
  String get shiftAuthorFormerEmployee;

  /// No description provided for @shiftDetailTitle.
  ///
  /// In ru, this message translates to:
  /// **'Смена сотрудника'**
  String get shiftDetailTitle;

  /// No description provided for @shiftDetailBackToList.
  ///
  /// In ru, this message translates to:
  /// **'Назад к списку'**
  String get shiftDetailBackToList;

  /// No description provided for @shiftChecklistsSection.
  ///
  /// In ru, this message translates to:
  /// **'Чек-листы'**
  String get shiftChecklistsSection;

  /// No description provided for @errorShiftNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Смена не найдена'**
  String get errorShiftNotFound;

  /// No description provided for @errorOrgNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Организация не найдена'**
  String get errorOrgNotFound;

  /// No description provided for @errorForbidden.
  ///
  /// In ru, this message translates to:
  /// **'Недостаточно прав'**
  String get errorForbidden;

  /// No description provided for @errorInvalidStatusFilter.
  ///
  /// In ru, this message translates to:
  /// **'Неверный статус-фильтр'**
  String get errorInvalidStatusFilter;

  /// No description provided for @orgStatsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Статистика организации'**
  String get orgStatsTitle;

  /// No description provided for @orgStatsTotalHours.
  ///
  /// In ru, this message translates to:
  /// **'Всего часов'**
  String get orgStatsTotalHours;

  /// No description provided for @orgStatsShiftCount.
  ///
  /// In ru, this message translates to:
  /// **'Кол-во смен'**
  String get orgStatsShiftCount;

  /// No description provided for @orgStatsAvgShift.
  ///
  /// In ru, this message translates to:
  /// **'Средняя смена'**
  String get orgStatsAvgShift;

  /// No description provided for @orgStatsChartTitle.
  ///
  /// In ru, this message translates to:
  /// **'Часы по сотрудникам'**
  String get orgStatsChartTitle;

  /// No description provided for @orgStatsTableName.
  ///
  /// In ru, this message translates to:
  /// **'Сотрудник'**
  String get orgStatsTableName;

  /// No description provided for @orgStatsTableShifts.
  ///
  /// In ru, this message translates to:
  /// **'Смены'**
  String get orgStatsTableShifts;

  /// No description provided for @orgStatsTableHours.
  ///
  /// In ru, this message translates to:
  /// **'Часы'**
  String get orgStatsTableHours;

  /// No description provided for @orgStatsTableAvg.
  ///
  /// In ru, this message translates to:
  /// **'Средн.'**
  String get orgStatsTableAvg;

  /// No description provided for @membersCustomRoleNone.
  ///
  /// In ru, this message translates to:
  /// **'Без роли'**
  String get membersCustomRoleNone;

  /// No description provided for @membersAssignRole.
  ///
  /// In ru, this message translates to:
  /// **'Назначить роль'**
  String get membersAssignRole;

  /// No description provided for @membersAssignRoleTitle.
  ///
  /// In ru, this message translates to:
  /// **'Кастомная роль'**
  String get membersAssignRoleTitle;

  /// No description provided for @membersCustomRoleAssigned.
  ///
  /// In ru, this message translates to:
  /// **'Роль назначена'**
  String get membersCustomRoleAssigned;

  /// No description provided for @membersCustomRoleCleared.
  ///
  /// In ru, this message translates to:
  /// **'Роль снята'**
  String get membersCustomRoleCleared;

  /// No description provided for @memberDetailTitle.
  ///
  /// In ru, this message translates to:
  /// **'Сотрудник'**
  String get memberDetailTitle;

  /// No description provided for @memberDetailSystemRole.
  ///
  /// In ru, this message translates to:
  /// **'Системная роль'**
  String get memberDetailSystemRole;

  /// No description provided for @memberDetailCustomRole.
  ///
  /// In ru, this message translates to:
  /// **'Кастомная роль'**
  String get memberDetailCustomRole;

  /// No description provided for @memberDetailEffectiveSection.
  ///
  /// In ru, this message translates to:
  /// **'Эффективные чек-листы'**
  String get memberDetailEffectiveSection;

  /// No description provided for @memberDetailEffectiveHint.
  ///
  /// In ru, this message translates to:
  /// **'Что получит сотрудник при старте смены'**
  String get memberDetailEffectiveHint;

  /// No description provided for @memberDetailEffectiveEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Нет активных чек-листов'**
  String get memberDetailEffectiveEmpty;

  /// No description provided for @memberDetailEffectiveAllLocations.
  ///
  /// In ru, this message translates to:
  /// **'На всех точках'**
  String get memberDetailEffectiveAllLocations;

  /// No description provided for @memberDetailEffectiveLocationsUnnamed.
  ///
  /// In ru, this message translates to:
  /// **'Только на выбранных точках'**
  String get memberDetailEffectiveLocationsUnnamed;

  /// No description provided for @memberDetailEffectiveLocationsExtra.
  ///
  /// In ru, this message translates to:
  /// **'+{count}'**
  String memberDetailEffectiveLocationsExtra(int count);

  /// No description provided for @memberDetailSourceRole.
  ///
  /// In ru, this message translates to:
  /// **'От роли'**
  String get memberDetailSourceRole;

  /// No description provided for @memberDetailSourcePersonal.
  ///
  /// In ru, this message translates to:
  /// **'Персонально'**
  String get memberDetailSourcePersonal;

  /// No description provided for @memberDetailOverridesSection.
  ///
  /// In ru, this message translates to:
  /// **'Персональные исключения'**
  String get memberDetailOverridesSection;

  /// No description provided for @memberDetailOverridesHint.
  ///
  /// In ru, this message translates to:
  /// **'Добавленные поверх роли (+) или исключённые из роли (−) шаблоны'**
  String get memberDetailOverridesHint;

  /// No description provided for @memberDetailOverridesEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Нет персональных переопределений'**
  String get memberDetailOverridesEmpty;

  /// No description provided for @memberDetailOverrideAction.
  ///
  /// In ru, this message translates to:
  /// **'Действия'**
  String get memberDetailOverrideAction;

  /// No description provided for @memberDetailOverrideAdd.
  ///
  /// In ru, this message translates to:
  /// **'+'**
  String get memberDetailOverrideAdd;

  /// No description provided for @memberDetailOverrideRemove.
  ///
  /// In ru, this message translates to:
  /// **'−'**
  String get memberDetailOverrideRemove;

  /// No description provided for @memberDetailOverrideSwitchAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить поверх роли'**
  String get memberDetailOverrideSwitchAdd;

  /// No description provided for @memberDetailOverrideSwitchRemove.
  ///
  /// In ru, this message translates to:
  /// **'Исключить из роли'**
  String get memberDetailOverrideSwitchRemove;

  /// No description provided for @memberDetailOverrideClear.
  ///
  /// In ru, this message translates to:
  /// **'Снять переопределение'**
  String get memberDetailOverrideClear;

  /// No description provided for @checklistTemplatesShiftStart.
  ///
  /// In ru, this message translates to:
  /// **'При начале смены'**
  String get checklistTemplatesShiftStart;

  /// No description provided for @checklistTemplatesShiftEnd.
  ///
  /// In ru, this message translates to:
  /// **'При завершении смены'**
  String get checklistTemplatesShiftEnd;

  /// No description provided for @shiftChecklistsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Чек-листы смены'**
  String get shiftChecklistsTitle;

  /// No description provided for @shiftChecklistsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Чек-листов нет'**
  String get shiftChecklistsEmpty;

  /// No description provided for @shiftChecklistsStartGroup.
  ///
  /// In ru, this message translates to:
  /// **'При начале смены'**
  String get shiftChecklistsStartGroup;

  /// No description provided for @shiftChecklistsEndGroup.
  ///
  /// In ru, this message translates to:
  /// **'При завершении смены'**
  String get shiftChecklistsEndGroup;

  /// No description provided for @shiftChecklistProgress.
  ///
  /// In ru, this message translates to:
  /// **'{completed} из {total}'**
  String shiftChecklistProgress(int completed, int total);

  /// No description provided for @shiftChecklistStatusPending.
  ///
  /// In ru, this message translates to:
  /// **'В процессе'**
  String get shiftChecklistStatusPending;

  /// No description provided for @shiftChecklistStatusCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Выполнен'**
  String get shiftChecklistStatusCompleted;

  /// No description provided for @shiftChecklistStatusIncomplete.
  ///
  /// In ru, this message translates to:
  /// **'Не выполнен'**
  String get shiftChecklistStatusIncomplete;

  /// No description provided for @shiftChecklistRequiredBadge.
  ///
  /// In ru, this message translates to:
  /// **'Обязательный'**
  String get shiftChecklistRequiredBadge;

  /// No description provided for @checklistFillTitle.
  ///
  /// In ru, this message translates to:
  /// **'Заполнение чек-листа'**
  String get checklistFillTitle;

  /// No description provided for @checklistFillCommentHint.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий (необязательно)'**
  String get checklistFillCommentHint;

  /// No description provided for @checklistFillReadOnly.
  ///
  /// In ru, this message translates to:
  /// **'Смена завершена, редактирование недоступно'**
  String get checklistFillReadOnly;

  /// No description provided for @checklistFillSaving.
  ///
  /// In ru, this message translates to:
  /// **'Сохранение...'**
  String get checklistFillSaving;

  /// No description provided for @checklistFillSaved.
  ///
  /// In ru, this message translates to:
  /// **'Сохранено'**
  String get checklistFillSaved;

  /// No description provided for @checklistFillSaveError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось сохранить'**
  String get checklistFillSaveError;

  /// No description provided for @checklistPhotoAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить фото'**
  String get checklistPhotoAdd;

  /// No description provided for @checklistPhotoTakePhoto.
  ///
  /// In ru, this message translates to:
  /// **'Снять фото'**
  String get checklistPhotoTakePhoto;

  /// No description provided for @checklistPhotoChooseGallery.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать из галереи'**
  String get checklistPhotoChooseGallery;

  /// No description provided for @checklistPhotoSourceTitle.
  ///
  /// In ru, this message translates to:
  /// **'Добавить фото'**
  String get checklistPhotoSourceTitle;

  /// No description provided for @checklistPhotoRequiredBadge.
  ///
  /// In ru, this message translates to:
  /// **'Нужно фото'**
  String get checklistPhotoRequiredBadge;

  /// No description provided for @checklistPhotoDeleteConfirmTitle.
  ///
  /// In ru, this message translates to:
  /// **'Удалить фото?'**
  String get checklistPhotoDeleteConfirmTitle;

  /// No description provided for @checklistPhotoDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get checklistPhotoDelete;

  /// No description provided for @checklistPhotoGeoUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Координаты недоступны'**
  String get checklistPhotoGeoUnavailable;

  /// No description provided for @checklistPhotoShiftFinished.
  ///
  /// In ru, this message translates to:
  /// **'Время на дозаполнение чек-листа истекло'**
  String get checklistPhotoShiftFinished;

  /// No description provided for @checklistPhotoPurgedLabel.
  ///
  /// In ru, this message translates to:
  /// **'Удалено'**
  String get checklistPhotoPurgedLabel;

  /// No description provided for @checklistPhotoPurgedExplanation.
  ///
  /// In ru, this message translates to:
  /// **'Фото удалено: истёк срок хранения (30 дней)'**
  String get checklistPhotoPurgedExplanation;

  /// No description provided for @checklistPhotoCaptionTaken.
  ///
  /// In ru, this message translates to:
  /// **'Снято: {datetime}'**
  String checklistPhotoCaptionTaken(String datetime);

  /// No description provided for @checklistPhotoCaptionAdded.
  ///
  /// In ru, this message translates to:
  /// **'Добавлено: {datetime}'**
  String checklistPhotoCaptionAdded(String datetime);

  /// No description provided for @checklistPhotoCaptionCoords.
  ///
  /// In ru, this message translates to:
  /// **'Координаты: {lat}, {lng}'**
  String checklistPhotoCaptionCoords(String lat, String lng);

  /// No description provided for @shiftFinishIncompleteWarning.
  ///
  /// In ru, this message translates to:
  /// **'Есть незаполненные обязательные чек-листы'**
  String get shiftFinishIncompleteWarning;

  /// No description provided for @shiftIncompleteRequiredBadge.
  ///
  /// In ru, this message translates to:
  /// **'Чек-листы не выполнены'**
  String get shiftIncompleteRequiredBadge;

  /// No description provided for @shiftFinishGraceWindowNotice.
  ///
  /// In ru, this message translates to:
  /// **'После завершения будет ещё {minutes} мин на дозаполнение чек-листа'**
  String shiftFinishGraceWindowNotice(int minutes);

  /// No description provided for @checklistGraceRemainingMinutes.
  ///
  /// In ru, this message translates to:
  /// **'Осталось {minutes} мин'**
  String checklistGraceRemainingMinutes(int minutes);

  /// No description provided for @shiftTrackerGraceBlockTitle.
  ///
  /// In ru, this message translates to:
  /// **'Дозаполните чек-лист последней смены'**
  String get shiftTrackerGraceBlockTitle;

  /// No description provided for @inviteSuccessTitle.
  ///
  /// In ru, this message translates to:
  /// **'Вы вступили в организацию «{orgName}»'**
  String inviteSuccessTitle(String orgName);

  /// No description provided for @inviteContinueAction.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить'**
  String get inviteContinueAction;

  /// No description provided for @inviteGoHomeAction.
  ///
  /// In ru, this message translates to:
  /// **'На главный'**
  String get inviteGoHomeAction;

  /// No description provided for @inviteErrorInvalidTitle.
  ///
  /// In ru, this message translates to:
  /// **'Приглашение недействительно'**
  String get inviteErrorInvalidTitle;

  /// No description provided for @inviteErrorInvalidDescription.
  ///
  /// In ru, this message translates to:
  /// **'Код мог быть отозван. Попросите у руководителя новую ссылку.'**
  String get inviteErrorInvalidDescription;

  /// No description provided for @inviteErrorOwnerTitle.
  ///
  /// In ru, this message translates to:
  /// **'Вы владелец этой организации'**
  String get inviteErrorOwnerTitle;

  /// No description provided for @inviteErrorOwnerDescription.
  ///
  /// In ru, this message translates to:
  /// **'Вступить как сотрудник нельзя — вы уже управляете этой организацией.'**
  String get inviteErrorOwnerDescription;

  /// No description provided for @inviteErrorAlreadyMemberTitle.
  ///
  /// In ru, this message translates to:
  /// **'Вы уже состоите в этой организации'**
  String get inviteErrorAlreadyMemberTitle;

  /// No description provided for @dateRangeFilterTitle.
  ///
  /// In ru, this message translates to:
  /// **'Диапазон дат'**
  String get dateRangeFilterTitle;

  /// No description provided for @dateRangeFrom.
  ///
  /// In ru, this message translates to:
  /// **'С'**
  String get dateRangeFrom;

  /// No description provided for @dateRangeTo.
  ///
  /// In ru, this message translates to:
  /// **'По'**
  String get dateRangeTo;

  /// No description provided for @dateRangeApply.
  ///
  /// In ru, this message translates to:
  /// **'Применить'**
  String get dateRangeApply;

  /// No description provided for @dateRangeReset.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить'**
  String get dateRangeReset;

  /// No description provided for @dateRangeChipBoth.
  ///
  /// In ru, this message translates to:
  /// **'{from} – {to}'**
  String dateRangeChipBoth(String from, String to);

  /// No description provided for @dateRangeChipFromOnly.
  ///
  /// In ru, this message translates to:
  /// **'с {from}'**
  String dateRangeChipFromOnly(String from);

  /// No description provided for @dateRangeChipToOnly.
  ///
  /// In ru, this message translates to:
  /// **'по {to}'**
  String dateRangeChipToOnly(String to);

  /// No description provided for @statsModeCustom.
  ///
  /// In ru, this message translates to:
  /// **'Произвольный период'**
  String get statsModeCustom;

  /// No description provided for @statsAppliedRange.
  ///
  /// In ru, this message translates to:
  /// **'за {from} – {to}'**
  String statsAppliedRange(String from, String to);

  /// No description provided for @shiftsEmptyForRange.
  ///
  /// In ru, this message translates to:
  /// **'Нет смен за выбранный период'**
  String get shiftsEmptyForRange;

  /// No description provided for @errorInvalidDateRange.
  ///
  /// In ru, this message translates to:
  /// **'Дата начала позже даты окончания'**
  String get errorInvalidDateRange;

  /// No description provided for @errorMissingStatsRange.
  ///
  /// In ru, this message translates to:
  /// **'Не указан период статистики'**
  String get errorMissingStatsRange;

  /// No description provided for @errorAmbiguousStatsRange.
  ///
  /// In ru, this message translates to:
  /// **'Нельзя задать одновременно пресет и произвольный период'**
  String get errorAmbiguousStatsRange;

  /// No description provided for @errorInvalidPeriod.
  ///
  /// In ru, this message translates to:
  /// **'Некорректный период'**
  String get errorInvalidPeriod;

  /// No description provided for @payrollMyEarningsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Мой заработок'**
  String get payrollMyEarningsTitle;

  /// No description provided for @payrollReportTitle.
  ///
  /// In ru, this message translates to:
  /// **'Зарплата'**
  String get payrollReportTitle;

  /// No description provided for @payrollRateSectionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Ставка'**
  String get payrollRateSectionTitle;

  /// No description provided for @payrollCurrentRateTitle.
  ///
  /// In ru, this message translates to:
  /// **'Текущая ставка'**
  String get payrollCurrentRateTitle;

  /// No description provided for @payrollAccrued.
  ///
  /// In ru, this message translates to:
  /// **'Начислено'**
  String get payrollAccrued;

  /// No description provided for @payrollToPay.
  ///
  /// In ru, this message translates to:
  /// **'К выплате'**
  String get payrollToPay;

  /// No description provided for @payrollWorked.
  ///
  /// In ru, this message translates to:
  /// **'Отработано'**
  String get payrollWorked;

  /// No description provided for @payrollShiftsCount.
  ///
  /// In ru, this message translates to:
  /// **'Смен'**
  String get payrollShiftsCount;

  /// No description provided for @payrollRateHourly.
  ///
  /// In ru, this message translates to:
  /// **'за час'**
  String get payrollRateHourly;

  /// No description provided for @payrollRatePerShift.
  ///
  /// In ru, this message translates to:
  /// **'за смену'**
  String get payrollRatePerShift;

  /// No description provided for @payrollRateEffectiveFrom.
  ///
  /// In ru, this message translates to:
  /// **'Действует с {date}'**
  String payrollRateEffectiveFrom(String date);

  /// No description provided for @payrollRateCurrent.
  ///
  /// In ru, this message translates to:
  /// **'Действующая'**
  String get payrollRateCurrent;

  /// No description provided for @payrollRateNotSet.
  ///
  /// In ru, this message translates to:
  /// **'Ставка не задана'**
  String get payrollRateNotSet;

  /// No description provided for @myEarningsNoRate.
  ///
  /// In ru, this message translates to:
  /// **'Ставка ещё не задана'**
  String get myEarningsNoRate;

  /// No description provided for @myEarningsMissingRateHint.
  ///
  /// In ru, this message translates to:
  /// **'Некоторые смены не оплачены — для них не была задана ставка. Обратитесь к администратору.'**
  String get myEarningsMissingRateHint;

  /// No description provided for @myEarningsPlanned.
  ///
  /// In ru, this message translates to:
  /// **'По графику'**
  String get myEarningsPlanned;

  /// No description provided for @myEarningsDelta.
  ///
  /// In ru, this message translates to:
  /// **'Разница'**
  String get myEarningsDelta;

  /// No description provided for @myEarningsDeltaEven.
  ///
  /// In ru, this message translates to:
  /// **'Точно по плану'**
  String get myEarningsDeltaEven;

  /// No description provided for @myEarningsDeltaLess.
  ///
  /// In ru, this message translates to:
  /// **'Меньше плана на {amount}'**
  String myEarningsDeltaLess(String amount);

  /// No description provided for @myEarningsDeltaMore.
  ///
  /// In ru, this message translates to:
  /// **'Больше плана на {amount}'**
  String myEarningsDeltaMore(String amount);

  /// No description provided for @myEarningsApprovedOvertime.
  ///
  /// In ru, this message translates to:
  /// **'Переработка {duration} уже учтена в заработке'**
  String myEarningsApprovedOvertime(String duration);

  /// No description provided for @myEarningsLateCount.
  ///
  /// In ru, this message translates to:
  /// **'Опоздания'**
  String get myEarningsLateCount;

  /// No description provided for @myEarningsLateDuration.
  ///
  /// In ru, this message translates to:
  /// **'Время опозданий'**
  String get myEarningsLateDuration;

  /// No description provided for @payrollMissingRateBadge.
  ///
  /// In ru, this message translates to:
  /// **'Есть смены без ставки'**
  String get payrollMissingRateBadge;

  /// No description provided for @payrollUnpaidHint.
  ///
  /// In ru, this message translates to:
  /// **'{count, plural, one{{count} смена} few{{count} смены} many{{count} смен} other{{count} смены}} / {hours} не оплачены: нет ставки на дату смены'**
  String payrollUnpaidHint(num count, String hours);

  /// No description provided for @payrollEmptyNoShifts.
  ///
  /// In ru, this message translates to:
  /// **'Нет завершённых смен за период'**
  String get payrollEmptyNoShifts;

  /// No description provided for @payrollRatesEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Ставок пока нет'**
  String get payrollRatesEmpty;

  /// No description provided for @showMore.
  ///
  /// In ru, this message translates to:
  /// **'Показать ещё'**
  String get showMore;

  /// No description provided for @finesMyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Мои штрафы'**
  String get finesMyTitle;

  /// No description provided for @finesMemberSectionTitle.
  ///
  /// In ru, this message translates to:
  /// **'Штрафы'**
  String get finesMemberSectionTitle;

  /// No description provided for @finesAssign.
  ///
  /// In ru, this message translates to:
  /// **'Назначить штраф'**
  String get finesAssign;

  /// No description provided for @finesQuickAssign.
  ///
  /// In ru, this message translates to:
  /// **'Оштрафовать'**
  String get finesQuickAssign;

  /// No description provided for @finesAssignedSuccess.
  ///
  /// In ru, this message translates to:
  /// **'Штраф назначен'**
  String get finesAssignedSuccess;

  /// No description provided for @finesRemove.
  ///
  /// In ru, this message translates to:
  /// **'Снять штраф'**
  String get finesRemove;

  /// No description provided for @finesEdit.
  ///
  /// In ru, this message translates to:
  /// **'Исправить запись'**
  String get finesEdit;

  /// No description provided for @finesRemoveConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Снять этот штраф? Действие можно посмотреть в истории.'**
  String get finesRemoveConfirm;

  /// No description provided for @finesSourceTemplate.
  ///
  /// In ru, this message translates to:
  /// **'Из шаблона'**
  String get finesSourceTemplate;

  /// No description provided for @finesSourceCustom.
  ///
  /// In ru, this message translates to:
  /// **'Свой'**
  String get finesSourceCustom;

  /// No description provided for @finesFieldReason.
  ///
  /// In ru, this message translates to:
  /// **'Причина'**
  String get finesFieldReason;

  /// No description provided for @finesFieldAmount.
  ///
  /// In ru, this message translates to:
  /// **'Сумма, ₽'**
  String get finesFieldAmount;

  /// No description provided for @finesFieldShift.
  ///
  /// In ru, this message translates to:
  /// **'Смена (необязательно)'**
  String get finesFieldShift;

  /// No description provided for @finesFieldDate.
  ///
  /// In ru, this message translates to:
  /// **'Дата'**
  String get finesFieldDate;

  /// No description provided for @finesFieldComment.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий (необязательно)'**
  String get finesFieldComment;

  /// No description provided for @finesTemplatePick.
  ///
  /// In ru, this message translates to:
  /// **'Выберите шаблон'**
  String get finesTemplatePick;

  /// No description provided for @finesTemplateEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Шаблоны не заданы — добавьте в веб-админке'**
  String get finesTemplateEmpty;

  /// No description provided for @finesAmount.
  ///
  /// In ru, this message translates to:
  /// **'Штрафы'**
  String get finesAmount;

  /// No description provided for @finesToPay.
  ///
  /// In ru, this message translates to:
  /// **'К выплате'**
  String get finesToPay;

  /// No description provided for @finesCount.
  ///
  /// In ru, this message translates to:
  /// **'{count} шт.'**
  String finesCount(int count);

  /// No description provided for @finesAttachedToShift.
  ///
  /// In ru, this message translates to:
  /// **'По смене'**
  String get finesAttachedToShift;

  /// No description provided for @finesMyEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Штрафов нет за выбранный период'**
  String get finesMyEmpty;

  /// No description provided for @myAdjustmentsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Мои начисления'**
  String get myAdjustmentsTitle;

  /// No description provided for @myAdjustmentsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Начислений пока нет'**
  String get myAdjustmentsEmpty;

  /// No description provided for @myEarningsAdjustments.
  ///
  /// In ru, this message translates to:
  /// **'Начисления и удержания'**
  String get myEarningsAdjustments;

  /// No description provided for @shiftHistoryAdjustments.
  ///
  /// In ru, this message translates to:
  /// **'Доплаты'**
  String get shiftHistoryAdjustments;

  /// No description provided for @notificationOpenMyEarningsHint.
  ///
  /// In ru, this message translates to:
  /// **'Откройте «Мой заработок» в организации, чтобы посмотреть начисления'**
  String get notificationOpenMyEarningsHint;

  /// No description provided for @finesMemberEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Штрафов нет'**
  String get finesMemberEmpty;

  /// No description provided for @finesEditHint.
  ///
  /// In ru, this message translates to:
  /// **'Это исправление ошибочной записи. Снять штраф — отдельным действием.'**
  String get finesEditHint;

  /// No description provided for @finesReasonInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Укажите причину (до 200 символов)'**
  String get finesReasonInvalid;

  /// No description provided for @finesAmountInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Сумма должна быть больше нуля'**
  String get finesAmountInvalid;

  /// No description provided for @finesDateRequired.
  ///
  /// In ru, this message translates to:
  /// **'Выберите дату или привяжите смену'**
  String get finesDateRequired;

  /// No description provided for @finesDateRequiredHint.
  ///
  /// In ru, this message translates to:
  /// **'Выберите дату'**
  String get finesDateRequiredHint;

  /// No description provided for @finesDateFromShift.
  ///
  /// In ru, this message translates to:
  /// **'Возьмётся из смены'**
  String get finesDateFromShift;

  /// No description provided for @finesShiftNone.
  ///
  /// In ru, this message translates to:
  /// **'Без смены'**
  String get finesShiftNone;

  /// No description provided for @finesShiftPickerTitle.
  ///
  /// In ru, this message translates to:
  /// **'Выберите смену'**
  String get finesShiftPickerTitle;

  /// No description provided for @finesShiftPickerEmpty.
  ///
  /// In ru, this message translates to:
  /// **'У сотрудника нет смен'**
  String get finesShiftPickerEmpty;

  /// No description provided for @payrollIncludePenalties.
  ///
  /// In ru, this message translates to:
  /// **'Учитывать штрафы'**
  String get payrollIncludePenalties;

  /// No description provided for @knowledgeBaseTitle.
  ///
  /// In ru, this message translates to:
  /// **'База знаний'**
  String get knowledgeBaseTitle;

  /// No description provided for @knowledgeTreeEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Нет доступных материалов'**
  String get knowledgeTreeEmpty;

  /// No description provided for @knowledgePageEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Страница пока пустая'**
  String get knowledgePageEmpty;

  /// No description provided for @knowledgeBlockUnsupported.
  ///
  /// In ru, this message translates to:
  /// **'Этот блок не поддерживается в текущей версии приложения'**
  String get knowledgeBlockUnsupported;

  /// No description provided for @knowledgeOpenYoutube.
  ///
  /// In ru, this message translates to:
  /// **'Открыть на YouTube'**
  String get knowledgeOpenYoutube;

  /// No description provided for @errorPenaltyNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Штраф не найден'**
  String get errorPenaltyNotFound;

  /// No description provided for @errorPenaltyTemplateNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Шаблон штрафа не найден'**
  String get errorPenaltyTemplateNotFound;

  /// No description provided for @errorKnowledgeNodeNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Материал недоступен'**
  String get errorKnowledgeNodeNotFound;

  /// No description provided for @errorRateNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Запись о ставке не найдена'**
  String get errorRateNotFound;

  /// No description provided for @errorRateEffectiveFromTaken.
  ///
  /// In ru, this message translates to:
  /// **'На эту дату у сотрудника уже есть ставка. Выберите другую дату или исправьте существующую.'**
  String get errorRateEffectiveFromTaken;

  /// No description provided for @errorMemberNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Сотрудник не найден'**
  String get errorMemberNotFound;

  /// No description provided for @errorValidation.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте введённые данные'**
  String get errorValidation;

  /// No description provided for @errorAccountLocked.
  ///
  /// In ru, this message translates to:
  /// **'Слишком много попыток входа. Попробуйте позже'**
  String get errorAccountLocked;

  /// No description provided for @errorRateLimitExceeded.
  ///
  /// In ru, this message translates to:
  /// **'Слишком много запросов. Подождите немного'**
  String get errorRateLimitExceeded;

  /// No description provided for @errorTooManyCodeAttempts.
  ///
  /// In ru, this message translates to:
  /// **'Превышено число попыток. Запросите новый код'**
  String get errorTooManyCodeAttempts;

  /// No description provided for @errorFileTooLarge.
  ///
  /// In ru, this message translates to:
  /// **'Файл слишком большой'**
  String get errorFileTooLarge;

  /// No description provided for @errorUnsupportedFileType.
  ///
  /// In ru, this message translates to:
  /// **'Недопустимый формат файла'**
  String get errorUnsupportedFileType;

  /// No description provided for @errorStorageUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Хранилище недоступно, попробуйте позже'**
  String get errorStorageUnavailable;

  /// No description provided for @errorFileNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Файл не найден'**
  String get errorFileNotFound;

  /// No description provided for @errorFileInUse.
  ///
  /// In ru, this message translates to:
  /// **'Файл используется и не может быть удалён'**
  String get errorFileInUse;

  /// No description provided for @errorInvalidFileCategory.
  ///
  /// In ru, this message translates to:
  /// **'Неизвестная категория файла'**
  String get errorInvalidFileCategory;

  /// No description provided for @errorPhotoNotAllowed.
  ///
  /// In ru, this message translates to:
  /// **'К этому пункту нельзя прикреплять фото'**
  String get errorPhotoNotAllowed;

  /// No description provided for @errorPhotoLimitExceeded.
  ///
  /// In ru, this message translates to:
  /// **'Достигнут лимит фото для пункта'**
  String get errorPhotoLimitExceeded;

  /// No description provided for @errorPhotoNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Фото не найдено'**
  String get errorPhotoNotFound;

  /// No description provided for @errorPhotoFileInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Файл недоступен, снимите фото заново'**
  String get errorPhotoFileInvalid;

  /// No description provided for @errorPhotoPermissionDenied.
  ///
  /// In ru, this message translates to:
  /// **'Нет доступа к камере или галерее. Разрешите доступ в настройках и повторите'**
  String get errorPhotoPermissionDenied;

  /// No description provided for @errorPhotoReadFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось прочитать фото. Снимите фото заново'**
  String get errorPhotoReadFailed;

  /// No description provided for @errorPhotoFileEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось прочитать фото. Снимите фото заново'**
  String get errorPhotoFileEmpty;

  /// No description provided for @errorPhotoDecodeFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось обработать фото. Попробуйте другой снимок'**
  String get errorPhotoDecodeFailed;

  /// No description provided for @errorPhotoPickFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть камеру или галерею. Повторите'**
  String get errorPhotoPickFailed;

  /// No description provided for @errorShiftFinished.
  ///
  /// In ru, this message translates to:
  /// **'Время на дозаполнение чек-листа истекло'**
  String get errorShiftFinished;

  /// No description provided for @errorInstanceNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Чек-лист не найден'**
  String get errorInstanceNotFound;

  /// No description provided for @errorItemNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Пункт чек-листа не найден'**
  String get errorItemNotFound;

  /// No description provided for @errorWorkLocationRequired.
  ///
  /// In ru, this message translates to:
  /// **'Выберите рабочую точку, чтобы начать смену'**
  String get errorWorkLocationRequired;

  /// No description provided for @errorWorkLocationNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Рабочая точка не найдена'**
  String get errorWorkLocationNotFound;

  /// No description provided for @errorWorkLocationOutOfRange.
  ///
  /// In ru, this message translates to:
  /// **'Вы отошли от выбранной точки. Попробуйте начать смену ещё раз'**
  String get errorWorkLocationOutOfRange;

  /// No description provided for @errorScheduleRequired.
  ///
  /// In ru, this message translates to:
  /// **'Выберите график работы'**
  String get errorScheduleRequired;

  /// No description provided for @errorScheduleNotAvailable.
  ///
  /// In ru, this message translates to:
  /// **'Этот график недоступен на выбранной точке'**
  String get errorScheduleNotAvailable;

  /// No description provided for @errorScheduleNotFound.
  ///
  /// In ru, this message translates to:
  /// **'График не найден, обновите список'**
  String get errorScheduleNotFound;

  /// No description provided for @errorScheduleWindowClosed.
  ///
  /// In ru, this message translates to:
  /// **'Сейчас не рабочее время по графику. Попробуйте позже'**
  String get errorScheduleWindowClosed;

  /// No description provided for @errorPersonalShiftNotConfirmed.
  ///
  /// In ru, this message translates to:
  /// **'Вы состоите в организации — смена начнётся в ней. Проверьте выбор и нажмите «Начать» ещё раз'**
  String get errorPersonalShiftNotConfirmed;

  /// No description provided for @errorPersonalShiftNoOrganizations.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось загрузить ваши организации. Потяните экран вниз, чтобы обновить, или начните персональную смену'**
  String get errorPersonalShiftNoOrganizations;

  /// No description provided for @errorOvertimeAlreadyRequested.
  ///
  /// In ru, this message translates to:
  /// **'Заявка по этой смене уже отправлена'**
  String get errorOvertimeAlreadyRequested;

  /// No description provided for @errorOvertimePeriodExpired.
  ///
  /// In ru, this message translates to:
  /// **'Срок подачи заявки истёк'**
  String get errorOvertimePeriodExpired;

  /// No description provided for @errorOvertimeNotApplicable.
  ///
  /// In ru, this message translates to:
  /// **'По этой смене переработку добавить нельзя'**
  String get errorOvertimeNotApplicable;

  /// No description provided for @errorOvertimeRequestNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Заявка на переработку не найдена'**
  String get errorOvertimeRequestNotFound;

  /// No description provided for @errorOvertimeAlreadyReviewed.
  ///
  /// In ru, this message translates to:
  /// **'Заявка уже рассмотрена администратором'**
  String get errorOvertimeAlreadyReviewed;

  /// No description provided for @errorGeoUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось определить геопозицию. Проверьте доступ к геолокации и повторите.'**
  String get errorGeoUnavailable;

  /// No description provided for @errorInvalidOauthToken.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось подтвердить вход. Попробуйте снова'**
  String get errorInvalidOauthToken;

  /// No description provided for @errorOauthEmailNotVerified.
  ///
  /// In ru, this message translates to:
  /// **'Email в аккаунте не подтверждён. Используйте другой способ входа'**
  String get errorOauthEmailNotVerified;

  /// No description provided for @errorOauthProviderUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Сервис входа временно недоступен. Попробуйте позже'**
  String get errorOauthProviderUnavailable;

  /// No description provided for @errorOauthClientError.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось выполнить вход. Попробуйте снова'**
  String get errorOauthClientError;

  /// No description provided for @commonNoConnection.
  ///
  /// In ru, this message translates to:
  /// **'Нет соединения'**
  String get commonNoConnection;

  /// No description provided for @commonRetry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get commonRetry;

  /// No description provided for @shiftOfflineBanner.
  ///
  /// In ru, this message translates to:
  /// **'Нет соединения. Проверьте интернет'**
  String get shiftOfflineBanner;

  /// No description provided for @commonDone.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get commonDone;

  /// No description provided for @notificationsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Уведомления'**
  String get notificationsTitle;

  /// No description provided for @notificationsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Уведомлений пока нет'**
  String get notificationsEmpty;

  /// No description provided for @notificationsMarkAllRead.
  ///
  /// In ru, this message translates to:
  /// **'Прочитать все'**
  String get notificationsMarkAllRead;

  /// No description provided for @errorNotificationNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Уведомление не найдено'**
  String get errorNotificationNotFound;

  /// No description provided for @myTestsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Мои тесты'**
  String get myTestsTitle;

  /// No description provided for @myTestsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Назначенных тестов нет'**
  String get myTestsEmpty;

  /// No description provided for @myTestsStatusAssigned.
  ///
  /// In ru, this message translates to:
  /// **'Не начат'**
  String get myTestsStatusAssigned;

  /// No description provided for @myTestsStatusInProgress.
  ///
  /// In ru, this message translates to:
  /// **'В процессе'**
  String get myTestsStatusInProgress;

  /// No description provided for @myTestsStatusPassed.
  ///
  /// In ru, this message translates to:
  /// **'Сдан'**
  String get myTestsStatusPassed;

  /// No description provided for @myTestsStatusFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не сдан'**
  String get myTestsStatusFailed;

  /// No description provided for @myTestsAttemptsProgress.
  ///
  /// In ru, this message translates to:
  /// **'Попытки: {used}/{max}'**
  String myTestsAttemptsProgress(int used, int max);

  /// No description provided for @myTestsBestPercent.
  ///
  /// In ru, this message translates to:
  /// **'Лучший результат: {percent}%'**
  String myTestsBestPercent(int percent);

  /// No description provided for @myTestsDueDate.
  ///
  /// In ru, this message translates to:
  /// **'Срок: {date}'**
  String myTestsDueDate(String date);

  /// No description provided for @myTestsAllOrganizations.
  ///
  /// In ru, this message translates to:
  /// **'Все организации'**
  String get myTestsAllOrganizations;

  /// No description provided for @testAttemptTitle.
  ///
  /// In ru, this message translates to:
  /// **'Тест'**
  String get testAttemptTitle;

  /// No description provided for @testAttemptProgress.
  ///
  /// In ru, this message translates to:
  /// **'Отвечено {answered} из {total}'**
  String testAttemptProgress(int answered, int total);

  /// No description provided for @testAttemptQuestionNumber.
  ///
  /// In ru, this message translates to:
  /// **'Вопрос {number}'**
  String testAttemptQuestionNumber(int number);

  /// No description provided for @testAttemptUnsupportedQuestion.
  ///
  /// In ru, this message translates to:
  /// **'Этот тип вопроса пока не поддерживается в приложении'**
  String get testAttemptUnsupportedQuestion;

  /// No description provided for @testAttemptSubmit.
  ///
  /// In ru, this message translates to:
  /// **'Завершить'**
  String get testAttemptSubmit;

  /// No description provided for @testAttemptResultPassed.
  ///
  /// In ru, this message translates to:
  /// **'Зачёт'**
  String get testAttemptResultPassed;

  /// No description provided for @testAttemptResultFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не зачёт'**
  String get testAttemptResultFailed;

  /// No description provided for @testAttemptResultScore.
  ///
  /// In ru, this message translates to:
  /// **'Баллы: {score} из {maxScore}'**
  String testAttemptResultScore(int score, int maxScore);

  /// No description provided for @testAttemptResultPercent.
  ///
  /// In ru, this message translates to:
  /// **'{percent}%'**
  String testAttemptResultPercent(int percent);

  /// No description provided for @testAttemptResultAttemptsLeft.
  ///
  /// In ru, this message translates to:
  /// **'Осталось попыток: {count}'**
  String testAttemptResultAttemptsLeft(int count);

  /// No description provided for @testAttemptRetry.
  ///
  /// In ru, this message translates to:
  /// **'Пройти ещё раз'**
  String get testAttemptRetry;

  /// No description provided for @testAttemptUnassignedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Тест больше не назначен'**
  String get testAttemptUnassignedTitle;

  /// No description provided for @testAttemptUnassignedMessage.
  ///
  /// In ru, this message translates to:
  /// **'Администратор снял этот тест. Результаты по нему не сохраняются.'**
  String get testAttemptUnassignedMessage;

  /// No description provided for @testAttemptDeletedTitle.
  ///
  /// In ru, this message translates to:
  /// **'Тест удалён'**
  String get testAttemptDeletedTitle;

  /// No description provided for @testAttemptBackToList.
  ///
  /// In ru, this message translates to:
  /// **'К списку тестов'**
  String get testAttemptBackToList;

  /// No description provided for @errorTestAttemptsExhausted.
  ///
  /// In ru, this message translates to:
  /// **'Попытки для этого теста исчерпаны'**
  String get errorTestAttemptsExhausted;

  /// No description provided for @errorTestAlreadyPassed.
  ///
  /// In ru, this message translates to:
  /// **'Тест уже сдан'**
  String get errorTestAlreadyPassed;

  /// No description provided for @errorTestAttemptAlreadySubmitted.
  ///
  /// In ru, this message translates to:
  /// **'Эта попытка уже сдана'**
  String get errorTestAttemptAlreadySubmitted;

  /// No description provided for @errorTestAttemptInProgress.
  ///
  /// In ru, this message translates to:
  /// **'У вас уже есть незавершённая попытка'**
  String get errorTestAttemptInProgress;

  /// No description provided for @errorTestTemplateArchived.
  ///
  /// In ru, this message translates to:
  /// **'Тест больше не доступен'**
  String get errorTestTemplateArchived;

  /// No description provided for @errorTestAssignmentNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Назначение теста не найдено'**
  String get errorTestAssignmentNotFound;

  /// No description provided for @errorTestTemplateDeleted.
  ///
  /// In ru, this message translates to:
  /// **'Тест удалён'**
  String get errorTestTemplateDeleted;

  /// No description provided for @errorSubscriptionInactive.
  ///
  /// In ru, this message translates to:
  /// **'Организация временно приостановлена. Обратитесь к руководителю'**
  String get errorSubscriptionInactive;

  /// No description provided for @errorPlanLimitReached.
  ///
  /// In ru, this message translates to:
  /// **'В организации закончились свободные места. Обратитесь к руководителю'**
  String get errorPlanLimitReached;

  /// No description provided for @errorPlanFeatureUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Функция недоступна на текущем тарифе'**
  String get errorPlanFeatureUnavailable;

  /// No description provided for @subscriptionBannerTrialEnding.
  ///
  /// In ru, this message translates to:
  /// **'Пробный период заканчивается через {days, plural, one{{days} день} few{{days} дня} many{{days} дней} other{{days} дня}}'**
  String subscriptionBannerTrialEnding(num days);

  /// No description provided for @subscriptionBannerPastDue.
  ///
  /// In ru, this message translates to:
  /// **'Период оплачен до {paidUntil}. Доступ сохранится до {accessUntil}'**
  String subscriptionBannerPastDue(String paidUntil, String accessUntil);

  /// No description provided for @subscriptionBannerReadOnly.
  ///
  /// In ru, this message translates to:
  /// **'Организация в режиме только для чтения'**
  String get subscriptionBannerReadOnly;

  /// No description provided for @subscriptionBannerAction.
  ///
  /// In ru, this message translates to:
  /// **'Продлите тариф в веб-кабинете'**
  String get subscriptionBannerAction;

  /// No description provided for @pwaInstallEntryPoint.
  ///
  /// In ru, this message translates to:
  /// **'Установить приложение'**
  String get pwaInstallEntryPoint;

  /// No description provided for @pwaInstallTitle.
  ///
  /// In ru, this message translates to:
  /// **'Установите Smenka на устройство'**
  String get pwaInstallTitle;

  /// No description provided for @pwaInstallSubtitle.
  ///
  /// In ru, this message translates to:
  /// **'Займёт пару секунд — приложение появится рядом с остальными.'**
  String get pwaInstallSubtitle;

  /// No description provided for @pwaInstallBenefitIcon.
  ///
  /// In ru, this message translates to:
  /// **'Значок на экране устройства'**
  String get pwaInstallBenefitIcon;

  /// No description provided for @pwaInstallBenefitFullscreen.
  ///
  /// In ru, this message translates to:
  /// **'Полный экран без адресной строки'**
  String get pwaInstallBenefitFullscreen;

  /// No description provided for @pwaInstallBenefitFast.
  ///
  /// In ru, this message translates to:
  /// **'Быстрый запуск в один тап'**
  String get pwaInstallBenefitFast;

  /// No description provided for @pwaInstallAction.
  ///
  /// In ru, this message translates to:
  /// **'Установить'**
  String get pwaInstallAction;

  /// No description provided for @pwaInstallLater.
  ///
  /// In ru, this message translates to:
  /// **'Позже'**
  String get pwaInstallLater;

  /// No description provided for @pwaInstallGotIt.
  ///
  /// In ru, this message translates to:
  /// **'Понятно'**
  String get pwaInstallGotIt;

  /// No description provided for @pwaInstallIosStepsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Как установить в Safari'**
  String get pwaInstallIosStepsTitle;

  /// No description provided for @pwaInstallIosStepShare.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите «Поделиться» в нижней панели браузера'**
  String get pwaInstallIosStepShare;

  /// No description provided for @pwaInstallIosStepAddToHome.
  ///
  /// In ru, this message translates to:
  /// **'Выберите «На экран „Домой“»'**
  String get pwaInstallIosStepAddToHome;

  /// No description provided for @pwaInstallIosStepConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Подтвердите — «Добавить»'**
  String get pwaInstallIosStepConfirm;

  /// No description provided for @pwaInstallManualStepsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Как установить'**
  String get pwaInstallManualStepsTitle;

  /// No description provided for @pwaInstallManualHint.
  ///
  /// In ru, this message translates to:
  /// **'Откройте меню браузера и выберите «Установить приложение» или «Добавить на главный экран».'**
  String get pwaInstallManualHint;

  /// No description provided for @pushBannerEnableText.
  ///
  /// In ru, this message translates to:
  /// **'Включите уведомления, чтобы не пропустить напоминания'**
  String get pushBannerEnableText;

  /// No description provided for @pushBannerEnableAction.
  ///
  /// In ru, this message translates to:
  /// **'Включить'**
  String get pushBannerEnableAction;

  /// No description provided for @pushBannerLater.
  ///
  /// In ru, this message translates to:
  /// **'Не сейчас'**
  String get pushBannerLater;

  /// No description provided for @pushBannerInstallText.
  ///
  /// In ru, this message translates to:
  /// **'Установите приложение на экран «Домой», чтобы получать уведомления'**
  String get pushBannerInstallText;

  /// No description provided for @pushBannerInstallAction.
  ///
  /// In ru, this message translates to:
  /// **'Как установить'**
  String get pushBannerInstallAction;

  /// No description provided for @pushToggleTitle.
  ///
  /// In ru, this message translates to:
  /// **'Push-уведомления на этом устройстве'**
  String get pushToggleTitle;

  /// No description provided for @pushToggleBlockedHint.
  ///
  /// In ru, this message translates to:
  /// **'Уведомления запрещены. Разрешите их в настройках сайта в браузере (значок слева от адреса) или, для приложения на экране «Домой», в настройках телефона: Настройки → Уведомления → Smenka.'**
  String get pushToggleBlockedHint;

  /// No description provided for @errorPushTokenFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось включить уведомления в этом браузере. Попробуйте позже.'**
  String get errorPushTokenFailed;

  /// No description provided for @errorPushBusy.
  ///
  /// In ru, this message translates to:
  /// **'Уведомления ещё настраиваются. Попробуйте через минуту.'**
  String get errorPushBusy;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

import 'package:smenka_mobile/core/network/task.dart';
import 'package:smenka_mobile/data/domain/auth/auth_state_notifier.dart';
import 'package:smenka_mobile/data/domain/auth/models/_models.dart';

/// Контракт репозитория авторизации
abstract class AuthRepository {
  /// Нотифаер состояния авторизации (для роутера и UI)
  AuthStateNotifier get authNotifier;

  /// Пользователь текущей сессии — `sub` access-токена; `null` без входа.
  String? get currentUserId;

  /// Сессия закончилась во всём браузере — пара токенов стёрта из общего
  /// хранилища: выход, сбой refresh с очисткой, отложенная очистка мёртвой
  /// пары. Значение — пользователь (`sub`) стёртой сессии, `null` — не
  /// разобрать. Выход только этой вкладки (проиграла гонку refresh или в
  /// хранилище чужая пара) событий не шлёт.
  Stream<String?> get sessionEnded;

  /// Пользователь сессии в общем хранилище (на web — `localStorage` всех
  /// вкладок) прямо сейчас; `null` — сессии нет. Кэш вкладки не меняет.
  Future<String?> sharedSessionUserId();

  /// Сверяет сессию вкладки с общим хранилищем, как выход. `false` — там
  /// пусто (вышли в другой вкладке) или чужая пара (там вошёл другой
  /// пользователь): вкладка забывает свою сессию и выходит. Действовать от
  /// её имени нельзя, хотя её access ещё жив. Хранилище не прочиталось —
  /// тоже `false`, но без выхода.
  Future<bool> confirmSession();

  /// Проверить сохранённые токены при старте приложения
  Future<void> checkAuthStatus();

  /// Регистрация — возвращает user_id, код подтверждения отправляется на email
  Future<Task<RegisterResult>> register({
    required String email,
    required String password,
    required String name,
  });

  /// Подтверждение email 4-значным кодом — возвращает токены
  Future<Task<AuthToken>> verify({required String email, required String code});

  /// Повторная отправка кода (cooldown 30 сек)
  Future<Task<void>> resendCode({required String email});

  /// Вход по логину/email (единое поле [login] — пользователь может ввести
  /// и то, и другое) + пароль
  Future<Task<AuthToken>> login({
    required String login,
    required String password,
  });

  /// Обновление токенов (ротация — старый refresh revoked)
  Future<Task<AuthToken>> refresh({required String refreshToken});

  /// Выход — очищает токены локально и на сервере. Если на устройстве
  /// включён web push, сервер заодно отвязывает его от аккаунта
  /// (`push_token`, `web_push`); браузер отписывает `PushCubit` по
  /// [sessionEnded].
  Future<Task<void>> logout();

  /// Публичная конфигурация OAuth-провайдеров для платформы (флаг `enabled`
  /// и `client_id`, используемый как `serverClientId`/`WebAuthenticationOptions.clientId`
  /// на Android — см. `docs/tasks/oauth_login/STATUS.md`, «Открытые вопросы»)
  Future<Task<OAuthConfig>> getOAuthConfig({required String clientType});

  /// Вход/регистрация через Google id-токен — возвращает тот же результат, что [login]
  Future<Task<AuthToken>> loginWithGoogle({
    required String idToken,
    required String clientType,
  });

  /// Вход/регистрация через Apple identity-токен — [email]/[name] приходят от
  /// Apple только при первой авторизации пользователя в приложении
  Future<Task<AuthToken>> loginWithApple({
    required String identityToken,
    required String clientType,
    String? email,
    String? name,
  });
}

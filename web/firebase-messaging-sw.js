/*
 * Service worker web push (фича web_push, ../docs/tasks/web_push/mobile.md).
 *
 * Регистрирует его сам Firebase JS SDK при первом getToken() в приложении:
 *   navigator.serviceWorker.register('/firebase-messaging-sw.js',
 *     {scope: '/firebase-cloud-messaging-push-scope'})
 * Узкий scope не пересекается со scope '/' у flutter_service_worker.js: это две
 * независимые регистрации, кэш и обновление приложения этот файл не трогает.
 * Окнами приложения этот SW не управляет, поэтому WindowClient.navigate() ему
 * недоступен: по нажатию он фокусирует окно и шлёт ему postMessage, а переход
 * делает само приложение.
 *
 * Сервер шлёт только data-сообщения (backend.md P5). Firebase SDK на каждый push:
 * - если окно этого origin видно — пересылает сообщение окнам (onMessage в
 *   приложении сразу обновляет счётчик), onBackgroundMessage не вызывает;
 * - иначе вызывает onBackgroundMessage, где уведомление показываем мы.
 * WebKit (iPhone, iPad, Safari на macOS) требует показывать уведомление на
 * каждый push, иначе может отозвать подписку, поэтому там показываем и при
 * видимом окне — это делает свой обработчик push ниже.
 */
'use strict';

// Версия Firebase JS SDK, с которой работает страница (supportedFirebaseJsSdkVersion
// у firebase_core_web из pubspec.lock). Обе стороны делят IndexedDB с токеном,
// поэтому версии держим одинаковыми; расхождение ловит
// test/web/firebase_messaging_sw_test.dart.
const FIREBASE_JS_SDK_VERSION = '12.14.0';

const APP_ICON = '/icons/Icon-192.png';
const DEFAULT_TITLE = 'Smenka';

// Сообщение окну приложения о нажатии на уведомление. Тот же тип читает
// lib/core/push/web_push_platform_web.dart.
const OPEN_MESSAGE_TYPE = 'smenka:push-open';

// Параметр адреса, с которым открывается новое окно по нажатию, если окна
// приложения нет. Его читает и стирает из адреса приложение при старте.
const LAUNCH_QUERY_PARAM = 'push_notification_id';

// Свои обработчики регистрируем до Firebase SDK. Его notificationclick
// останавливает распространение только для уведомлений, показанных им самим
// (с данными FCM_MSG); наши он пропускает, но такой порядок не зависит от этой
// детали SDK.
self.addEventListener('notificationclick', (event) => {
  const data = event.notification.data;
  if (!data || data.smenkaPush !== true) return;
  event.notification.close();
  event.waitUntil(openNotification(data.notificationId));
});

self.addEventListener('push', (event) => {
  if (!mustShowEveryPush(self.navigator.userAgent)) return;
  event.waitUntil(showWhileVisible(event));
});

importScripts(
  `https://www.gstatic.com/firebasejs/${FIREBASE_JS_SDK_VERSION}/firebase-app-compat.js`,
  `https://www.gstatic.com/firebasejs/${FIREBASE_JS_SDK_VERSION}/firebase-messaging-compat.js`,
);

// Web-конфиг проекта smenka-6995a — те же значения, что в
// lib/firebase_options.dart (DefaultFirebaseOptions.web). Это не секреты: они
// уже лежат в бандле приложения. VAPID-ключа здесь нет — его приложение берёт
// из GET /push/config.
firebase.initializeApp({
  apiKey: 'AIzaSyATt0I_8kfVZx7zxbWdVzV7zqLK3hgLrIA',
  appId: '1:907574232167:web:790c750ddad2e5fd8c40c2',
  messagingSenderId: '907574232167',
  projectId: 'smenka-6995a',
  authDomain: 'smenka-6995a.firebaseapp.com',
  storageBucket: 'smenka-6995a.firebasestorage.app',
});

firebase.messaging().onBackgroundMessage((payload) => showPush(payload.data));

/**
 * WebKit не разрешает push без показа уведомления. iPadOS по умолчанию
 * представляется маком, а в worker нет maxTouchPoints, поэтому правило общее
 * для Safari на macOS: там действует то же требование WebKit.
 */
function mustShowEveryPush(userAgent) {
  if (/iPhone|iPad|iPod/.test(userAgent)) return true;
  return (
    /Macintosh/.test(userAgent) &&
    /Safari\//.test(userAgent) &&
    !/(Chrome|Chromium|CriOS|Edg|OPR|Firefox|FxiOS)\//.test(userAgent)
  );
}

/** Окно приложения сейчас видно — тот же критерий, что у Firebase SDK. */
async function hasVisibleWindow() {
  const windows = await self.clients.matchAll({
    type: 'window',
    includeUncontrolled: true,
  });
  return windows.some(
    (client) =>
      client.visibilityState === 'visible' &&
      !client.url.startsWith('chrome-extension://'),
  );
}

/**
 * Показ при видимом окне (только WebKit). В фоне уведомление покажет
 * onBackgroundMessage, поэтому здесь ничего не делаем.
 */
async function showWhileVisible(event) {
  const data = readPushData(event);
  if (!data) return;
  if (!(await hasVisibleWindow())) return;
  await showPush(data);
}

/** data из сообщения FCM ({data, from, fcmMessageId, ...}) или null. */
function readPushData(event) {
  if (!event.data) return null;
  try {
    const message = event.data.json();
    return message && typeof message.data === 'object' ? message.data : null;
  } catch (error) {
    return null;
  }
}

/**
 * Заголовок, текст и tag — из data (backend.md P5, P6). Тот же tag заменяет
 * предыдущее уведомление; renotify, чтобы повтор по событию снова дал звук и
 * вибрацию там, где браузер это поддерживает.
 */
function showPush(data) {
  if (!data) return Promise.resolve();
  const options = {
    body: data.body || '',
    icon: APP_ICON,
    data: { smenkaPush: true, notificationId: data.notification_id || null },
  };
  if (data.tag) {
    options.tag = data.tag;
    options.renotify = true;
  }
  return self.registration.showNotification(data.title || DEFAULT_TITLE, options);
}

/**
 * Нажатие: открытое окно приложения — фокус и сообщение ему (переход делает
 * приложение, как из ленты). Окна нет — новое окно с id уведомления в адресе.
 */
async function openNotification(notificationId) {
  const windows = await self.clients.matchAll({
    type: 'window',
    includeUncontrolled: true,
  });
  const appWindows = windows.filter((client) => isAppWindow(client.url));
  const target =
    appWindows.find((client) => client.focused) ||
    appWindows.find((client) => client.visibilityState === 'visible') ||
    appWindows[0];

  if (target) {
    let client = target;
    try {
      client = (await target.focus()) || target;
    } catch (error) {
      // Браузер не дал сфокусировать окно — сообщение всё равно отправим,
      // приложение откроет уведомление, когда пользователь к нему вернётся.
    }
    if (notificationId) {
      client.postMessage({
        type: OPEN_MESSAGE_TYPE,
        notification_id: notificationId,
      });
    }
    return;
  }

  const url = notificationId
    ? `/?${LAUNCH_QUERY_PARAM}=${encodeURIComponent(notificationId)}`
    : '/';
  await self.clients.openWindow(url);
}

function isAppWindow(url) {
  try {
    return new URL(url).origin === self.location.origin;
  } catch (error) {
    return false;
  }
}

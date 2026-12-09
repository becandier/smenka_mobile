// Логика web/firebase-messaging-sw.js без браузера (фича web_push).
//
// Запуск из корня smenka_mobile (Node 18+, без зависимостей):
//   make test-sw
//   # или: node --test test/web/firebase_messaging_sw.test.mjs
//
// В `make check` и CI не входит: образ CI (cirruslabs/flutter) без Node.
// `flutter test` файлы .mjs не подхватывает.
//
// SW исполняется в node:vm с подменой self/clients/registration и Firebase SDK.
// Модель SDK повторяет его поведение на data-сообщение: окно видно — переслать
// окнам, иначе вызвать onBackgroundMessage. Видимость модель SDK проверяет
// своим вызовом clients.matchAll — так стенд ловит расхождение двух проверок.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import vm from 'node:vm';

const swSource = readFileSync(
  new URL('../../web/firebase-messaging-sw.js', import.meta.url),
  'utf8',
);

const CHROME_MAC =
  'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0.0.0 Safari/537.36';
const IPHONE =
  'Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/605.1.15 Version/18.5 Mobile/15E148 Safari/604.1';
const SAFARI_MAC =
  'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Safari/605.1.15';
const ORIGIN = 'https://app.smenka.space';

/** Сравнение без учёта realm vm-контекста. */
const plain = (value) => JSON.parse(JSON.stringify(value));

/**
 * [windows] — список окон или функция (номер вызова matchAll) → список:
 * так видимость меняется между проверками.
 */
function load({ userAgent = CHROME_MAC, windows = [] } = {}) {
  const listeners = {};
  const calls = { openWindow: [], shown: [], imported: [], forwarded: [] };
  let matchAllCalls = 0;
  const matchAll = async () =>
    typeof windows === 'function' ? windows(matchAllCalls++) : windows;

  // Модель Firebase Messaging SDK: его обработчик push регистрируется при
  // importScripts, после наших.
  async function sdkPush(event) {
    const message = event.data ? event.data.json() : null;
    const clientList = await matchAll();
    if (clientList.some((client) => client.visibilityState === 'visible')) {
      for (const client of clientList) {
        client.postMessage({
          ...message,
          isFirebaseMessaging: true,
          messageType: 'push-received',
        });
        calls.forwarded.push(message);
      }
      return;
    }
    if (calls.bgHandler) await calls.bgHandler(message);
  }

  const ctx = {
    console,
    URL,
    encodeURIComponent,
    Promise,
    self: {
      navigator: { userAgent },
      location: { origin: ORIGIN },
      addEventListener: (type, fn) => (listeners[type] ??= []).push(fn),
      clients: {
        matchAll,
        openWindow: async (url) => calls.openWindow.push(url),
      },
      registration: {
        showNotification: async (title, options) =>
          calls.shown.push({ title, options }),
      },
    },
    importScripts: (...urls) => {
      calls.imported.push(...urls);
      calls.listenersAtImport = Object.fromEntries(
        Object.entries(listeners).map(([type, fns]) => [type, fns.length]),
      );
      (listeners.push ??= []).push((event) => event.waitUntil(sdkPush(event)));
    },
    firebase: {
      initializeApp: (config) => (calls.config = config),
      messaging: () => ({
        onBackgroundMessage: (fn) => (calls.bgHandler = fn),
      }),
    },
  };
  vm.createContext(ctx);
  vm.runInContext(swSource, ctx);

  const dispatch = async (type, event) => {
    const waits = [];
    event.waitUntil = (promise) => waits.push(promise);
    for (const fn of listeners[type] ?? []) fn(event);
    await Promise.all(waits);
  };
  return { calls, dispatch, ctx };
}

function windowClient(url, { visible = false, focused = false, focusFails = false } = {}) {
  return {
    url,
    visibilityState: visible ? 'visible' : 'hidden',
    focused,
    messages: [],
    focusCalls: 0,
    postMessage(message) {
      this.messages.push(plain(message));
    },
    async focus() {
      this.focusCalls++;
      if (focusFails) throw new Error('InvalidAccessError');
      return this;
    },
  };
}

const notification = (data) => ({
  data,
  closed: false,
  close() {
    this.closed = true;
  },
});

const pushEvent = (data) => ({
  data: { json: () => ({ data, from: '1', fcmMessageId: 'm' }) },
});

const appWindow = (visible) => windowClient(`${ORIGIN}/`, { visible });

test('SDK нужной версии, свои обработчики — до importScripts, VAPID нет', () => {
  const { calls } = load();
  assert.equal(calls.imported.length, 2);
  assert.ok(
    calls.imported.every((url) =>
      url.startsWith('https://www.gstatic.com/firebasejs/12.14.0/'),
    ),
  );
  assert.deepEqual(plain(calls.listenersAtImport), {
    notificationclick: 1,
    push: 1,
  });
  assert.equal(typeof calls.bgHandler, 'function');
  assert.ok(!('vapidKey' in calls.config));
});

test('нажатие без окна приложения → openWindow с id в адресе (экранирован)', async () => {
  const { calls, dispatch } = load({
    windows: [windowClient('https://other.example/')],
  });
  const n = notification({ smenkaPush: true, notificationId: 'n/1 x' });
  await dispatch('notificationclick', { notification: n });
  assert.deepEqual(plain(calls.openWindow), ['/?push_notification_id=n%2F1%20x']);
  assert.ok(n.closed);
});

test('нажатие без id → openWindow("/")', async () => {
  const { calls, dispatch } = load();
  await dispatch('notificationclick', {
    notification: notification({ smenkaPush: true, notificationId: null }),
  });
  assert.deepEqual(plain(calls.openWindow), ['/']);
});

test('окно есть → focus() и postMessage сфокусированному, без openWindow', async () => {
  const hidden = windowClient(`${ORIGIN}/shift`);
  const focused = windowClient(`${ORIGIN}/profile`, { visible: true, focused: true });
  const { calls, dispatch } = load({ windows: [hidden, focused] });
  await dispatch('notificationclick', {
    notification: notification({ smenkaPush: true, notificationId: 'n-7' }),
  });
  assert.equal(calls.openWindow.length, 0);
  assert.equal(focused.focusCalls, 1);
  assert.deepEqual(focused.messages, [
    { type: 'smenka:push-open', notification_id: 'n-7' },
  ]);
  assert.equal(hidden.messages.length, 0);
});

test('приоритет: видимое окно раньше первого скрытого', async () => {
  const first = windowClient(`${ORIGIN}/a`);
  const visible = windowClient(`${ORIGIN}/b`, { visible: true });
  const { dispatch } = load({ windows: [first, visible] });
  await dispatch('notificationclick', {
    notification: notification({ smenkaPush: true, notificationId: 'n-8' }),
  });
  assert.equal(visible.messages.length, 1);
  assert.equal(first.messages.length, 0);
});

test('focus() отклонён → сообщение всё равно отправлено', async () => {
  const win = windowClient(`${ORIGIN}/`, { focusFails: true });
  const { calls, dispatch } = load({ windows: [win] });
  await dispatch('notificationclick', {
    notification: notification({ smenkaPush: true, notificationId: 'n-9' }),
  });
  assert.deepEqual(win.messages, [
    { type: 'smenka:push-open', notification_id: 'n-9' },
  ]);
  assert.equal(calls.openWindow.length, 0);
});

test('чужое уведомление (FCM_MSG от SDK) наш обработчик не трогает', async () => {
  const { calls, dispatch } = load();
  const n = notification({ FCM_MSG: { data: {} } });
  await dispatch('notificationclick', { notification: n });
  assert.equal(n.closed, false);
  assert.equal(calls.openWindow.length, 0);
});

test('показ: заголовок, текст, иконка, tag + renotify, id для нажатия', async () => {
  const { calls, dispatch } = load({ windows: [appWindow(false)] });
  await dispatch(
    'push',
    pushEvent({ title: 'T', body: 'B', tag: 'checklist:1', notification_id: 'n-1' }),
  );
  assert.deepEqual(plain(calls.shown), [
    {
      title: 'T',
      options: {
        body: 'B',
        icon: '/icons/Icon-192.png',
        data: { smenkaPush: true, notificationId: 'n-1' },
        tag: 'checklist:1',
        renotify: true,
      },
    },
  ]);
});

test('без tag — нет tag/renotify; без title — «Smenka»', async () => {
  const { calls, dispatch } = load({ windows: [appWindow(false)] });
  await dispatch('push', pushEvent({ body: 'B' }));
  assert.equal(calls.shown[0].title, 'Smenka');
  assert.ok(!('tag' in calls.shown[0].options));
  assert.ok(!('renotify' in calls.shown[0].options));
  assert.equal(calls.shown[0].options.data.notificationId, null);
});

// Ровно одно уведомление на push: все сочетания видимости, в том числе
// видимость, сменившаяся между проверками.
const visibilityCases = [
  ['окно видно', () => [appWindow(true)]],
  ['окна не видно', () => [appWindow(false)]],
  ['окон нет', () => []],
  ['видимость сменилась: видно → скрыто', (call) => [appWindow(call === 0)]],
  ['видимость сменилась: скрыто → видно', (call) => [appWindow(call !== 0)]],
];

for (const [userAgent, label] of [
  [IPHONE, 'iPhone'],
  [SAFARI_MAC, 'Safari macOS'],
]) {
  for (const [name, windows] of visibilityCases) {
    test(`WebKit (${label}), ${name} → ровно одно уведомление`, async () => {
      const { calls, dispatch } = load({ userAgent, windows });
      await dispatch('push', pushEvent({ title: 'T', tag: 'x' }));
      assert.equal(calls.shown.length, 1);
    });
  }
}

for (const [name, windows] of visibilityCases) {
  test(`Chrome, ${name} → не больше одного уведомления, решает SDK`, async () => {
    const { calls, dispatch } = load({ windows });
    await dispatch('push', pushEvent({ title: 'T' }));
    assert.ok(calls.shown.length <= 1, `показано ${calls.shown.length}`);
    // Показ ровно тогда, когда SDK не переслал push окну.
    assert.equal(calls.shown.length + calls.forwarded.length > 0, true);
    assert.equal(calls.shown.length === 1, calls.forwarded.length === 0);
  });
}

test('Chrome, окно видно → без показа, push переслан окну (счётчик)', async () => {
  const win = appWindow(true);
  const { calls, dispatch } = load({ windows: [win] });
  await dispatch('push', pushEvent({ title: 'T' }));
  assert.equal(calls.shown.length, 0);
  assert.equal(win.messages[0].messageType, 'push-received');
});

test('WebKit, окно видно → показ и пересылка окну (счётчик)', async () => {
  const win = appWindow(true);
  const { calls, dispatch } = load({ userAgent: IPHONE, windows: [win] });
  await dispatch('push', pushEvent({ title: 'T' }));
  assert.equal(calls.shown.length, 1);
  assert.equal(win.messages.length, 1);
});

test('WebKit, битый payload → всё равно одно уведомление «Smenka»', async () => {
  const { calls, dispatch } = load({ userAgent: IPHONE, windows: [appWindow(true)] });
  const broken = {
    data: {
      json: () => {
        throw new SyntaxError('bad');
      },
    },
  };
  // Модель SDK на битом payload падает, как и настоящий; считаем только наш
  // показ.
  await dispatch('push', broken).catch(() => {});
  assert.equal(calls.shown.length, 1);
  assert.equal(calls.shown[0].title, 'Smenka');
});

test('определение WebKit по UA', () => {
  const cases = [
    [IPHONE, true],
    [
      'Mozilla/5.0 (iPad; CPU OS 17_0 like Mac OS X) AppleWebKit/605.1.15 Version/17.0 Mobile/15E148 Safari/604.1',
      true,
    ],
    [
      'Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) CriOS/131.0 Mobile/15E148 Safari/604.1',
      true,
    ],
    [SAFARI_MAC, true],
    [CHROME_MAC, false],
    [`${CHROME_MAC} Edg/158.0`, false],
    ['Mozilla/5.0 (Macintosh; Intel Mac OS X 14.5; rv:133.0) Gecko/20100101 Firefox/133.0', false],
    [
      'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0 Mobile Safari/537.36',
      false,
    ],
    [
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/158.0 Safari/537.36',
      false,
    ],
  ];
  const { ctx } = load();
  for (const [userAgent, expected] of cases) {
    assert.equal(
      vm.runInContext(`mustShowEveryPush(${JSON.stringify(userAgent)})`, ctx),
      expected,
      userAgent,
    );
  }
});

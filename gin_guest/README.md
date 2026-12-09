# Gin — застосунок гостя (v1 для HomeTest)

Flutter-застосунок для iOS і Android (працює й у вебі). Бекенд: Supabase, проєкт `gin`.

## Що вміє

- Вхід: Google, Apple (на iOS і в вебі), e-mail + пароль.
- Вхід у кімнату за кодом або скануванням QR. Геолокація надсилається, якщо дозволена;
  для бару HomeTest перевірка вимкнена на сервері.
- Каталог із вкладками «Музика» та «Караоке», пошук, замовлення за 25 Джинбаксів.
- Черга кімнати в реальному часі, свої пісні підсвічені.
- Баланс і історія операцій (поповнення, списання, повернення).

Гроші й черга змінюються тільки через функції на сервері (`join_room`, `enqueue_track`),
застосунок лише викликає їх. Тому баланс не можна змінити з телефона.

## Запуск (Windows, VS Code)

1. У цій папці виконайте, щоб створити платформні папки `android/`, `ios/`, `web/`:

   ```
   flutter create . --project-name gin_guest --org io.gin --platforms=android,ios,web
   ```

   Ваші файли `lib/` і `pubspec.yaml` вона не перезапише.

   Після цього видаліть файл `test/widget_test.dart`, який створює Flutter: він посилається на
   демо-застосунок, якого тут немає. Потрібен Flutter 3.27 або новіший.

2. Завантажте залежності: `flutter pub get`

3. Додайте дозволи з файлу `PLATFORM_SETUP.md` (камера для QR, геолокація, глибоке посилання).

4. Запуск: `flutter run`

## Налаштування в Supabase (один раз)

- Authentication → Providers: увімкніть Email, Google, Apple.
- Authentication → URL Configuration → Redirect URLs: додайте `io.gin.guest://login-callback/`.
- Для тесту вдома можна вимкнути «Confirm email», щоб реєструватись без листа.

## Перший тест

1. Зареєструйтесь у застосунку.
2. Скажіть мені свій e-mail, я зроблю вас адміном і дам тестові Джинбакси.
   Або самостійно в SQL Editor Supabase (id знайдете в Authentication → Users):

   ```sql
   update public.profiles set role = 'admin' where user_id = '<ваш user id>';
   update public.wallets set balance = balance + 100 where user_id = '<ваш user id>';
   ```
3. Код тестової кімнати — у таблиці `rooms`, колонка `join_code`.
4. Зайдіть у кімнату. Щоб замовляти, потрібна приставка онлайн
   (`devices.last_seen_at` не старше 2 хвилин). Поки приставки немає, для тесту можна
   тимчасово вимкнути перевірку: `update app_settings set value = 0 where key = 'require_tv_online';`
5. У каталозі зараз 6 активних пісень. Решту вмикайте, додаючи `youtube_id`.

## Структура

```
lib/
  main.dart            старт, ініціалізація Supabase
  config.dart          URL і publishable-ключ проєкту
  data/models.dart     моделі
  data/repo.dart       усі запити до Supabase
  util/errors.dart     людські повідомлення про помилки сервера
  screens/             вхід, вхід у кімнату, головний екран, вкладки
```

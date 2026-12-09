/// Налаштування підключення до Supabase (проєкт "gin").
/// Publishable-ключ призначений для клієнтських застосунків, його можна зберігати тут:
/// доступ до даних обмежують політики RLS у базі.
class AppConfig {
  static const supabaseUrl = 'https://pfevmfxwuqyniwygrjli.supabase.co';
  static const supabaseKey = 'sb_publishable_O_jgtMtq4fCeNbwPWufefg_hWgCOaw7';

  /// Адреса повернення після входу через Google/Apple (глибоке посилання).
  static const oauthRedirect = 'io.gin.guest://login-callback/';
}

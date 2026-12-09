/// Підключення до Supabase (проєкт "gin"). Publishable-ключ призначений для клієнтів:
/// доступ до даних обмежують політики RLS у базі.
class AppConfig {
  static const supabaseUrl = 'https://pfevmfxwuqyniwygrjli.supabase.co';
  static const supabaseKey = 'sb_publishable_O_jgtMtq4fCeNbwPWufefg_hWgCOaw7';

  /// Як часто приставка "озивається" серверу, коли вже прив'язана до кімнати.
  /// Сервер вважає її онлайн, якщо останній сигнал не старший за 2 хвилини.
  static const heartbeatBound = Duration(seconds: 15);

  /// Як часто перевіряємо прив'язку, поки приставку ще не додали до кімнати.
  static const heartbeatUnbound = Duration(seconds: 5);

  /// Якщо відео не почало грати за цей час (завислo чи заблоковане), пропускаємо трек.
  static const startTimeout = Duration(seconds: 25);
}

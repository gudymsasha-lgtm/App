import 'package:supabase_flutter/supabase_flutter.dart';

/// Коди помилок, які повертають функції в базі (raise exception '...').
const _messages = <String, String>{
  'not_authenticated': 'Потрібно увійти в акаунт.',
  'not_in_room': 'Спершу зайдіть у кімнату.',
  'room_not_found': 'Кімнату з таким кодом не знайдено.',
  'bar_not_found': 'Цей заклад зараз недоступний.',
  'room_not_active': 'Ця кімната зараз закрита.',
  'too_far': 'Ви занадто далеко від закладу.',
  'location_required': 'Потрібен доступ до геолокації, щоб зайти в кімнату.',
  'queue_limit': 'У черзі вже максимум ваших пісень. Дочекайтесь, поки зіграють.',
  'not_enough_ginbucks': 'Недостатньо Джинбаксів.',
  'tv_offline':
      'Немає зв\'язку з телевізором у цій кімнаті. Нічого не списано.',
  'track_not_found': 'Цей трек зараз недоступний.',
  'no_wallet': 'Гаманець не знайдено. Спробуйте перезайти.',
  'no_profile': 'Профіль не знайдено. Спробуйте перезайти.',
};

String friendlyError(Object error) {
  final String raw;
  if (error is PostgrestException) {
    raw = error.message;
  } else if (error is AuthException) {
    return error.message;
  } else {
    raw = error.toString();
  }
  for (final entry in _messages.entries) {
    if (raw.contains(entry.key)) return entry.value;
  }
  return 'Щось пішло не так. Перевірте з\'єднання й спробуйте ще раз.';
}

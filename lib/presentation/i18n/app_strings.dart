import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/presentation/i18n/app_locale.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';

/// Framework-UI string table, keyed by string id then by language code.
///
/// Scope: tab labels, screen titles, settings labels, menu tiles. The prayer
/// texts themselves are NEVER translated here — they live in the JSON assets
/// and are always Hebrew. Hebrew liturgical proper nouns (Shacharit, Birkat
/// HaMazon, …) are transliterated in the non-Hebrew columns.
const Map<String, Map<String, String>> _table = {
  // ── Bottom navigation ──────────────────────────────────────────────────
  'tab_prayers': {
    'he': 'תפילות',
    'en': 'Prayers',
    'ru': 'Молитвы',
    'fr': 'Prières',
  },
  'tab_berachot': {
    'he': 'ברכות',
    'en': 'Blessings',
    'ru': 'Благословения',
    'fr': 'Bénédictions',
  },
  'tab_tehillim': {
    'he': 'תהילים',
    'en': 'Tehillim',
    'ru': 'Теилим',
    'fr': 'Tehilim',
  },
  'tehillim_month': {
    'he': 'היום בחודש',
    'en': 'By day of the month',
    'ru': 'По дню месяца',
    'fr': 'Selon le jour du mois',
  },
  'tehillim_week': {
    'he': 'היום בשבוע',
    'en': 'By day of the week',
    'ru': 'По дню недели',
    'fr': 'Selon le jour de la semaine',
  },
  'tehillim_chapters': {
    'he': 'כל הפרקים',
    'en': 'All chapters',
    'ru': 'Все главы',
    'fr': 'Tous les chapitres',
  },
  'tehillim_previous': {
    'he': 'הפרק הקודם',
    'en': 'Previous chapter',
    'ru': 'Предыдущая глава',
    'fr': 'Chapitre précédent',
  },
  'tehillim_next': {
    'he': 'הפרק הבא',
    'en': 'Next chapter',
    'ru': 'Следующая глава',
    'fr': 'Chapitre suivant',
  },
  'tehillim_error': {
    'he': 'לא ניתן לטעון את התהילים',
    'en': 'Could not load Tehillim',
    'ru': 'Не удалось загрузить Теилим',
    'fr': 'Impossible de charger les Tehilim',
  },
  'tab_settings': {
    'he': 'הגדרות',
    'en': 'Settings',
    'ru': 'Настройки',
    'fr': 'Réglages',
  },
  'tab_calendar': {
    'he': 'לוח',
    'en': 'Calendar',
    'ru': 'Календарь',
    'fr': 'Calendrier',
  },
  // ── Calendar location (zmanim) ──────────────────────────────────────────
  'section_zmanim_location': {
    'he': 'מיקום לזמנים',
    'en': 'Location for times',
    'ru': 'Местоположение для времён',
    'fr': 'Lieu pour les horaires',
  },
  'use_gps': {
    'he': 'מיקום נוכחי (GPS)',
    'en': 'Current location (GPS)',
    'ru': 'Текущее местоположение (GPS)',
    'fr': 'Position actuelle (GPS)',
  },
  'use_gps_sub': {
    'he': 'זמנים מדויקים לפי מיקומך · דורש הרשאה',
    'en': 'Accurate times for your location · needs permission',
    'ru': 'Точное время по местоположению · нужно разрешение',
    'fr': 'Horaires précis selon votre position · autorisation requise',
  },
  'city_for_times': {
    'he': 'עיר לזמני היום',
    'en': 'City for times',
    'ru': 'Город для времён',
    'fr': 'Ville pour les horaires',
  },
  'choose_city': {
    'he': 'בחר עיר',
    'en': 'Choose a city',
    'ru': 'Выберите город',
    'fr': 'Choisir une ville',
  },
  // ── Prayer list ────────────────────────────────────────────────────────
  'shacharit': {
    'he': 'שחרית',
    'en': 'Shacharit',
    'ru': 'Шахарит',
    'fr': "Cha'harit",
  },
  'mincha': {
    'he': 'מנחה',
    'en': 'Mincha',
    'ru': 'Минха',
    'fr': "Min'ha",
  },
  'maariv': {
    'he': 'ערבית',
    'en': 'Maariv',
    'ru': 'Маарив',
    'fr': 'Arvit',
  },
  'now_badge': {
    'he': 'עכשיו',
    'en': 'Now',
    'ru': 'Сейчас',
    'fr': 'Maintenant',
  },
  'jump_to_section': {
    'he': 'קפיצה לקטע',
    'en': 'Jump to section',
    'ru': 'Перейти к разделу',
    'fr': 'Aller à la section',
  },
  // {nusach} is replaced at runtime with the localized rite name.
  'banner_nusach_notice': {
    'he': 'התפילה מוצגת בנוסח {nusach}. ניתן לשנות בהגדרות.',
    'en': 'The prayer is shown in the {nusach} rite. You can change this in Settings.',
    'ru': 'Молитва показана в нусахе {nusach}. Изменить можно в настройках.',
    'fr': 'La prière est affichée selon le rite {nusach}. Modifiable dans les réglages.',
  },
  'open_settings': {
    'he': 'פתח הגדרות',
    'en': 'Open settings',
    'ru': 'Открыть настройки',
    'fr': 'Ouvrir les réglages',
  },
  'close': {
    'he': 'סגור',
    'en': 'Close',
    'ru': 'Закрыть',
    'fr': 'Fermer',
  },
  // ── Day timeline (prayers home) ─────────────────────────────────────────
  'zman_alot': {
    'he': 'עלות השחר',
    'en': 'Dawn',
    'ru': 'Рассвет',
    'fr': 'Aube',
  },
  'zman_sunrise': {
    'he': 'הנץ החמה',
    'en': 'Sunrise',
    'ru': 'Восход',
    'fr': 'Lever du soleil',
  },
  'zman_sofZmanShma': {
    'he': 'סוף זמן ק״ש (גר״א)',
    'en': 'Latest Shema (GRA)',
    'ru': 'Конец времени Шма (Гра)',
    'fr': 'Fin du Chema (Gra)',
  },
  'zman_sofZmanTefila': {
    'he': 'סוף זמן תפילה (גר״א)',
    'en': 'Latest Shacharit (GRA)',
    'ru': 'Конец времени молитвы (Гра)',
    'fr': 'Fin de la prière (Gra)',
  },
  'zman_chatzot': {
    'he': 'חצות היום',
    'en': 'Midday',
    'ru': 'Полдень',
    'fr': 'Midi solaire',
  },
  'zman_minchaGedola': {
    'he': 'מנחה גדולה',
    'en': 'Mincha Gedola',
    'ru': 'Минха гдола',
    'fr': "Min'ha Guedola",
  },
  'zman_minchaKetana': {
    'he': 'מנחה קטנה',
    'en': 'Mincha Ketana',
    'ru': 'Минха ктана',
    'fr': "Min'ha Ketana",
  },
  'zman_plagHamincha': {
    'he': 'פלג המנחה',
    'en': 'Plag HaMincha',
    'ru': 'Плаг а-Минха',
    'fr': "Plag HaMin'ha",
  },
  'zman_candleLighting': {
    'he': 'הדלקת נרות',
    'en': 'Candle lighting',
    'ru': 'Зажигание свечей',
    'fr': 'Allumage des bougies',
  },
  'zman_sunset': {
    'he': 'שקיעת החמה',
    'en': 'Sunset',
    'ru': 'Закат',
    'fr': 'Coucher du soleil',
  },
  'zman_tzeit': {
    'he': 'צאת הכוכבים',
    'en': 'Nightfall',
    'ru': 'Выход звёзд',
    'fr': 'Sortie des étoiles',
  },
  'zman_chatzotNight': {
    'he': 'חצות הלילה',
    'en': 'Midnight (chatzot)',
    'ru': 'Полночь (хацот)',
    'fr': 'Minuit (hatsot)',
  },
  'until_time': {
    'he': 'עד {time}',
    'en': 'until {time}',
    'ru': 'до {time}',
    'fr': "jusqu'à {time}",
  },
  'from_time': {
    'he': 'מ־{time}',
    'en': 'from {time}',
    'ru': 'с {time}',
    'fr': 'dès {time}',
  },
  'left_hours': {
    'he': '{duration} שעות עד {event}',
    'en': '{duration} hours to {event}',
    'ru': '{duration} ч: {event}',
    'fr': '{duration} h : {event}',
  },
  'left_minutes': {
    'he': '{duration} דק׳ עד {event}',
    'en': '{duration} min to {event}',
    'ru': '{duration} мин: {event}',
    'fr': '{duration} min : {event}',
  },
  'nusach_prefix': {
    'he': 'נוסח {nusach}',
    'en': '{nusach}',
    'ru': '{nusach}',
    'fr': '{nusach}',
  },
  'font_increase': {
    'he': 'הגדלת גופן',
    'en': 'Larger text',
    'ru': 'Крупнее',
    'fr': 'Agrandir le texte',
  },
  'font_decrease': {
    'he': 'הקטנת גופן',
    'en': 'Smaller text',
    'ru': 'Мельче',
    'fr': 'Réduire le texte',
  },
  'until_sunset': {
    'he': 'עד השקיעה',
    'en': 'to sunset',
    'ru': 'до заката',
    'fr': 'avant le coucher',
  },
  'day_length': {
    'he': 'אורך היום',
    'en': 'day length',
    'ru': 'длина дня',
    'fr': 'durée du jour',
  },
  // ── Berachot list ──────────────────────────────────────────────────────
  'birkat_hamazon': {
    'he': 'ברכת המזון',
    'en': 'Birkat HaMazon',
    'ru': 'Биркат а-Мазон',
    'fr': 'Birkat HaMazon',
  },
  'birkat_hamazon_sub': {
    'he': 'לאחר סעודת לחם',
    'en': 'After a bread meal',
    'ru': 'После трапезы с хлебом',
    'fr': 'Après un repas avec du pain',
  },
  'meein_shalosh': {
    'he': 'ברכה מעין שלוש',
    'en': "Me'ein Shalosh",
    'ru': 'Меэйн Шалош',
    'fr': 'Méein Chaloch',
  },
  'meein_shalosh_sub': {
    'he': 'לאחר מזונות, יין ופירות',
    'en': 'After grains, wine & fruit',
    'ru': 'После злаков, вина и фруктов',
    'fr': 'Après céréales, vin et fruits',
  },
  'tefilat_haderech': {
    'he': 'תפילת הדרך',
    'en': "Traveler's Prayer",
    'ru': 'Дорожная молитва',
    'fr': 'Prière du voyageur',
  },
  'tefilat_haderech_sub': {
    'he': 'לפני יציאה לדרך',
    'en': 'Before setting out',
    'ru': 'Перед дорогой',
    'fr': 'Avant de prendre la route',
  },
  'kiddush_levana': {
    'he': 'ברכת הלבנה',
    'en': 'Kiddush Levana',
    'ru': 'Кидуш Левана',
    'fr': 'Kiddouch Levana',
  },
  'coming_soon': {
    'he': 'בקרוב',
    'en': 'Coming soon',
    'ru': 'Скоро',
    'fr': 'Bientôt',
  },
  // ── Settings: sections & options ───────────────────────────────────────
  'section_nusach': {
    'he': 'נוסח התפילה',
    'en': 'Prayer rite',
    'ru': 'Нусах молитвы',
    'fr': 'Rite de prière',
  },
  'nusach_ashkenaz': {
    'he': 'אשכנז',
    'en': 'Ashkenaz',
    'ru': 'Ашкеназ',
    'fr': 'Achkénaze',
  },
  'nusach_sfard': {
    'he': 'ספרד',
    'en': 'Sfard',
    'ru': 'Сфард',
    'fr': 'Sfarad',
  },
  'nusach_edot_mizrach': {
    'he': 'עדות המזרח',
    'en': 'Edot HaMizrach',
    'ru': 'Эдот а-Мизрах',
    'fr': 'Edot HaMizrah',
  },
  'section_davener': {
    'he': 'מתפלל/ת',
    'en': 'Worshipper',
    'ru': 'Молящийся',
    'fr': 'Fidèle',
  },
  'i_am_woman': {
    'he': 'אני אשה',
    'en': 'I am a woman',
    'ru': 'Я женщина',
    'fr': 'Je suis une femme',
  },
  'section_location': {
    'he': 'מיקום',
    'en': 'Location',
    'ru': 'Местоположение',
    'fr': 'Lieu',
  },
  'in_israel': {
    'he': 'אני בארץ ישראל',
    'en': 'I am in the Land of Israel',
    'ru': 'Я в Земле Израиля',
    'fr': "Je suis en Terre d'Israël",
  },
  'section_prayer': {
    'he': 'תפילה',
    'en': 'Prayer',
    'ru': 'Молитва',
    'fr': 'Prière',
  },
  'with_minyan': {
    'he': 'מתפלל במניין',
    'en': 'Praying with a minyan',
    'ru': 'Молюсь с миньяном',
    'fr': 'Je prie avec un minyan',
  },
  'section_purim': {
    'he': 'פורים',
    'en': 'Purim',
    'ru': 'Пурим',
    'fr': 'Pourim',
  },
  'purim_14': {
    'he': 'י״ד אדר (פרזים)',
    'en': '14 Adar (unwalled cities)',
    'ru': '14 Адара (города без стен)',
    'fr': '14 Adar (villes ouvertes)',
  },
  'purim_15': {
    'he': 'ט״ו אדר (מוקפין — ירושלים)',
    'en': '15 Adar (walled cities — Jerusalem)',
    'ru': '15 Адара (города со стеной — Иерусалим)',
    'fr': '15 Adar (villes fortifiées — Jérusalem)',
  },
  'purim_both': {
    'he': 'שני הימים (מסופק)',
    'en': 'Both days (doubtful)',
    'ru': 'Оба дня (сомнение)',
    'fr': 'Les deux jours (doute)',
  },
  'section_display': {
    'he': 'תצוגה',
    'en': 'Display',
    'ru': 'Отображение',
    'fr': 'Affichage',
  },
  'show_labels': {
    'he': 'הצגת כותרות קטעים',
    'en': 'Show section labels',
    'ru': 'Показывать заголовки разделов',
    'fr': 'Afficher les titres de sections',
  },
  'section_font': {
    'he': 'גודל גופן',
    'en': 'Font size',
    'ru': 'Размер шрифта',
    'fr': 'Taille de police',
  },
  'section_language': {
    'he': 'שפת הממשק',
    'en': 'Interface language',
    'ru': 'Язык интерфейса',
    'fr': "Langue de l'interface",
  },
  'section_contact': {
    'he': 'יצירת קשר',
    'en': 'Contact',
    'ru': 'Связаться',
    'fr': 'Contact',
  },
  'send_support_email': {
    'he': 'שלח מייל לתמיכה',
    'en': 'Email support',
    'ru': 'Написать в поддержку',
    'fr': 'Contacter le support',
  },
  'support': {
    'he': 'לתמיכה',
    'en': 'Support',
    'ru': 'Поддержка',
    'fr': 'Support',
  },
  // ── Compass (prayer direction toward Har HaBayit) ───────────────────────
  'compass_title': {
    'he': 'כיוון התפילה',
    'en': 'Prayer direction',
    'ru': 'Направление молитвы',
    'fr': 'Direction de la prière',
  },
  'compass_tooltip': {
    'he': 'כיוון התפילה',
    'en': 'Prayer direction',
    'ru': 'Направление молитвы',
    'fr': 'Direction de la prière',
  },
  'compass_facing': {
    'he': 'מול הר הבית',
    'en': 'Facing the Temple Mount',
    'ru': 'Вы обращены к Храмовой горе',
    'fr': 'Face au mont du Temple',
  },
  'compass_ready': {
    'he': 'אפשר להתפלל',
    'en': 'You can start praying',
    'ru': 'Можно молиться',
    'fr': 'Vous pouvez prier',
  },
  'compass_instruction': {
    'he': 'החזיקו את הטלפון שטוח והסתובבו עד שהטבעת נסגרת',
    'en': 'Hold the phone flat and turn until the ring closes',
    'ru': 'Держите телефон горизонтально и поворачивайтесь, пока кольцо не замкнётся',
    'fr': "Tenez le téléphone à plat et tournez jusqu'à fermer l'anneau",
  },
  'compass_right': {
    'he': 'ימינה',
    'en': 'to the right',
    'ru': 'направо',
    'fr': 'à droite',
  },
  'compass_left': {
    'he': 'שמאלה',
    'en': 'to the left',
    'ru': 'налево',
    'fr': 'à gauche',
  },
  'compass_distance': {
    'he': '{km} ק״מ מהר הבית',
    'en': '{km} km from the Temple Mount',
    'ru': '{km} км до Храмовой горы',
    'fr': '{km} km du mont du Temple',
  },
  'compass_no_sensor': {
    'he': 'אין חיישן מצפן במכשיר זה',
    'en': 'This device has no compass sensor',
    'ru': 'На этом устройстве нет датчика компаса',
    'fr': "Cet appareil n'a pas de boussole",
  },
  'compass_note_gps': {
    'he': 'הכיוון מחושב לפי מיקומך הנוכחי',
    'en': 'Direction based on your current location',
    'ru': 'Направление по вашему текущему местоположению',
    'fr': 'Direction selon votre position actuelle',
  },
  'compass_note_city': {
    'he': 'מיקום מדויק לא זמין · הכיוון לפי {city}',
    'en': 'Precise location unavailable · direction for {city}',
    'ru': 'Точное местоположение недоступно · направление для {city}',
    'fr': 'Position précise indisponible · direction pour {city}',
  },
  // ── Berachot, Tehillim and reading ─────────────────────────────────────
  'group_blessings': {
    'he': 'ברכות',
    'en': 'Blessings',
    'ru': 'Благословения',
    'fr': 'Bénédictions',
  },
  'group_shabbat': {
    'he': 'שבת וחגים',
    'en': 'Shabbat and Yom Tov',
    'ru': 'Шабат и праздники',
    'fr': 'Chabbat et fêtes',
  },
  'group_night': {
    'he': 'לילה',
    'en': 'Night',
    'ru': 'Ночь',
    'fr': 'Nuit',
  },
  'candle_lighting': {
    'he': 'הדלקת נרות',
    'en': 'Candle lighting',
    'ru': 'Зажигание свечей',
    'fr': 'Allumage des bougies',
  },
  'candle_lighting_sub': {
    'he': 'שבת, יום טוב, יום כיפור וחנוכה',
    'en': 'Shabbat, Yom Tov, Yom Kippur and Chanukah',
    'ru': 'Шабат, Йом Тов, Йом Кипур и Ханука',
    'fr': 'Chabbat, Yom Tov, Yom Kippour et Hanouka',
  },
  'kiddush': {
    'he': 'קידוש ליל שבת',
    'en': 'Friday night Kiddush',
    'ru': 'Кидуш вечера Шабата',
    'fr': 'Kiddouch du vendredi soir',
  },
  'kiddush_sub': {
    'he': 'שלום עליכם, אשת חיל וקידוש',
    'en': 'Shalom Aleichem, Eshet Chayil and Kiddush',
    'ru': 'Шалом Алейхем, Эшет Хаиль и Кидуш',
    'fr': 'Chalom Alé\'hem, Échet \'Haïl et Kiddouch',
  },
  'kiddush_day': {
    'he': 'קידוש יום שבת',
    'en': 'Shabbat day Kiddush',
    'ru': 'Дневной кидуш Шабата',
    'fr': 'Kiddouch du jour de Chabbat',
  },
  'kiddush_day_sub': {
    'he': 'לסעודת הבוקר',
    'en': 'For the morning meal',
    'ru': 'К утренней трапезе',
    'fr': 'Pour le repas du matin',
  },
  'havdalah': {
    'he': 'הבדלה',
    'en': 'Havdalah',
    'ru': 'Авдала',
    'fr': 'Havdala',
  },
  'havdalah_sub': {
    'he': 'מוצאי שבת ומוצאי יום טוב',
    'en': 'After Shabbat and Yom Tov',
    'ru': 'На исходе Шабата и Йом Това',
    'fr': 'À la sortie de Chabbat et de Yom Tov',
  },
  'shema_al_hamita': {
    'he': 'קריאת שמע על המיטה',
    'en': 'Bedtime Shema',
    'ru': 'Шма перед сном',
    'fr': 'Chéma du coucher',
  },
  'shema_al_hamita_sub': {
    'he': 'לפני השינה',
    'en': 'Before going to sleep',
    'ru': 'Перед сном',
    'fr': 'Avant de dormir',
  },
  'kiddush_levana_sub': {
    'he': 'ברכה על הלבנה בחידושה',
    'en': 'Blessing over the new moon',
    'ru': 'Благословение на обновление луны',
    'fr': 'Bénédiction sur la nouvelle lune',
  },
  'tehillim_resume': {
    'he': 'המשך קריאה',
    'en': 'Continue reading',
    'ru': 'Продолжить чтение',
    'fr': 'Reprendre la lecture',
  },
  'tehillim_names': {
    'he': 'תהילים לפי שם',
    'en': 'Tehillim by name',
    'ru': 'Теилим по имени',
    'fr': 'Tehilim par nom',
  },
  'tehillim_names_sub': {
    'he': 'לרפואה או לעילוי נשמה',
    'en': 'For healing or in memory',
    'ru': 'За выздоровление или в память',
    'fr': 'Pour la guérison ou à la mémoire',
  },
  'tehillim_refua': {
    'he': 'לרפואה',
    'en': 'For healing',
    'ru': 'За выздоровление',
    'fr': 'Pour la guérison',
  },
  'tehillim_iluiNeshama': {
    'he': 'לעילוי נשמה',
    'en': 'In memory',
    'ru': 'В память',
    'fr': 'À la mémoire',
  },
  'tehillim_name': {
    'he': 'שם',
    'en': 'Name',
    'ru': 'Имя',
    'fr': 'Nom',
  },
  'tehillim_name_help': {
    'he': 'בעברית, למשל: משה בן שרה. השם נשמר במכשיר בלבד.',
    'en': 'In Hebrew letters, e.g. משה בן שרה. The name stays on this device.',
    'ru': 'На иврите, например: משה בן שרה. Имя хранится только на устройстве.',
    'fr': 'En hébreu, par exemple : משה בן שרה. Le nom reste sur l\'appareil.',
  },
  'tehillim_open': {
    'he': 'פתיחת הפרקים',
    'en': 'Open the chapters',
    'ru': 'Открыть главы',
    'fr': 'Ouvrir les chapitres',
  },
  'tehillim_saved_names': {
    'he': 'שמות שמורים',
    'en': 'Saved names',
    'ru': 'Сохранённые имена',
    'fr': 'Noms enregistrés',
  },
  'remove': {
    'he': 'הסרה',
    'en': 'Remove',
    'ru': 'Удалить',
    'fr': 'Supprimer',
  },
  'tikkun_haklali': {
    'he': 'תיקון הכללי',
    'en': 'Tikkun HaKlali',
    'ru': 'Тикун а-Клали',
    'fr': 'Tikoun HaKlali',
  },
  'tikkun_haklali_sub': {
    'he': 'עשרת המזמורים',
    'en': 'The ten psalms',
    'ru': 'Десять псалмов',
    'fr': 'Les dix psaumes',
  },
  'tehillim_before': {
    'he': 'תפילה לפני תהילים',
    'en': 'Prayer before Tehillim',
    'ru': 'Молитва перед Теилим',
    'fr': 'Prière avant les Tehilim',
  },
  'tehillim_after': {
    'he': 'תפילה אחרי תהילים',
    'en': 'Prayer after Tehillim',
    'ru': 'Молитва после Теилим',
    'fr': 'Prière après les Tehilim',
  },
  'tehillim_mark_read': {
    'he': 'סימון כנקרא',
    'en': 'Mark as read',
    'ru': 'Отметить как прочитанное',
    'fr': 'Marquer comme lu',
  },
  'tehillim_read': {
    'he': 'נקרא',
    'en': 'Read',
    'ru': 'Прочитано',
    'fr': 'Lu',
  },
  'tehillim_progress': {
    'he': 'נקראו {read} מתוך {all} פרקים',
    'en': '{read} of {all} chapters read',
    'ru': 'Прочитано глав: {read} из {all}',
    'fr': '{read} chapitres lus sur {all}',
  },
  'tehillim_restart': {
    'he': 'התחלה מחדש',
    'en': 'Start over',
    'ru': 'Начать заново',
    'fr': 'Recommencer',
  },
  'tehillim_completed': {
    'he': 'סיומי הספר: {count}',
    'en': 'Times completed: {count}',
    'ru': 'Завершено раз: {count}',
    'fr': 'Livre terminé : {count} fois',
  },
  'tehillim_finished_title': {
    'he': 'סיימת את ספר תהילים',
    'en': 'You finished Tehillim',
    'ru': 'Вы закончили Теилим',
    'fr': 'Vous avez terminé les Tehilim',
  },
  'tehillim_finished_body': {
    'he': 'יהי רצון שיתקבל ברצון. הסימון התאפס, ואפשר להתחיל שוב.',
    'en': 'May it be accepted with favour. The marks were cleared, so you can begin again.',
    'ru': 'Да будет принято благосклонно. Отметки сброшены, можно начать снова.',
    'fr': 'Qu\'ils soient agréés. Les marques ont été effacées, vous pouvez recommencer.',
  },
  'resume_from': {
    'he': 'עצרת ב{section} · המשך',
    'en': 'You stopped at {section} · continue',
    'ru': 'Вы остановились: {section} · продолжить',
    'fr': 'Arrêté à {section} · continuer',
  },
  'resume_reading': {
    'he': 'המשך מהמקום שבו עצרת',
    'en': 'Continue where you stopped',
    'ru': 'Продолжить с места остановки',
    'fr': 'Reprendre où vous vous êtes arrêté',
  },
  'theme_light': {
    'he': 'רקע לבן',
    'en': 'Light',
    'ru': 'Светлая тема',
    'fr': 'Clair',
  },
  'theme_dark': {
    'he': 'מצב לילה',
    'en': 'Dark',
    'ru': 'Тёмная тема',
    'fr': 'Sombre',
  },
  'theme_system': {
    'he': 'לפי הגדרת המכשיר',
    'en': 'Same as the device',
    'ru': 'Как на устройстве',
    'fr': 'Comme l\'appareil',
  },
  'borei_nefashot': {
    'he': 'בורא נפשות',
    'en': 'Borei Nefashot',
    'ru': 'Борэ нефашот',
    'fr': 'Boré Nefachot',
  },
  'borei_nefashot_sub': {
    'he': 'אחרי שאר מאכלים ומשקאות',
    'en': 'After other food and drink',
    'ru': 'После прочей еды и питья',
    'fr': 'Après les autres aliments et boissons',
  },
  'keep_screen_on': {
    'he': 'המסך נשאר דולק כשהאפליקציה פתוחה',
    'en': 'Keep the screen on while the app is open',
    'ru': 'Не выключать экран, пока приложение открыто',
    'fr': 'Garder l\'écran allumé quand l\'application est ouverte',
  },
  'auto_scroll': {
    'he': 'גלילה אוטומטית',
    'en': 'Automatic scrolling',
    'ru': 'Автопрокрутка',
    'fr': 'Défilement automatique',
  },
  'auto_scroll_sub': {
    'he': 'כפתור הפעלה בתחתית התפילה. נגיעה בטקסט עוצרת.',
    'en': 'Adds a play button under the prayer. Touch the text to stop.',
    'ru': 'Кнопка запуска под молитвой. Касание текста останавливает.',
    'fr': 'Ajoute un bouton sous la prière. Touchez le texte pour arrêter.',
  },
  'auto_scroll_start': {
    'he': 'הפעלת גלילה',
    'en': 'Start scrolling',
    'ru': 'Начать прокрутку',
    'fr': 'Lancer le défilement',
  },
  'auto_scroll_stop': {
    'he': 'עצירת גלילה',
    'en': 'Stop scrolling',
    'ru': 'Остановить прокрутку',
    'fr': 'Arrêter le défilement',
  },
  'auto_scroll_slower': {
    'he': 'לאט יותר',
    'en': 'Slower',
    'ru': 'Медленнее',
    'fr': 'Plus lentement',
  },
  'auto_scroll_faster': {
    'he': 'מהר יותר',
    'en': 'Faster',
    'ru': 'Быстрее',
    'fr': 'Plus vite',
  },
  'reminders': {
    'he': 'תזכורות',
    'en': 'Reminders',
    'ru': 'Напоминания',
    'fr': 'Rappels',
  },
  'reminders_sub': {
    'he': 'ק״ש, מנחה, נרות, עומר וברכת הלבנה',
    'en': 'Shema, Mincha, candles, Omer and Kiddush Levana',
    'ru': 'Шма, Минха, свечи, Омер и Кидуш Левана',
    'fr': 'Chéma, Min\'ha, bougies, Omer et Kiddouch Levana',
  },
  'reminders_note': {
    'he': 'התזכורות לא נשלחות בשבת וביום טוב, והן פועלות גם בלי אינטרנט. כדאי לפתוח את האפליקציה פעם בשבוע־שבועיים, כדי שהזמנים ימשיכו להתעדכן.',
    'en': 'Reminders are never sent on Shabbat or Yom Tov, and work without internet. Open the app every week or two so the times stay up to date.',
    'ru': 'Напоминания не приходят в Шабат и Йом Тов и работают без интернета. Открывайте приложение раз в одну-две недели, чтобы времена обновлялись.',
    'fr': 'Les rappels ne sont jamais envoyés le Chabbat ni à Yom Tov, et fonctionnent sans internet. Ouvrez l\'application toutes les une à deux semaines pour garder les horaires à jour.',
  },
  'reminders_blocked': {
    'he': 'ההתראות חסומות. אפשר לאשר אותן בהגדרות המכשיר.',
    'en': 'Notifications are blocked. You can allow them in the device settings.',
    'ru': 'Уведомления заблокированы. Их можно разрешить в настройках устройства.',
    'fr': 'Les notifications sont bloquées. Vous pouvez les autoriser dans les réglages de l\'appareil.',
  },
  'reminder_lead': {
    'he': 'כמה זמן לפני',
    'en': 'How long before',
    'ru': 'За сколько времени',
    'fr': 'Combien de temps avant',
  },
  'reminder_minutes': {
    'he': '{count} דק׳',
    'en': '{count} min',
    'ru': '{count} мин',
    'fr': '{count} min',
  },
  'reminder_sofZmanShma': {
    'he': 'סוף זמן קריאת שמע',
    'en': 'Latest time for Shema',
    'ru': 'Последнее время Шма',
    'fr': 'Heure limite du Chéma',
  },
  'reminder_sofZmanShma_sub': {
    'he': 'לפי הגר״א',
    'en': 'According to the Gra',
    'ru': 'По мнению Гра',
    'fr': 'Selon le Gra',
  },
  'reminder_sofZmanShma_text': {
    'he': 'היום עד {time} (גר״א)',
    'en': 'Today until {time} (Gra)',
    'ru': 'Сегодня до {time} (Гра)',
    'fr': 'Aujourd\'hui jusqu\'à {time} (Gra)',
  },
  'reminder_mincha': {
    'he': 'תפילת מנחה',
    'en': 'Mincha',
    'ru': 'Минха',
    'fr': 'Min\'ha',
  },
  'reminder_mincha_sub': {
    'he': 'לפני השקיעה, ובערב שבת לפני הדלקת נרות',
    'en': 'Before sunset; before candle lighting on Friday',
    'ru': 'До заката; в канун Шабата до зажигания свечей',
    'fr': 'Avant le coucher du soleil ; le vendredi, avant l\'allumage',
  },
  'reminder_mincha_text': {
    'he': 'שקיעת החמה ב־{time}',
    'en': 'Sunset is at {time}',
    'ru': 'Закат в {time}',
    'fr': 'Coucher du soleil à {time}',
  },
  'reminder_candleLighting': {
    'he': 'הדלקת נרות',
    'en': 'Candle lighting',
    'ru': 'Зажигание свечей',
    'fr': 'Allumage des bougies',
  },
  'reminder_candleLighting_sub': {
    'he': 'ערב שבת וערב יום טוב',
    'en': 'Before Shabbat and Yom Tov',
    'ru': 'Накануне Шабата и Йом Това',
    'fr': 'Veille de Chabbat et de Yom Tov',
  },
  'reminder_candleLighting_text': {
    'he': 'הדלקת נרות ב־{time}',
    'en': 'Candle lighting is at {time}',
    'ru': 'Зажигание свечей в {time}',
    'fr': 'Allumage des bougies à {time}',
  },
  'reminder_sefiratHaomer': {
    'he': 'ספירת העומר',
    'en': 'Sefirat HaOmer',
    'ru': 'Счёт Омера',
    'fr': 'Compte de l\'Omer',
  },
  'reminder_sefiratHaomer_sub': {
    'he': 'בצאת הכוכבים, ובערב שבת לפני כניסתה',
    'en': 'At nightfall; before Shabbat on Friday',
    'ru': 'С выходом звёзд; в канун Шабата заранее',
    'fr': 'À la tombée de la nuit ; le vendredi, avant Chabbat',
  },
  'reminder_sefiratHaomer_text': {
    'he': 'הגיע הזמן לספור',
    'en': 'It is time to count',
    'ru': 'Пора считать',
    'fr': 'Il est temps de compter',
  },
  'reminder_sefiratHaomer_text_special': {
    'he': 'לזכור לספור הלילה, אחרי צאת הכוכבים',
    'en': 'Remember to count tonight, after nightfall',
    'ru': 'Не забудьте посчитать сегодня после выхода звёзд',
    'fr': 'N\'oubliez pas de compter ce soir, après la tombée de la nuit',
  },
  'reminder_kiddushLevana': {
    'he': 'ברכת הלבנה',
    'en': 'Kiddush Levana',
    'ru': 'Кидуш Левана',
    'fr': 'Kiddouch Levana',
  },
  'reminder_kiddushLevana_sub': {
    'he': 'בלילה המתאים, ושוב בלילה האחרון',
    'en': 'On the best night, and again on the last',
    'ru': 'В подходящую ночь и ещё раз в последнюю',
    'fr': 'La nuit propice, puis la dernière nuit',
  },
  'reminder_kiddushLevana_text': {
    'he': 'הלילה אפשר לברך, אם הלבנה נראית',
    'en': 'You can say it tonight, if the moon is visible',
    'ru': 'Можно произнести сегодня, если видна луна',
    'fr': 'Possible ce soir, si la lune est visible',
  },
  'reminder_kiddushLevana_text_special': {
    'he': 'הלילה הוא הלילה האחרון החודש',
    'en': 'Tonight is the last night this month',
    'ru': 'Сегодня последняя ночь в этом месяце',
    'fr': 'C\'est la dernière nuit ce mois-ci',
  },
  'text_credits': {
    'he': 'חלק מהתפילות והברכות מבוססות על סידור מצודה (1981), CC BY, ועל סידורים נוספים מאתר ספריא. התפילות לפני ואחרי תהילים וסדר תיקון חצות (אשכנז וספרד) מבוססים על ויקיטקסט, CC BY-SA 4.0. הנוסח והניקוד נערכו.',
    'en': 'Some prayers and blessings are based on the Metsudah Siddur (1981), CC BY, and other siddurim from Sefaria. The prayers before and after Tehillim and the order of Tikkun Chatzot (Ashkenaz and Sfard) are based on Hebrew Wikisource, CC BY-SA 4.0. Texts and vowels were edited.',
    'ru': 'Часть молитв и благословений основана на сидуре Metsudah (1981), CC BY, и других сидурах с сайта Sefaria. Молитвы до и после Теилим и порядок Тикун хацот (Ашкеназ и Сфарад) — на Викитеке, CC BY-SA 4.0. Тексты и огласовки отредактированы.',
    'fr': 'Certaines prières et bénédictions sont tirées du Metsudah Siddur (1981), CC BY, et d\'autres siddourim de Sefaria. Les prières avant et après les Tehilim et l\'ordre du Tikoun Hatsot (Ashkénaze et Sfard) viennent de Wikisource en hébreu, CC BY-SA 4.0. Textes et voyelles édités.',
  },
  'section_reading': {
    'he': 'קריאה',
    'en': 'Reading',
    'ru': 'Чтение',
    'fr': 'Lecture',
  },
  'tikkun_chatzot': {
    'he': 'תיקון חצות',
    'en': 'Tikkun Chatzot',
    'ru': 'Тикун хацот',
    'fr': 'Tikoun Hatsot',
  },
  'tikkun_chatzot_sub': {
    'he': 'מחצות הלילה עד עלות השחר',
    'en': 'From midnight until dawn',
    'ru': 'С полуночи до рассвета',
    'fr': 'De minuit à l\'aube',
  },
  'section_shabbat_times': {
    'he': 'זמני שבת וחג',
    'en': 'Shabbat and Yom Tov times',
    'ru': 'Время Шаббата и праздников',
    'fr': 'Horaires de Chabbat et fêtes',
  },
  'candles_by_place': {
    'he': '20 דקות לפני השקיעה, ובירושלים 40',
    'en': '20 minutes before sunset, 40 in Jerusalem',
    'ru': '20 минут до заката, в Иерусалиме 40',
    'fr': '20 minutes avant le coucher du soleil, 40 à Jérusalem',
  },
  'candles_minutes': {
    'he': '{count} דקות לפני השקיעה',
    'en': '{count} minutes before sunset',
    'ru': '{count} минут до заката',
    'fr': '{count} minutes avant le coucher du soleil',
  },
  'havdalah_time': {
    'he': 'צאת השבת והבדלה',
    'en': 'End of Shabbat and Havdalah',
    'ru': 'Исход Шаббата и Авдала',
    'fr': 'Sortie de Chabbat et Havdala',
  },
  'havdalah_stars': {
    'he': 'צאת הכוכבים לחומרא (8.5 מעלות)',
    'en': 'Stricter nightfall (8.5 degrees)',
    'ru': 'Выход звёзд, строгое мнение (8,5°)',
    'fr': 'Sortie des étoiles, avis strict (8,5°)',
  },
  'havdalah_minutes': {
    'he': '{count} דקות אחרי השקיעה',
    'en': '{count} minutes after sunset',
    'ru': '{count} минут после заката',
    'fr': '{count} minutes après le coucher du soleil',
  },
  'havdalah_rabbeinu_tam': {
    'he': '72 דקות אחרי השקיעה (רבנו תם)',
    'en': '72 minutes after sunset (Rabbeinu Tam)',
    'ru': '72 минуты после заката (Рабейну Там)',
    'fr': '72 minutes après le coucher du soleil (Rabbénou Tam)',
  },
  'sick_prayer': {
    'he': 'תפילה לחולים',
    'en': 'Prayer for the sick',
    'ru': 'Молитва за больных',
    'fr': 'Prière pour les malades',
  },
  'sick_prayer_sub': {
    'he': 'שמות החולים בברכת רפאנו',
    'en': 'Names said in the blessing of healing',
    'ru': 'Имена в благословении об исцелении',
    'fr': 'Noms dits dans la bénédiction de la guérison',
  },
  'sick_prayer_on': {
    'he': 'להוסיף את השמות בברכת רפאנו',
    'en': 'Add the names to the blessing of healing',
    'ru': 'Добавлять имена в благословение об исцелении',
    'fr': 'Ajouter les noms à la bénédiction de la guérison',
  },
  'sick_prayer_on_sub': {
    'he': 'בתפילת הלחש בלבד, לא בחזרת הש״ץ',
    'en': 'In the silent prayer only, not in the reader\'s repetition',
    'ru': 'Только в тихой молитве, не в повторении хазана',
    'fr': 'Dans la prière silencieuse seulement, pas dans la répétition',
  },
  'sick_prayer_self': {
    'he': 'להוסיף תפילה לרפואתי',
    'en': 'Add a prayer for my own recovery',
    'ru': 'Добавить молитву о моём выздоровлении',
    'fr': 'Ajouter une prière pour ma guérison',
  },
  'sick_prayer_self_sub': {
    'he': 'נוסח עדות המזרח',
    'en': 'Edot HaMizrach text',
    'ru': 'Текст Эдот а-Мизрах',
    'fr': 'Texte Edot Hamizrah',
  },
  'sick_prayer_add': {
    'he': 'הוספת חולה',
    'en': 'Add a name',
    'ru': 'Добавить имя',
    'fr': 'Ajouter un nom',
  },
  'sick_prayer_names': {
    'he': 'שמות החולים',
    'en': 'Names',
    'ru': 'Имена',
    'fr': 'Noms',
  },
};

/// Resolves framework-UI strings for the active interface language.
/// Falls back to Hebrew, then to the raw key, so a missing translation can
/// never crash or render blank.
class AppStrings {
  const AppStrings(this.language);

  final AppLanguage language;

  String t(String key) {
    final entry = _table[key];
    if (entry == null) return key;
    return entry[language.code] ?? entry['he'] ?? key;
  }
}

/// Current interface language, derived from the persisted [appLanguageProvider].
final appLanguageEnumProvider = Provider<AppLanguage>(
  (ref) => AppLanguage.fromCode(ref.watch(appLanguageProvider)),
);

/// Framework-UI string resolver bound to the active language.
final appStringsProvider = Provider<AppStrings>(
  (ref) => AppStrings(ref.watch(appLanguageEnumProvider)),
);

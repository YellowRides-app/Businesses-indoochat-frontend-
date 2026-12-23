import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

/// A language the app's own menus and buttons can be shown in.
/// (The languages customer messages are translated to are in data/models/languages.dart.)
class AppLanguage {
  const AppLanguage(this.code, this.native, this.name, this.flag, {this.rtl = false, this.file});
  final String code;
  final String native;
  final String name;
  final String flag;
  final bool rtl;

  /// Name of the file in assets/l10n, when it is not [code].
  final String? file;

  Locale get locale {
    final parts = code.split('-');
    if (parts.length == 1) return Locale(code);
    return parts[1].length == 4 ? Locale.fromSubtags(languageCode: parts[0], scriptCode: parts[1]) : Locale(parts[0], parts[1]);
  }

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    return name.toLowerCase().contains(q) || native.toLowerCase().contains(q) || code.toLowerCase() == q;
  }
}

/// Same languages and order as IndooChat's App Language page.
const appLanguages = [
  // Indian languages.
  AppLanguage('hi', 'हिन्दी', 'Hindi', '🇮🇳'),
  AppLanguage('bn', 'বাংলা', 'Bengali', '🇮🇳'),
  AppLanguage('pa', 'ਪੰਜਾਬੀ', 'Punjabi', '🇮🇳'),
  AppLanguage('gu', 'ગુજરાતી', 'Gujarati', '🇮🇳'),
  AppLanguage('mr', 'मराठी', 'Marathi', '🇮🇳'),
  AppLanguage('ta', 'தமிழ்', 'Tamil', '🇮🇳'),
  AppLanguage('te', 'తెలుగు', 'Telugu', '🇮🇳'),
  AppLanguage('kn', 'ಕನ್ನಡ', 'Kannada', '🇮🇳'),
  AppLanguage('ml', 'മലയാളം', 'Malayalam', '🇮🇳'),
  AppLanguage('or', 'ଓଡ଼ିଆ', 'Odia', '🇮🇳'),
  AppLanguage('as', 'অসমীয়া', 'Assamese', '🇮🇳'),
  // Global languages.
  AppLanguage('en', 'English', 'English', '🇺🇸'),
  AppLanguage('es', 'Español', 'Spanish', '🇪🇸'),
  AppLanguage('pt-BR', 'Português (Brasil)', 'Portuguese (Brazil)', '🇧🇷', file: 'pt'),
  AppLanguage('pt-PT', 'Português (Portugal)', 'Portuguese (Portugal)', '🇵🇹', file: 'pt'),
  AppLanguage('fr', 'Français', 'French', '🇫🇷'),
  AppLanguage('de', 'Deutsch', 'German', '🇩🇪'),
  AppLanguage('it', 'Italiano', 'Italian', '🇮🇹'),
  AppLanguage('nl', 'Nederlands', 'Dutch', '🇳🇱'),
  AppLanguage('tr', 'Türkçe', 'Turkish', '🇹🇷'),
  AppLanguage('ru', 'Русский', 'Russian', '🇷🇺'),
  AppLanguage('ar', 'العربية', 'Arabic', '🇸🇦', rtl: true),
  AppLanguage('id', 'Bahasa Indonesia', 'Indonesian', '🇮🇩'),
  // Asian languages.
  AppLanguage('ur', 'اردو', 'Urdu', '🇵🇰', rtl: true),
  AppLanguage('th', 'ภาษาไทย', 'Thai', '🇹🇭'),
  AppLanguage('vi', 'Tiếng Việt', 'Vietnamese', '🇻🇳'),
  AppLanguage('ms', 'Bahasa Melayu', 'Malay', '🇲🇾'),
  AppLanguage('fil', 'Filipino (Tagalog)', 'Filipino', '🇵🇭'),
  AppLanguage('zh-Hans', '中文 (简体)', 'Chinese Simplified', '🇨🇳'),
  AppLanguage('zh-Hant', '中文 (繁體)', 'Chinese Traditional', '🇹🇼'),
  AppLanguage('ja', '日本語', 'Japanese', '🇯🇵'),
  AppLanguage('ko', '한국어', 'Korean', '🇰🇷'),
  // African languages.
  AppLanguage('sw', 'Kiswahili', 'Swahili', '🇰🇪'),
  AppLanguage('af', 'Afrikaans', 'Afrikaans', '🇿🇦'),
  AppLanguage('zu', 'Zulu', 'Zulu', '🇿🇦'),
  // Other regional languages.
  AppLanguage('pl', 'Polski', 'Polish', '🇵🇱'),
  AppLanguage('ro', 'Română', 'Romanian', '🇷🇴'),
  AppLanguage('cs', 'Čeština', 'Czech', '🇨🇿'),
  AppLanguage('hu', 'Magyar', 'Hungarian', '🇭🇺'),
  AppLanguage('el', 'Ελληνικά', 'Greek', '🇬🇷'),
  AppLanguage('he', 'עברית', 'Hebrew', '🇮🇱', rtl: true),
  AppLanguage('uk', 'Українська', 'Ukrainian', '🇺🇦'),
];

final _english = appLanguages.firstWhere((l) => l.code == 'en');

/// Settings → App Language. The words are in assets/l10n/<code>.json: English text → translation.
/// Text without a translation stays in English.
class AppLocale extends ChangeNotifier {
  AppLocale._();
  static final instance = AppLocale._();

  AppLanguage get language => _language;
  AppLanguage _language = _english;
  Map<String, String> _words = const {};

  /// The language chosen earlier, otherwise the phone's language when the app has it.
  Future<void> load(Locale phone) async {
    String? saved;
    try {
      final f = await _file();
      if (await f.exists()) saved = (await f.readAsString()).trim();
    } catch (_) {
      // Unreadable: as if nothing was chosen.
    }
    await _use(appLanguages.where((l) => l.code == saved).firstOrNull ?? _forPhone(phone));
  }

  static AppLanguage _forPhone(Locale phone) {
    final same = appLanguages.where((l) => l.locale.languageCode == phone.languageCode).toList();
    if (same.isEmpty) return _english;
    bool exact(AppLanguage l) =>
        l.locale.countryCode == phone.countryCode && l.locale.scriptCode == phone.scriptCode ||
        phone.scriptCode == null && l.code == 'zh-Hant' && const {'TW', 'HK', 'MO'}.contains(phone.countryCode) ||
        phone.scriptCode != null && l.locale.scriptCode == phone.scriptCode;
    return same.where(exact).firstOrNull ?? same.first;
  }

  Future<void> choose(AppLanguage l) async {
    await _use(l);
    try {
      await (await _file()).writeAsString(l.code);
    } catch (_) {
      // Not saved: the choice still holds until the app closes.
    }
  }

  int _asked = 0;

  Future<void> _use(AppLanguage l) async {
    final asked = ++_asked;
    var words = const <String, String>{};
    if (l.code != 'en') {
      try {
        words = (jsonDecode(await rootBundle.loadString('assets/l10n/${l.file ?? l.code}.json')) as Map).cast<String, String>();
      } catch (_) {
        // No file for this language: English.
      }
    }
    if (asked != _asked) return; // another language was tapped meanwhile
    _words = words;
    _language = l;
    notifyListeners();
  }

  static Future<File> _file() async => File('${(await getApplicationDocumentsDirectory()).path}/app_language');
}

bool _keepEnglish = false;
final _slot = RegExp(r'\{(\d)\}');

/// The ticks and spaces around a line, and its words.
final _line = RegExp(r'^([✓ ]*)(\S.*?)( *)$', multiLine: true);

/// [english] in the app's language. `{0}`, `{1}`… are replaced with [args], so a translation can put them
/// where its grammar needs them. Call it while building, not in a `const` or `static final`, or the text
/// will not follow a change of language.
String tr(String english, [List<Object?> args = const []]) {
  final found = _keepEnglish ? null : AppLocale.instance._words[english];
  final rtl = found != null && AppLocale.instance.language.rtl;
  var s = found ?? english;
  if (args.isNotEmpty) {
    s = s.replaceAllMapped(_slot, (m) {
      final i = int.parse(m[1]!);
      if (i >= args.length) return m[0]!;
      return rtl ? ownDirection('${args[i]}') : '${args[i]}';
    });
  }
  // The layout stays left to right; the words of an Urdu, Arabic or Hebrew sentence still read right to left.
  return rtl ? s.replaceAllMapped(_line, (m) => '${m[1]}\u2067${m[2]}\u2069${m[3]}') : s;
}

final _joined = RegExp(r'[\u0590-\u1CFF]');

/// Letter spacing for small capital headings. Hindi, Tamil, Urdu, Thai… letters belong together, so they get none.
double capsSpacing(String text, double spacing) => _joined.hasMatch(text) ? 0 : spacing;

/// [s] keeps its own word order when it stands inside other text, in Urdu, Arabic and Hebrew.
String ownDirection(String s) => AppLocale.instance.language.rtl ? '\u2068$s\u2069' : s;

final _firstLetter = RegExp(r'([\u0590-\u08FF\uFB1D-\uFDFF\uFE70-\uFEFC])|[A-Za-z\u00C0-\u058F\u0900-\u1FFF\u3040-\uD7FF]');

/// The direction a message is written in, whatever language the app is in. Null when it has no letters.
TextDirection? directionOf(String message) {
  final m = _firstLetter.firstMatch(message);
  return m == null ? null : (m[1] != null ? TextDirection.rtl : TextDirection.ltr);
}

/// Icons, logo and buttons stay in the same place in every language: only the words change.
Widget sameLayout(BuildContext context, Widget? child) => Directionality(textDirection: TextDirection.ltr, child: child!);

/// For text that is sent to customers: they do not read the language this phone's menus are in.
String forCustomer(String Function() text) {
  final before = _keepEnglish;
  _keepEnglish = true;
  try {
    return text();
  } finally {
    _keepEnglish = before;
  }
}

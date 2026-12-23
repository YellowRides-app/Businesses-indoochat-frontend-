import '../core/l10n/app_language.dart';
import 'models/languages.dart';

/// Who translated a text.
enum TranslatedBy { phone, server }

/// A translated customer message.
class Translation {
  const Translation({required this.text, required this.language, required this.from, required this.by});
  final String text;

  /// Name of the language it was written in, null when unknown.
  final String? language;

  /// The same as shown to the user ("Urdu", "Hinglish").
  final String from;
  final TranslatedBy by;
}

enum TranslationStatus {
  working,

  /// No answer (no internet, server down): worth another try.
  failed,

  /// The translation service does not know this language pair.
  unsupported,
}

enum TranslationRoute {
  /// Already in the reader's language, or nothing to translate (only emoji or numbers).
  none,

  /// Both languages are on the phone.
  onPhone,

  /// Can be done on the phone once [TranslationPlan.missing] are downloaded.
  needsDownload,

  /// Only the server can do it, which needs Smart Mode or the user's yes for this message.
  onlineOnly,
}

/// How a text can be translated, decided before any of it leaves the phone.
class TranslationPlan {
  const TranslationPlan(this.route, {this.from, this.fromLabel = 'Unknown', this.missing = const [], this.prefersServer = false, this.reason = ''});
  final TranslationRoute route;

  /// Language name, null when it could not be told.
  final String? from;
  final String fromLabel;

  /// Names of the languages to download first.
  final List<String> missing;

  /// Indian languages come out better from IndooChat's server than from the phone.
  final bool prefersServer;

  /// Why the phone cannot do it.
  final String reason;
}

/// Picks the route for [text] into the language [to].
TranslationPlan planTranslation(String text, String to, {String? from, required bool Function(String name) onPhone}) {
  if (!_letters.hasMatch(text)) return const TranslationPlan(TranslationRoute.none);
  final name = from ?? detectLanguage(text);
  if (name == null) {
    return const TranslationPlan(TranslationRoute.onlineOnly, reason: "The phone couldn't tell which language this message is in.");
  }
  final source = languageNamed(name);
  final target = languageNamed(to);
  final roman = _isLatin(text) && !_isLatin(source?.native ?? '');
  final label = !roman
      ? name
      : name == 'Hindi'
      ? 'Hinglish'
      : '$name (typed in English letters)';
  if (name == to && !roman) return TranslationPlan(TranslationRoute.none, from: name, fromLabel: label);
  if (roman) {
    return TranslationPlan(
      TranslationRoute.onlineOnly,
      from: name,
      fromLabel: label,
      reason: "This message is typed in Roman letters, which can't be translated on the phone.",
    );
  }
  if (!(source?.offline ?? false) || !(target?.offline ?? false)) {
    return TranslationPlan(
      TranslationRoute.onlineOnly,
      from: name,
      fromLabel: label,
      reason: tr("{0} to {1} can't be translated on the phone yet.", [tr(name), tr(to)]),
    );
  }
  // On the phone everything goes through English, so that pack is needed too.
  final missing = [
    for (final l in {name, to, 'English'})
      if (!onPhone(l)) l,
  ];
  return TranslationPlan(
    missing.isEmpty ? TranslationRoute.onPhone : TranslationRoute.needsDownload,
    from: name,
    fromLabel: label,
    missing: missing,
    prefersServer: _indian.contains(source!.code) || _indian.contains(target!.code),
  );
}

/// The language of [text] from its letters: enough to choose a route. The translation service
/// (or the phone's language detector) gives the exact answer once it is connected.
String? detectLanguage(String text) {
  String? best;
  var most = 0;
  for (final e in _scripts.entries) {
    final n = e.value.allMatches(text).length;
    if (n > most) {
      most = n;
      best = e.key;
    }
  }
  final latin = _latin.allMatches(text).length;
  if (best != null && most * 2 >= latin) {
    if (best == 'Chinese (Simplified)' && _kana.hasMatch(text)) return 'Japanese';
    if (best == 'Arabic' && _urduLetters.hasMatch(text)) return 'Urdu';
    return best;
  }
  if (latin == 0) return null;
  final words = text.toLowerCase().split(RegExp('[^a-z]+'));
  if (words.where(_hinglish.contains).length >= 2) return 'Hindi';
  return _otherLatin.hasMatch(text) ? null : 'English';
}

bool _isLatin(String s) => !_nonLatin.hasMatch(s);

final _letters = RegExp(r'\p{L}', unicode: true);
final _latin = RegExp('[A-Za-z]');
final _nonLatin = RegExp(r'(?!\p{Script=Latin})\p{L}', unicode: true);
final _otherLatin = RegExp('[ÀÂÃÄÅÆÇÈÊËÌÎÏÐÑÒÔÕÖØÙÛÜÝÞßàâãäåæçèêëìîïðñòôõöøùûüýþÿĀ-ſ¿¡]');
final _kana = RegExp('[\u3040-\u30FF]');
final _urduLetters = RegExp('[ٹڈڑںےہھگچپکی]');

final _scripts = <String, RegExp>{
  'Hindi': RegExp('[\u0900-\u097F]'),
  'Bengali': RegExp('[\u0980-\u09FF]'),
  'Punjabi': RegExp('[\u0A00-\u0A7F]'),
  'Gujarati': RegExp('[\u0A80-\u0AFF]'),
  'Odia': RegExp('[\u0B00-\u0B7F]'),
  'Tamil': RegExp('[\u0B80-\u0BFF]'),
  'Telugu': RegExp('[\u0C00-\u0C7F]'),
  'Kannada': RegExp('[\u0C80-\u0CFF]'),
  'Malayalam': RegExp('[\u0D00-\u0D7F]'),
  'Arabic': RegExp('[\u0600-\u06FF]'),
  'Hebrew': RegExp('[\u0590-\u05FF]'),
  'Greek': RegExp('[\u0370-\u03FF]'),
  'Russian': RegExp('[\u0400-\u04FF]'),
  'Thai': RegExp('[\u0E00-\u0E7F]'),
  'Korean': RegExp('[\uAC00-\uD7AF]'),
  'Chinese (Simplified)': RegExp('[\u3040-\u30FF\u4E00-\u9FFF]'),
};

const _hinglish = {
  'hai', 'hain', 'kya', 'nahi', 'nahin', 'aap', 'mujhe', 'mera', 'meri', 'chahiye', 'kitna', 'kitne', 'kitni', 'kab', 'kahan', 'kaise', //
  'bhai',
  'bhaiya',
  'didi',
  'haan',
  'karo',
  'kar',
  'karna',
  'milega',
  'mein',
  'ke',
  'ka',
  'ki',
  'ko',
  'se',
  'aur',
  'yeh',
  'ye',
  'wala',
  'kal',
  'tak',
  'bhejo',
  'dena',
};

const _indian = {
  'as', 'bn', 'brx', 'doi', 'gom', 'gu', 'hi', 'kn', 'kok', 'ks', 'mai', 'ml', 'mni', 'mr', 'ne', 'or', 'pa', 'sa', 'sat', 'sd', 'ta', 'te', 'ur', //
};

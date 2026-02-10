import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';

class VerseService {
  static const String _keyIndex = 'current_verse_index';
  static const String _keyTime = 'last_verse_update';

  // Centralized list of Verses
  static final List<Map<String, String>> verses = [
    {
      "text": "Todo lo puedo en Cristo que me fortalece.",
      "ref": "Filipenses 4:13"
    },
    {"text": "Jehová es mi pastor; nada me faltará.", "ref": "Salmos 23:1"},
    {
      "text": "En el principio creó Dios los cielos y la tierra.",
      "ref": "Génesis 1:1"
    },
    {"text": "El amor es sufrido, es benigno.", "ref": "1 Corintios 13:4"},
    {
      "text": "Porque yo sé los pensamientos que tengo acerca de vosotros.",
      "ref": "Jeremías 29:11"
    },
    {
      "text": "Confía en el Señor con todo tu corazón.",
      "ref": "Proverbios 3:5"
    },
    {
      "text": "Mas buscad primeramente el reino de Dios y su justicia.",
      "ref": "Mateo 6:33"
    },
    {
      "text": "El Señor es mi luz y mi salvación; ¿de quién temeré?",
      "ref": "Salmos 27:1"
    },
    {"text": "Porque de tal manera amó Dios al mundo.", "ref": "Juan 3:16"},
    {
      "text": "Esforzaos y cobrad ánimo; no temáis.",
      "ref": "Deuteronomio 31:6"
    },
  ];

  /// Get the current verse, updating if 30 mins have passed.
  static Future<Map<String, String>> getCurrentVerse() async {
    final prefs = await SharedPreferences.getInstance();
    final lastTimeMillis = prefs.getInt(_keyTime) ?? 0;
    final currentTimeMillis = DateTime.now().millisecondsSinceEpoch;
    final diff = currentTimeMillis - lastTimeMillis;

    // 30 minutes in milliseconds = 30 * 60 * 1000 = 1,800,000
    // If > 30 mins, pick NEW random verse
    if (diff > 1800000 || !prefs.containsKey(_keyIndex)) {
      final newIndex = Random().nextInt(verses.length);
      await prefs.setInt(_keyIndex, newIndex);
      await prefs.setInt(_keyTime, currentTimeMillis);
      return verses[newIndex];
    } else {
      // Return saved verse
      final index = prefs.getInt(_keyIndex) ?? 0;
      // Safety check for index bounds
      if (index >= 0 && index < verses.length) {
        return verses[index];
      } else {
        return verses[0];
      }
    }
  }
}

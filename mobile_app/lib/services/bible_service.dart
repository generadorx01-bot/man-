import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;

class BibleService {
  // Cache
  List<Map<String, dynamic>>? _cachedBooksList;
  Map<String, dynamic>? _fullBibleMap;

  Future<void> _loadBibleData() async {
    if (_fullBibleMap != null) return;
    try {
      final jsonString = await rootBundle.loadString('assets/rvr1960.json');
      _fullBibleMap = jsonDecode(jsonString);

      // Parse books list for UI
      if (_fullBibleMap != null) {
        _cachedBooksList = [];
        int index = 0;
        _fullBibleMap!.forEach((bookName, chaptersMap) {
          if (chaptersMap is! Map) {
            print(
                "WARNING: Skipped invalid book entry: $bookName -> $chaptersMap");
            return;
          }
          _cachedBooksList!.add({
            'id': index++,
            'name': bookName,
            'chapters': (chaptersMap).length,
          });
        });
      }
    } catch (e) {
      print("Error loading bible asset: $e");
    }
  }

  /// Fetch list of books
  Future<List<Map<String, dynamic>>> getBooks() async {
    await _loadBibleData();
    return _cachedBooksList ?? [];
  }

  /// Fetch a full chapter
  Future<List<Map<String, dynamic>>> getChapter(int bookId, int chapter) async {
    await _loadBibleData();
    if (_cachedBooksList == null || _fullBibleMap == null) return [];

    if (bookId < 0 || bookId >= _cachedBooksList!.length) return [];
    final bookName = _cachedBooksList![bookId]['name'];

    final bookData = _fullBibleMap![bookName];
    if (bookData == null) return [];

    final chapterData = bookData[chapter.toString()];
    if (chapterData == null) return [];

    final List<Map<String, dynamic>> verses = [];
    (chapterData as Map).forEach((verseNum, text) {
      verses.add({
        'verse': int.tryParse(verseNum.toString()) ?? 0,
        'text': text.toString(),
      });
    });

    verses.sort((a, b) => (a['verse'] as int).compareTo(b['verse'] as int));

    return verses;
  }

  /// Fetch verses with range
  Future<List<Map<String, dynamic>>> getVersesRange(
      int bookId, int chapter, String verseParams) async {
    final allVerses = await getChapter(bookId, chapter);
    if (allVerses.isEmpty) return [];

    try {
      int start, end;
      if (verseParams.contains('-')) {
        final parts = verseParams.split('-');
        start = int.parse(parts[0]);
        end = int.parse(parts[1]);
      } else {
        start = int.parse(verseParams);
        end = allVerses.last['verse'] as int; // Show from N to end of chapter
      }

      return allVerses.where((v) {
        final vNum = v['verse'] as int;
        return vNum >= start && vNum <= end;
      }).toList();
    } catch (e) {
      return allVerses; // Fallback to all
    }
  }
}

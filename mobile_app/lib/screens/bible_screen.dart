import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../services/bible_service.dart';
import '../services/auth_service.dart';
import '../widgets/flashy_icon.dart';

class BibleScreen extends StatefulWidget {
  const BibleScreen({super.key});

  @override
  State<BibleScreen> createState() => _BibleScreenState();
}

class _BibleScreenState extends State<BibleScreen> {
  final BibleService _bibleService = BibleService();
  final AuthService _authService = AuthService();

  // Data State
  List<Map<String, dynamic>> _books = [];
  Map<String, dynamic>? _selectedBook;
  int? _selectedChapter;
  String? _verseParams;
  List<Map<String, dynamic>> _verses = [];
  bool _isLoading = false;
  bool _showReader = false;
  String? _errorMessage;

  // Favorites
  List<Map<String, dynamic>> _favorites = [];
  String? _userId;
  bool _isFavorited = false;

  // Controllers
  final TextEditingController _verseController = TextEditingController();
  final TextEditingController _bookController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadBooks();
    _loadUserAndFavorites();
  }

  @override
  void dispose() {
    _verseController.dispose();
    _bookController.dispose();
    super.dispose();
  }

  /// Normalizes text for accent-insensitive comparison
  String _normalizeText(String input) {
    const withAccents = 'áàâãäéèêëíìîïóòôõöúùûüñç';
    const withoutAccents = 'aaaaaeeeeiiiiooooouuuunc';
    String result = input.toLowerCase();
    for (int i = 0; i < withAccents.length; i++) {
      result = result.replaceAll(withAccents[i], withoutAccents[i]);
    }
    return result;
  }

  Future<void> _loadBooks() async {
    setState(() => _isLoading = true);
    final books = await _bibleService.getBooks();
    setState(() {
      _books = books;
      _isLoading = false;
      if (books.isEmpty) {
        _errorMessage = "La Biblia no está disponible.";
      }
    });
  }

  // --- FAVORITES LOGIC (per-user) ---
  Future<void> _loadUserAndFavorites() async {
    final user = await _authService.getUserSession();
    if (user != null) {
      _userId = user['id']?.toString() ?? user['email']?.toString();
    }
    _userId ??= 'default';
    await _loadFavorites();
  }

  String get _favKey => 'bible_favs_$_userId';

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_favKey);
    if (raw != null) {
      setState(() {
        _favorites = List<Map<String, dynamic>>.from(
            jsonDecode(raw).map((e) => Map<String, dynamic>.from(e)));
      });
    }
  }

  Future<void> _saveFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_favKey, jsonEncode(_favorites));
  }

  void _toggleFavorite() {
    if (_selectedBook == null || _selectedChapter == null) return;

    final fav = {
      'bookName': _selectedBook!['name'],
      'bookId': _selectedBook!['id'],
      'chapter': _selectedChapter,
      'verseParams': _verseController.text.trim(),
    };

    setState(() {
      if (_isFavorited) {
        _favorites.removeWhere((f) =>
            f['bookId'] == fav['bookId'] &&
            f['chapter'] == fav['chapter'] &&
            f['verseParams'] == fav['verseParams']);
        _isFavorited = false;
      } else {
        _favorites.insert(0, fav);
        _isFavorited = true;
      }
    });
    _saveFavorites();
  }

  void _checkIfFavorited() {
    if (_selectedBook == null || _selectedChapter == null) {
      _isFavorited = false;
      return;
    }
    final vp = _verseController.text.trim();
    _isFavorited = _favorites.any((f) =>
        f['bookId'] == _selectedBook!['id'] &&
        f['chapter'] == _selectedChapter &&
        f['verseParams'] == vp);
  }

  void _loadFavorite(Map<String, dynamic> fav) {
    // Find the book in _books by bookId
    final book = _books.firstWhere(
      (b) => b['id'] == fav['bookId'],
      orElse: () => <String, dynamic>{},
    );
    if (book.isEmpty) return;

    setState(() {
      _selectedBook = book;
      _selectedChapter = fav['chapter'];
      _verseController.text = fav['verseParams'] ?? '';
      _bookController.text = book['name'];
    });
    _searchBible();
  }

  void _removeFavorite(int index) {
    setState(() {
      _favorites.removeAt(index);
    });
    _saveFavorites();
    _checkIfFavorited();
  }
  // --- END FAVORITES LOGIC ---

  Future<void> _searchBible() async {
    if (_selectedBook == null || _selectedChapter == null) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    List<Map<String, dynamic>> verses;
    final vParams = _verseController.text.trim();

    if (vParams.isNotEmpty) {
      verses = await _bibleService.getVersesRange(
        _selectedBook!['id'],
        _selectedChapter!,
        vParams,
      );
    } else {
      verses = await _bibleService.getChapter(
        _selectedBook!['id'],
        _selectedChapter!,
      );
    }

    _checkIfFavorited();

    setState(() {
      _verses = verses;
      _isLoading = false;
      _showReader = true;
      _verseParams = vParams;
      if (verses.isEmpty) {
        _errorMessage = "No se encontraron versículos.";
      }
    });
  }

  void _backToSearch() {
    // Preserve _selectedBook, _selectedChapter, and _bookController
    setState(() {
      _showReader = false;
      _verses = [];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        leading: _showReader
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _backToSearch,
              )
            : null,
        title: Text(
          "Santa Biblia RVR1960",
          style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: _showReader
            ? [
                GestureDetector(
                  onTap: _toggleFavorite,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _isFavorited ? Icons.favorite : Icons.favorite_border,
                          color:
                              _isFavorited ? Colors.redAccent : Colors.white54,
                          size: 24,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isFavorited ? 'Favorito' : 'Agregar a\nfavoritos',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ]
            : null,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.3),
            radius: 1.5,
            colors: [
              Color(0xFF1E293B),
              Color(0xFF0F172A),
              Color(0xFF020617),
            ],
          ),
        ),
        child: _showReader ? _buildReader() : _buildSearchForm(),
      ),
    );
  }

  Widget _buildSearchForm() {
    if (_isLoading && _books.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFFCD34D)),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildBibleHeader(),
          const SizedBox(height: 24),
          const SizedBox(height: 16),
          Text(
            "Buscar en la Biblia",
            textAlign: TextAlign.center,
            style: GoogleFonts.playfairDisplay(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Escribe el libro y selecciona el pasaje",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 32),

          // --- BOOK AUTOCOMPLETE ---
          _buildLabel("Libro"),
          const SizedBox(height: 8),
          LayoutBuilder(builder: (context, constraints) {
            return Autocomplete<Map<String, dynamic>>(
              initialValue: TextEditingValue(
                text: _selectedBook?['name'] ?? '',
              ),
              optionsBuilder: (TextEditingValue textEditingValue) {
                if (textEditingValue.text == '') {
                  return const Iterable<Map<String, dynamic>>.empty();
                }
                final searchNorm = _normalizeText(textEditingValue.text);
                return _books.where((Map<String, dynamic> option) {
                  final bookNorm = _normalizeText(option['name'].toString());
                  return bookNorm.contains(searchNorm);
                });
              },
              displayStringForOption: (Map<String, dynamic> option) =>
                  option['name'],
              onSelected: (Map<String, dynamic> selection) {
                setState(() {
                  _selectedBook = selection;
                  _selectedChapter = null;
                });
              },
              fieldViewBuilder: (context, textEditingController, focusNode,
                  onFieldSubmitted) {
                // Sync with our internal controller
                _bookController.text = textEditingController.text;
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white.withOpacity(0.2)),
                  ),
                  child: TextField(
                    controller: textEditingController,
                    focusNode: focusNode,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: "Escribe el nombre del libro (ej. Mateo)",
                      hintStyle: TextStyle(color: Colors.grey),
                      icon: Icon(Icons.search, color: Colors.grey),
                    ),
                  ),
                );
              },
              optionsViewBuilder: (context, onSelected, options) {
                return Align(
                  alignment: Alignment.topLeft,
                  child: Material(
                    elevation: 4,
                    color: const Color(0xFF1E293B),
                    child: SizedBox(
                      width: constraints.maxWidth,
                      height: 200,
                      child: ListView.builder(
                        padding: EdgeInsets.zero,
                        itemCount: options.length,
                        itemBuilder: (BuildContext context, int index) {
                          final Map<String, dynamic> option =
                              options.elementAt(index);
                          return ListTile(
                            title: Text(
                              option['name'],
                              style: const TextStyle(color: Colors.white),
                            ),
                            onTap: () => onSelected(option),
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
            );
          }),

          const SizedBox(height: 20),

          // --- CHAPTER & VERSE ---
          Row(
            children: [
              // Chapter
              Expanded(
                flex: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabel("Capítulo"),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.2)),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                          isExpanded: true,
                          dropdownColor: const Color(0xFF1E293B),
                          hint: const Text("Cap.",
                              style: TextStyle(color: Colors.grey)),
                          value: _selectedChapter,
                          items: _selectedBook == null
                              ? []
                              : List.generate(
                                  _selectedBook!['chapters'],
                                  (i) => DropdownMenuItem(
                                    value: i + 1,
                                    child: Text(
                                      "${i + 1}",
                                      style:
                                          const TextStyle(color: Colors.white),
                                    ),
                                  ),
                                ),
                          onChanged: (ch) {
                            setState(() {
                              _selectedChapter = ch;
                            });
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              // Verse Input
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildLabel("Versículo (ej: 7, 7-10)"),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.2)),
                      ),
                      child: TextField(
                        controller: _verseController,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          hintText: "Opcional (Todo)",
                          hintStyle: TextStyle(color: Colors.grey),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),

          // SEARCH BUTTON
          ElevatedButton(
            onPressed: (_selectedBook != null && _selectedChapter != null)
                ? _searchBible
                : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFCD34D),
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              disabledBackgroundColor: Colors.grey.shade800,
            ),
            child: _isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.black),
                  )
                : Text(
                    "BUSCAR",
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
          ),

          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 20.0),
              child: Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            ),

          // --- FAVORITES SECTION ---
          if (_favorites.isNotEmpty) ...[
            const SizedBox(height: 40),
            Row(
              children: [
                const Icon(Icons.bookmark, color: Color(0xFFFCD34D), size: 20),
                const SizedBox(width: 8),
                Text(
                  "Favoritos",
                  style: GoogleFonts.playfairDisplay(
                    color: const Color(0xFFFCD34D),
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...List.generate(_favorites.length, (index) {
              final fav = _favorites[index];
              final vp = fav['verseParams'] ?? '';
              final rangeText = vp.isNotEmpty ? ':$vp' : '';
              final label = "${fav['bookName']} ${fav['chapter']}$rangeText";
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.1)),
                ),
                child: ListTile(
                  leading: const Icon(Icons.menu_book,
                      color: Color(0xFFFCD34D), size: 24),
                  title: Text(
                    label,
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.close, color: Colors.red, size: 20),
                    onPressed: () => _removeFavorite(index),
                  ),
                  onTap: () => _loadFavorite(fav),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.inter(
        color: const Color(0xFFFCD34D),
        fontWeight: FontWeight.w600,
        fontSize: 14,
      ),
    );
  }

  Widget _buildReader() {
    final rangeText = _verseParams != null && _verseParams!.isNotEmpty
        ? ":$_verseParams"
        : "";
    final reference = "${_selectedBook!['name']} $_selectedChapter$rangeText";

    return Column(
      children: [
        // Reader Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: Colors.black.withOpacity(0.3),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: _backToSearch,
              ),
              Expanded(
                child: Text(
                  reference,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.playfairDisplay(
                    color: const Color(0xFFFCD34D),
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              GestureDetector(
                onTap: _toggleFavorite,
                child: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _isFavorited ? Icons.favorite : Icons.favorite_border,
                        color: _isFavorited ? Colors.redAccent : Colors.white54,
                        size: 24,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _isFavorited ? 'Favorito' : 'Agregar a\nfavoritos',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 9,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        // Verses
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            itemCount: _verses.length,
            itemBuilder: (context, index) {
              final verse = _verses[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12.0),
                child: RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: "${verse['verse']} ",
                        style: GoogleFonts.inter(
                          color: const Color(0xFFFCD34D),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      TextSpan(
                        text: verse['text'],
                        style: GoogleFonts.merriweather(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 18,
                          height: 1.7,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBibleHeader() {
    return Center(
      child: SizedBox(
        height: 130,
        width: 130,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // 1. Rotating Sunburst / Divine Rays (Restored)
            Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(
                  colors: [
                    const Color(0xFFFCD34D).withOpacity(0.0),
                    const Color(0xFFFCD34D).withOpacity(0.15),
                    const Color(0xFFFCD34D).withOpacity(0.0),
                    const Color(0xFFFCD34D).withOpacity(0.15),
                    const Color(0xFFFCD34D).withOpacity(0.0),
                    const Color(0xFFFCD34D).withOpacity(0.15),
                    const Color(0xFFFCD34D).withOpacity(0.0),
                  ],
                ),
              ),
            )
                .animate(onPlay: (controller) => controller.repeat())
                .rotate(duration: 8000.ms),

            // 2. Pulsing Glow Core
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFCD34D).withOpacity(0.4),
                    blurRadius: 20,
                    spreadRadius: 3,
                  )
                ],
              ),
            )
                .animate(
                    onPlay: (controller) => controller.repeat(reverse: true))
                .scale(
                    duration: 1500.ms,
                    begin: const Offset(0.9, 0.9),
                    end: const Offset(1.1, 1.1),
                    curve: Curves.easeInOut),

            // 3. Realistic Bible Image (Floating)
            Image.asset(
              'assets/images/bible_3d.png',
              width: 90,
              height: 90,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return Icon(
                  Icons.menu_book_rounded,
                  size: 55,
                  color: const Color(0xFFFCD34D),
                  shadows: [
                    BoxShadow(
                      color: const Color(0xFFFCD34D).withOpacity(0.5),
                      blurRadius: 15,
                      spreadRadius: 3,
                    ),
                  ],
                );
              },
            )
                .animate(
                    onPlay: (controller) => controller.repeat(reverse: true))
                .moveY(
                    duration: 2000.ms,
                    begin: -3,
                    end: 3,
                    curve: Curves.easeInOutQuad) // Float
                .shimmer(
                    duration: 3000.ms,
                    color: const Color(0xFFFCD34D).withOpacity(0.3),
                    angle: 0.5), // Subtle shimmer
          ],
        ),
      ),
    );
  }
}

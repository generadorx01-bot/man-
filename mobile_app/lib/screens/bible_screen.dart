import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/bible_service.dart';
import '../widgets/flashy_icon.dart';

class BibleScreen extends StatefulWidget {
  const BibleScreen({super.key});

  @override
  State<BibleScreen> createState() => _BibleScreenState();
}

class _BibleScreenState extends State<BibleScreen> {
  final BibleService _bibleService = BibleService();

  // Data State
  List<Map<String, dynamic>> _books = [];
  Map<String, dynamic>? _selectedBook;
  int? _selectedChapter;
  String? _verseParams; // Now a string to support "7-10"
  List<Map<String, dynamic>> _verses = [];
  bool _isLoading = false;
  bool _showReader = false;
  String? _errorMessage;

  // Controllers
  final TextEditingController _verseController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  @override
  void dispose() {
    _verseController.dispose();
    super.dispose();
  }

  /// Normalizes text for accent-insensitive comparison
  /// Converts to lowercase and removes diacritics (accents)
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

  Future<void> _searchBible() async {
    if (_selectedBook == null || _selectedChapter == null) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    List<Map<String, dynamic>> verses;
    final vParams = _verseController.text.trim();

    if (vParams.isNotEmpty) {
      // Fetch with range support
      verses = await _bibleService.getVersesRange(
        _selectedBook!['id'],
        _selectedChapter!,
        vParams,
      );
    } else {
      // Fetch full chapter
      verses = await _bibleService.getChapter(
        _selectedBook!['id'],
        _selectedChapter!,
      );
    }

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
          const FlashyIcon(
            icon: Icons.menu_book,
            color: Color(0xFFFCD34D),
            size: 64,
          ),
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
              Text(
                reference,
                style: GoogleFonts.playfairDisplay(
                  color: const Color(0xFFFCD34D),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 48), // Spacer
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
}

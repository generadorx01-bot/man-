import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_config.dart';
import '../widgets/divine_gate.dart';
import 'player_screen.dart';
import 'premiere_card_screen.dart';

class MediaScreen extends StatefulWidget {
  const MediaScreen({super.key});

  @override
  State<MediaScreen> createState() => _MediaScreenState();
}

class _MediaScreenState extends State<MediaScreen> {
  List<dynamic> _allContent = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  int _currentPage = 1;
  bool _hasMore = true;

  String _searchQuery = '';
  String _selectedFilter = 'all'; // 'all', 'youtube', 'spotify', 'message'

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchContent();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Normalizes text for accent-insensitive comparison
  String _normalizeText(String input) {
    const withAccents = 'áàâãäéèêëíìîïóòôõöúùûüñçÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÑÇ';
    const withoutAccents = 'aaaaaeeeeiiiiooooouuuuncAAAAAEEEEIIIIOOOOOUUUUNC';

    String result = input.toLowerCase();
    for (int i = 0; i < withAccents.length; i++) {
      result = result.replaceAll(withAccents[i], withoutAccents[i]);
    }
    return result;
  }

  String? _fixCoverUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    // Replace localhost URLs with actual server IP
    if (url.contains('localhost')) {
      url = url.replaceAll(RegExp(r'http://localhost:\d+'), ApiConfig.baseUrl);
    }
    // If it's a relative path, prepend baseUrl
    if (url.startsWith('/')) {
      url = '${ApiConfig.baseUrl}$url';
    }
    return url;
  }

  Future<void> _fetchContent({bool refresh = false}) async {
    if (refresh) {
      setState(() {
        _isLoading = true;
        _currentPage = 1;
        _allContent.clear();
        _hasMore = true;
      });
    } else {
      if (!_hasMore || _isLoadingMore) return;
      setState(() => _isLoadingMore = true);
    }

    try {
      final url = Uri.parse(
          '${ApiConfig.baseUrl}/api/content?page=$_currentPage&limit=25&search=$_searchQuery&type=$_selectedFilter');

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final List<dynamic> newData = json['data'];

        setState(() {
          _allContent.addAll(newData);
          _isLoading = false;
          _isLoadingMore = false;
          if (newData.length < 25) {
            _hasMore = false;
          } else {
            _currentPage++;
          }
        });
      }
    } catch (e) {
      debugPrint("Error fetching media: $e");
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    _searchQuery = value;
    _fetchContent(refresh: true);
  }

  void _onFilterSelected(String filter) {
    _selectedFilter = filter;
    _fetchContent(refresh: true);
  }

  void _openContent(Map<String, dynamic> item) async {
    final type = item['type'] ?? 'youtube';
    final url = item['url'] ?? '';
    final isPremiere = item['is_premiere'] == true;
    final coverImage = _fixCoverUrl(item['cover_image']);
    final title = item['title'] ?? 'Contenido';

    // ========================================
    // FLOW 1: PREMIERE → Animated Card + Ad
    // ========================================
    if (isPremiere) {
      Navigator.push(
        context,
        PageRouteBuilder(
          opaque: false,
          pageBuilder: (context, animation, secondaryAnimation) =>
              PremiereCardScreen(
            title: title,
            coverImage: coverImage,
            url: url,
            type: type, // Pass type so it knows YouTube vs external
          ),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
      return;
    }

    // ========================================
    // FLOW 2: NORMAL → 3D Object + Ad
    // ========================================
    if (type == 'youtube') {
      // Normal YouTube → DivineGate → PlayerScreen
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DivineGateScreen(
            onUnlock: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PlayerScreen(
                    videoUrl: url,
                    title: title,
                  ),
                ),
              );
            },
          ),
        ),
      );
    } else {
      // Normal non-YouTube → DivineGate → Open URL externally
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DivineGateScreen(
            onUnlock: () async {
              final uri = Uri.parse(url);
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        title: Text(
          "Biblioteca de Medios",
          style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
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
        child: Column(
          children: [
            // Search Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.2)),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: _onSearchChanged,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: "Buscar contenido...",
                    hintStyle: TextStyle(color: Colors.grey),
                    icon: Icon(Icons.search, color: Colors.grey),
                  ),
                ),
              ),
            ),

            // Filter Chips
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _buildFilterChip('all', 'Todos', Icons.list),
                    const SizedBox(width: 8),
                    _buildFilterChip('youtube', 'YouTube',
                        Icons.play_circle_fill, Colors.red),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                        'spotify', 'Spotify', Icons.music_note, Colors.green),
                    const SizedBox(width: 8),
                    _buildFilterChip(
                        'message', 'Mensaje', Icons.radio, Colors.blue),
                  ],
                ),
              ),
            ),

            // Content List
            Expanded(
              child: _isLoading && _allContent.isEmpty
                  ? const Center(
                      child:
                          CircularProgressIndicator(color: Color(0xFFFCD34D)))
                  : _allContent.isEmpty
                      ? Center(
                          child: Text(
                            "No se encontró contenido",
                            style: GoogleFonts.inter(color: Colors.grey),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: () => _fetchContent(refresh: true),
                          color: const Color(0xFFFCD34D),
                          child: ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount:
                                _allContent.length + 1, // +1 for Loader/Button
                            itemBuilder: (context, index) {
                              if (index == _allContent.length) {
                                // Bottom Loader / Load More
                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  child: Center(
                                    child: _hasMore
                                        ? (_isLoadingMore
                                            ? const CircularProgressIndicator(
                                                color: Color(0xFFFCD34D))
                                            : ElevatedButton(
                                                onPressed: () =>
                                                    _fetchContent(),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      const Color(0xFFFCD34D),
                                                  foregroundColor: Colors.black,
                                                ),
                                                child: const Text("Cargar Más"),
                                              ))
                                        : Text(
                                            "Has llegado al final",
                                            style: GoogleFonts.inter(
                                                color: Colors.grey),
                                          ),
                                  ),
                                );
                              }
                              final item = _allContent[index];
                              return _buildContentCard(item);
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String value, String label, IconData icon,
      [Color? color]) {
    final isSelected = _selectedFilter == value;
    final chipColor = color ?? const Color(0xFFFCD34D);

    return GestureDetector(
      onTap: () => _onFilterSelected(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? chipColor.withOpacity(0.2)
              : Colors.white.withOpacity(0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? chipColor : Colors.white.withOpacity(0.2),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: isSelected ? chipColor : Colors.grey),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                color: isSelected ? chipColor : Colors.grey,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContentCard(Map<String, dynamic> item) {
    final type = item['type'] ?? 'youtube';
    final isPremiere = item['is_premiere'] == true;

    // Type-based styling
    Color typeColor;
    IconData typeIcon;
    String typeLabel;

    switch (type) {
      case 'spotify':
        typeColor = Colors.green;
        typeIcon = Icons.music_note;
        typeLabel = 'Spotify';
        break;
      case 'message':
        typeColor = Colors.blue;
        typeIcon = Icons.radio;
        typeLabel = 'Mensaje';
        break;
      default:
        typeColor = Colors.red;
        typeIcon = Icons.play_circle_fill;
        typeLabel = 'YouTube';
    }

    return Card(
      color: Colors.white.withOpacity(0.05),
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isPremiere
            ? const BorderSide(color: Color(0xFFFCD34D), width: 2)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: () => _openContent(item),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Type Icon
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: typeColor.withOpacity(0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(typeIcon, color: typeColor, size: 28),
              ),
              const SizedBox(width: 12),

              // Content Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Premiere + Type badges row
                    Row(
                      children: [
                        if (isPremiere) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFCD34D),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.flash_on,
                                    size: 10, color: Colors.black),
                                const SizedBox(width: 2),
                                Text(
                                  "ESTRENO",
                                  style: GoogleFonts.inter(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: typeColor.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            typeLabel,
                            style: GoogleFonts.inter(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: typeColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),

                    // Title
                    Text(
                      item['title'] ?? 'Sin título',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),

              // Arrow
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}

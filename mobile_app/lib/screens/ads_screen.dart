import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:confetti/confetti.dart';
import '../services/api_config.dart';
import 'player_screen.dart';

/// Global notifier for the badge count on the Anuncios tab
class AdsNotifier extends ChangeNotifier {
  static final AdsNotifier instance = AdsNotifier._();
  AdsNotifier._();

  int _badgeCount = 0;
  int get badgeCount => _badgeCount;

  void setBadgeCount(int count) {
    _badgeCount = count;
    notifyListeners();
  }

  void clearBadge() {
    _badgeCount = 0;
    notifyListeners();
  }
}

class AdsScreen extends StatefulWidget {
  const AdsScreen({super.key});

  @override
  State<AdsScreen> createState() => _AdsScreenState();
}

class _AdsScreenState extends State<AdsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<dynamic> _ads = [];
  List<dynamic> _news = [];
  bool _loadingAds = true;
  bool _loadingNews = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchAds();
    _fetchNews();
    // Clear badge when user opens this screen
    AdsNotifier.instance.clearBadge();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchAds() async {
    try {
      final response =
          await http.get(Uri.parse('${ApiConfig.baseUrl}/api/user-ads'));
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            _ads = json['data'] ?? [];
            _loadingAds = false;
          });
        }
      }
    } catch (e) {
      if (mounted) setState(() => _loadingAds = false);
    }
  }

  Future<void> _fetchNews() async {
    try {
      final response =
          await http.get(Uri.parse('${ApiConfig.baseUrl}/api/news'));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (mounted) {
          setState(() {
            _news = data['data'] ?? [];
            _loadingNews = false;
          });
        }
      }
    } catch (e) {
      if (mounted) setState(() => _loadingNews = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        title: Text(
          "Noticias y Anuncios",
          style: GoogleFonts.playfairDisplay(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color(0xFFFCD34D),
          indicatorWeight: 3,
          labelColor: const Color(0xFFFCD34D),
          unselectedLabelColor: Colors.grey,
          labelStyle: GoogleFonts.inter(fontWeight: FontWeight.bold),
          tabs: [
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.newspaper, size: 18),
                  const SizedBox(width: 6),
                  const Text("Noticias"),
                  if (_news.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFCD34D),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${_news.length}',
                        style: const TextStyle(
                            color: Colors.black,
                            fontSize: 10,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.campaign, size: 18),
                  const SizedBox(width: 6),
                  const Text("Anuncios"),
                  if (_ads.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF4500),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${_ads.length}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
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
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildNewsTab(),
            _buildAdsTab(),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════
  //  NEWS TAB
  // ═══════════════════════════════════════════════

  Widget _buildNewsTab() {
    if (_loadingNews) {
      return const Center(
          child: CircularProgressIndicator(color: Color(0xFFFCD34D)));
    }
    if (_news.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.newspaper, size: 80, color: Colors.grey.withOpacity(0.3))
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scale(
                    begin: const Offset(1, 1),
                    end: const Offset(1.1, 1.1),
                    duration: 2000.ms),
            const SizedBox(height: 16),
            Text("No hay noticias recientes",
                style: GoogleFonts.inter(color: Colors.grey, fontSize: 16)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _fetchNews,
      color: const Color(0xFFFCD34D),
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _news.length,
        itemBuilder: (context, index) {
          final news = _news[index];
          return _buildNewsListItem(news, index);
        },
      ),
    );
  }

  Widget _buildNewsListItem(dynamic news, int index) {
    final hasImage = news['image_url'] != null;
    final imageUrl =
        hasImage ? '${ApiConfig.baseUrl}${news['image_url']}' : null;

    return GestureDetector(
      onTap: () => _showNewsDetail(news),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B).withOpacity(0.8),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Row(
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius:
                  const BorderRadius.horizontal(left: Radius.circular(16)),
              child: hasImage
                  ? Image.network(
                      imageUrl!,
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                      errorBuilder: (ctx, err, st) => Container(
                        width: 100,
                        height: 100,
                        color: const Color(0xFF0F172A),
                        child: const Icon(Icons.image, color: Colors.grey),
                      ),
                    )
                  : Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFCD34D).withOpacity(0.15),
                        borderRadius: const BorderRadius.horizontal(
                            left: Radius.circular(16)),
                      ),
                      child: const Icon(Icons.newspaper,
                          color: Color(0xFFFCD34D), size: 40),
                    ),
            ),
            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      news['title'] ?? '',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (news['subtitle'] != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        news['subtitle'],
                        style: GoogleFonts.inter(
                            color: const Color(0xFFFCD34D), fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      news['description'] ?? '',
                      style: GoogleFonts.inter(
                          color: Colors.grey[400], fontSize: 12),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
            // Arrow
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(Icons.chevron_right, color: Colors.grey, size: 24),
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 400.ms, delay: Duration(milliseconds: index * 80))
        .slideX(begin: 0.05, end: 0);
  }

  // ─────────────────────────────────────────────
  //  NEWS DETAIL — Temu/AliExpress Style Dialog
  // ─────────────────────────────────────────────

  void _showNewsDetail(dynamic news) {
    final hasImage = news['image_url'] != null;
    final imageUrl =
        hasImage ? '${ApiConfig.baseUrl}${news['image_url']}' : null;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'close',
      barrierColor: Colors.black87,
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (context, anim1, anim2) => const SizedBox(),
      transitionBuilder: (context, anim1, anim2, child) {
        final curvedAnim = CurvedAnimation(
          parent: anim1,
          curve: Curves.elasticOut,
          reverseCurve: Curves.easeInBack,
        );

        return Transform.scale(
          scale: curvedAnim.value,
          child: Opacity(
            opacity: anim1.value.clamp(0.0, 1.0),
            child: Center(
              child: Container(
                margin:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 60),
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.75,
                  maxWidth: MediaQuery.of(context).size.width * 0.92,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: const Color(0xFFFCD34D).withOpacity(0.3),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFCD34D).withOpacity(0.15),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Material(
                    color: Colors.transparent,
                    child: Stack(
                      children: [
                        // Scrollable Content
                        SingleChildScrollView(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Full Image
                              if (hasImage)
                                Image.network(
                                  imageUrl!,
                                  width: double.infinity,
                                  fit: BoxFit.contain,
                                  errorBuilder: (ctx, err, st) => Container(
                                      height: 150, color: Colors.grey[900]),
                                ),
                              Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 16, 20, 0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Badge
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFFFCD34D),
                                            Color(0xFFF59E0B)
                                          ],
                                        ),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        "📰 NOTICIA",
                                        style: GoogleFonts.inter(
                                          color: Colors.black,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    // Title
                                    Text(
                                      news['title'] ?? '',
                                      style: GoogleFonts.playfairDisplay(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    // Subtitle
                                    if (news['subtitle'] != null) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        news['subtitle'],
                                        style: GoogleFonts.inter(
                                          color: const Color(0xFFFCD34D),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 12),
                                    // Description
                                    Text(
                                      news['description'] ?? '',
                                      style: GoogleFonts.inter(
                                        color: Colors.grey[300],
                                        fontSize: 14,
                                        height: 1.5,
                                      ),
                                    ),
                                    const SizedBox(height: 20),
                                    // Action Buttons
                                    if (news['video_url'] != null &&
                                        news['video_url'].toString().isNotEmpty)
                                      _buildActionButton(
                                        icon: Icons.play_circle_fill,
                                        label: "VER VIDEO",
                                        color: Colors.red,
                                        onTap: () {
                                          Navigator.pop(context);
                                          launchUrl(
                                              Uri.parse(news['video_url']),
                                              mode: LaunchMode
                                                  .externalApplication);
                                        },
                                      ),
                                    if (news['action_url'] != null &&
                                        news['action_url']
                                            .toString()
                                            .isNotEmpty) ...[
                                      const SizedBox(height: 10),
                                      _buildActionButton(
                                        icon: Icons.open_in_new,
                                        label: "ABRIR ENLACE",
                                        color: const Color(0xFFFCD34D),
                                        textColor: Colors.black,
                                        onTap: () {
                                          Navigator.pop(context);
                                          launchUrl(
                                              Uri.parse(news['action_url']),
                                              mode: LaunchMode
                                                  .externalApplication);
                                        },
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Close Button (X) — Always visible at top-right
                        Positioned(
                          top: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.7),
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white24, width: 1),
                              ),
                              child: const Icon(Icons.close,
                                  color: Colors.white, size: 20),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════
  //  ADS TAB
  // ═══════════════════════════════════════════════

  Widget _buildAdsTab() {
    if (_loadingAds) {
      return const Center(
          child: CircularProgressIndicator(color: Color(0xFFFCD34D)));
    }
    if (_ads.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.campaign, size: 80, color: Colors.grey.withOpacity(0.3))
                .animate(onPlay: (c) => c.repeat(reverse: true))
                .scale(
                    begin: const Offset(1, 1),
                    end: const Offset(1.1, 1.1),
                    duration: 2000.ms),
            const SizedBox(height: 16),
            Text("No hay anuncios activos",
                style: GoogleFonts.inter(color: Colors.grey, fontSize: 16)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _fetchAds,
      color: const Color(0xFFFCD34D),
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _ads.length,
        itemBuilder: (context, index) {
          return _buildAdListItem(_ads[index], index);
        },
      ),
    );
  }

  Widget _buildAdListItem(Map<String, dynamic> ad, int index) {
    final flyerUrl = ad['flyer_url'] != null
        ? '${ApiConfig.baseUrl}${ad['flyer_url']}'
        : null;

    return GestureDetector(
      onTap: () => _showAdReveal(ad),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B).withOpacity(0.8),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withOpacity(0.08)),
        ),
        child: Row(
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius:
                  const BorderRadius.horizontal(left: Radius.circular(16)),
              child: flyerUrl != null
                  ? Image.network(
                      flyerUrl,
                      width: 100,
                      height: 100,
                      fit: BoxFit.cover,
                      errorBuilder: (ctx, err, st) => Container(
                        width: 100,
                        height: 100,
                        color: const Color(0xFF0F172A),
                        child: const Icon(Icons.image, color: Colors.grey),
                      ),
                    )
                  : Container(
                      width: 100,
                      height: 100,
                      color: const Color(0xFF0F172A),
                      child: const Icon(Icons.campaign,
                          color: Color(0xFFFF4500), size: 40),
                    ),
            ),
            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF4500).withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        ad['media_type'] == 'video'
                            ? '🎥 VIDEO'
                            : '🔗 FLYER + URL',
                        style: GoogleFonts.inter(
                          color: const Color(0xFFFF4500),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundImage: ad['user_avatar'] != null
                              ? NetworkImage(ad['user_avatar'])
                              : null,
                          backgroundColor: Colors.white12,
                          child: ad['user_avatar'] == null
                              ? const Icon(Icons.person,
                                  color: Colors.white, size: 12)
                              : null,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            ad['user_name'] ?? 'Maná App',
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Toca para ver ✨',
                      style: GoogleFonts.inter(
                          color: Colors.grey[500], fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            // Arrow
            const Padding(
              padding: EdgeInsets.only(right: 12),
              child: Icon(Icons.chevron_right, color: Colors.grey, size: 24),
            ),
          ],
        ),
      ),
    )
        .animate()
        .fadeIn(duration: 400.ms, delay: Duration(milliseconds: index * 80))
        .slideX(begin: 0.05, end: 0);
  }

  // ─────────────────────────────────────────────
  //  AD DETAIL — Premiere-Style 3D Flip Reveal
  // ─────────────────────────────────────────────

  void _showAdReveal(Map<String, dynamic> ad) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (context, anim, anim2) => _AdRevealScreen(ad: ad),
        transitionDuration: const Duration(milliseconds: 600),
        transitionsBuilder: (context, anim, anim2, child) {
          return FadeTransition(opacity: anim, child: child);
        },
      ),
    );
  }

  // ═══════════════════════════════════════════════
  //  SHARED WIDGETS
  // ═══════════════════════════════════════════════

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    Color textColor = Colors.white,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, color: textColor, size: 20),
        label: Text(label,
            style: GoogleFonts.inter(
                fontWeight: FontWeight.bold,
                color: textColor,
                fontSize: 13,
                letterSpacing: 1)),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 4,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  AD REVEAL SCREEN — Full Screen with Confetti + 3D Flip
// ═══════════════════════════════════════════════════════════

class _AdRevealScreen extends StatefulWidget {
  final Map<String, dynamic> ad;
  const _AdRevealScreen({required this.ad});

  @override
  State<_AdRevealScreen> createState() => _AdRevealScreenState();
}

class _AdRevealScreenState extends State<_AdRevealScreen>
    with SingleTickerProviderStateMixin {
  late ConfettiController _confettiController;
  late AnimationController _flipController;
  late Animation<double> _flipAnimation;
  bool _showBack = false;

  @override
  void initState() {
    super.initState();
    _confettiController =
        ConfettiController(duration: const Duration(seconds: 4));
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _flipAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOutBack),
    );

    _flipAnimation.addListener(() {
      if (_flipAnimation.value >= 0.5 && !_showBack) {
        setState(() => _showBack = true);
      }
    });

    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        _confettiController.play();
        _flipController.forward();
      }
    });
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _flipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = widget.ad;
    final flyerUrl = ad['flyer_url'] != null
        ? '${ApiConfig.baseUrl}${ad['flyer_url']}'
        : null;
    final screenW = MediaQuery.of(context).size.width;
    final screenH = MediaQuery.of(context).size.height;
    final cardW = screenW * 0.85;
    final cardH = screenH * 0.7;

    return Scaffold(
      backgroundColor: const Color.fromARGB(230, 0, 0, 0),
      body: Stack(
        alignment: Alignment.center,
        children: [
          // Confetti
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              particleDrag: 0.05,
              emissionFrequency: 0.05,
              numberOfParticles: 25,
              gravity: 0.1,
              shouldLoop: false,
              colors: const [
                Color(0xFFFCD34D),
                Colors.redAccent,
                Colors.blueAccent,
                Colors.greenAccent,
                Colors.purpleAccent,
                Color(0xFFFF4500),
              ],
            ),
          ),

          // Close Button
          Positioned(
            top: 50,
            left: 20,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white, size: 30),
              onPressed: () => Navigator.pop(context),
            ),
          ),

          // 3D Flip Card
          Center(
            child: AnimatedBuilder(
              animation: _flipAnimation,
              builder: (context, child) {
                final angle = _flipAnimation.value * 2 * pi;
                final isFrontVisible = angle <= pi / 2 || angle > 3 * pi / 2;

                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.001)
                    ..rotateY(angle),
                  child: _showBack
                      ? (isFrontVisible
                          ? _buildAdBackCard(ad, flyerUrl, cardW, cardH)
                          : Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()..rotateY(pi),
                              child:
                                  _buildAdBackCard(ad, flyerUrl, cardW, cardH),
                            ))
                      : (isFrontVisible
                          ? _buildAdFrontCard(cardW, cardH)
                          : Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()..rotateY(pi),
                              child: _buildAdFrontCard(cardW, cardH),
                            )),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdFrontCard(double w, double h) {
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF7C3AED), Color(0xFFEC4899), Color(0xFFFF4500)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF4500).withOpacity(0.4),
            blurRadius: 30,
            spreadRadius: 5,
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.campaign, color: Colors.white, size: 80),
          const SizedBox(height: 20),
          Text(
            "ANUNCIO",
            style: GoogleFonts.playfairDisplay(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "✨ Toca para revelar ✨",
            style: GoogleFonts.inter(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdBackCard(
      Map<String, dynamic> ad, String? flyerUrl, double w, double h) {
    return Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: const Color(0xFF0F172A),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFCD34D).withOpacity(0.3),
            blurRadius: 30,
            spreadRadius: 5,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Full Flyer Image
            if (flyerUrl != null)
              Image.network(
                flyerUrl,
                fit: BoxFit.cover,
                errorBuilder: (ctx, err, st) => Container(
                  color: const Color(0xFF1E293B),
                  child: const Center(
                    child: Icon(Icons.image_not_supported,
                        size: 60, color: Colors.white38),
                  ),
                ),
              )
            else
              Container(
                color: const Color(0xFF1E293B),
                child: const Center(
                  child: Icon(Icons.campaign, size: 60, color: Colors.white38),
                ),
              ),

            // Gradient overlay at bottom
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.7),
                      Colors.black.withOpacity(0.95),
                    ],
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF4500),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.star, color: Colors.white, size: 14),
                          const SizedBox(width: 4),
                          Text(
                            "ANUNCIO PATROCINADO",
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    // User Info
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundImage: ad['user_avatar'] != null
                              ? NetworkImage(ad['user_avatar'])
                              : null,
                          backgroundColor: Colors.white24,
                          child: ad['user_avatar'] == null
                              ? const Icon(Icons.person,
                                  color: Colors.white, size: 16)
                              : null,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          ad['user_name'] ?? 'Maná App',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Action Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          if (ad['media_type'] == 'url' &&
                              ad['media_url'] != null) {
                            launchUrl(Uri.parse(ad['media_url']),
                                mode: LaunchMode.externalApplication);
                          } else if (ad['media_type'] == 'video' &&
                              ad['media_url'] != null) {
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PlayerScreen(
                                  videoUrl:
                                      '${ApiConfig.baseUrl}${ad['media_url']}',
                                  title: "Anuncio",
                                ),
                              ),
                            );
                          }
                        },
                        icon: Icon(
                          ad['media_type'] == 'video'
                              ? Icons.play_arrow
                              : Icons.open_in_new,
                          color: Colors.black,
                          size: 24,
                        ),
                        label: Text(
                          ad['media_type'] == 'video'
                              ? "VER VIDEO"
                              : "VISITAR SITIO",
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                            fontSize: 15,
                            letterSpacing: 1,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFCD34D),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

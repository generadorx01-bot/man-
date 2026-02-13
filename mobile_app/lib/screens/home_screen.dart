import 'package:flutter/material.dart';
import '../services/api_config.dart'; // Config API
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter/foundation.dart'; // Web check
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:unity_ads_plugin/unity_ads_plugin.dart';
import 'dart:convert';
import 'dart:async';
import 'bible_screen.dart';
import 'media_screen.dart';
import 'channels_screen.dart';
import 'ads_screen.dart';
import 'create_ad_screen.dart';
import 'login_screen.dart';
import 'register_screen.dart';
import 'edit_profile_screen.dart';
import '../services/auth_service.dart';
import 'player_screen.dart'; // Internal Video Player
import 'premiere_card_screen.dart'; // Premiere Card Animation
import 'package:flutter_overlay_window/flutter_overlay_window.dart';
import 'package:workmanager/workmanager.dart';
import '../services/verse_service.dart';
import '../services/update_service.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../widgets/divine_gate.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // Session
  final _authService = AuthService();
  Map<String, dynamic>? _currentUser;

  // Ads
  final String _bannerPlacementId = 'Banner_Android';
  final String _rewardedPlacementId = 'Rewarded_Android';

  // Current Verse State
  String currentVerse = "Todo lo puedo en Cristo que me fortalece.";
  String currentRef = "Filipenses 4:13";

  // Media State (premiere + normal per type)
  Map<String, dynamic>? ytPremiere;
  Map<String, dynamic>? ytNormal;
  Map<String, dynamic>? spPremiere;
  Map<String, dynamic>? spNormal;
  Map<String, dynamic>? msgPremiere;
  Map<String, dynamic>? msgNormal;

  // Navigation State
  int _currentIndex = 0;
  bool showingAd = false; // Placeholder for ad logic

  // Animation
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  String _appVersion = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _fadeAnimation =
        CurvedAnimation(parent: _fadeController, curve: Curves.easeIn);
    _fadeController.forward();

    // _loadDailyVerse(); // Now loaded via _fetchFromBackend
    _fetchFromBackend();
    _checkSession();
    _loadAds();
    _loadAppVersion();

    // Auto-update check
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) UpdateService.checkForUpdates(context);
    });

    _loadBadgeCount();
  }

  Future<void> _loadBadgeCount() async {
    try {
      final results = await Future.wait([
        http.get(Uri.parse('${ApiConfig.baseUrl}/api/news')),
        http.get(Uri.parse('${ApiConfig.baseUrl}/api/user-ads')),
      ]);

      int count = 0;
      if (results[0].statusCode == 200) {
        final data = jsonDecode(results[0].body);
        count += (data['data'] as List).length;
      }
      if (results[1].statusCode == 200) {
        final data = jsonDecode(results[1].body);
        count += (data['data'] as List).length;
      }

      // Update badge
      AdsNotifier.instance.setBadgeCount(count);
    } catch (e) {
      debugPrint("Error fetching badge count: $e");
    }
  }

  Future<void> _checkSession() async {
    final user = await _authService.getUserSession();
    if (mounted) {
      setState(() => _currentUser = user);
    }
  }

  Future<void> _loadAppVersion() async {
    final packageInfo = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() {
        _appVersion = "v${packageInfo.version} (${packageInfo.buildNumber})";
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _fadeController.dispose();
    super.dispose();
  }

  void _loadAds() {
    if (kIsWeb) return;
    UnityAds.load(
      placementId: _rewardedPlacementId,
      onComplete: (placementId) => debugPrint('Load Complete $placementId'),
      onFailed: (placementId, error, message) =>
          debugPrint('Load Failed $placementId: $error $message'),
    );
  }

  Future<void> _fetchFromBackend() async {
    try {
      final response = await http
          .get(Uri.parse('${ApiConfig.baseUrl}/api/content/home-data'));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);

        if (mounted) {
          setState(() {
            // Content only (verse handled by _loadDailyVerse)
            if (json['content'] != null) {
              final c = json['content'];
              ytPremiere = c['youtube']?['premiere'];
              ytNormal = c['youtube']?['normal'];
              spPremiere = c['spotify']?['premiere'];
              spNormal = c['spotify']?['normal'];
              msgPremiere = c['message']?['premiere'];
              msgNormal = c['message']?['normal'];
            }
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching home data: $e");
    }
    // Always load the real verse text
    if (mounted) _loadDailyVerse();
  }

  PopupMenuItem<String> _buildMenuItem(String text, IconData icon,
      {bool isDestructive = false, String? value, Color? color}) {
    return PopupMenuItem<String>(
      value: value ?? text,
      child: Row(
        children: [
          Icon(icon,
              color: color ??
                  (isDestructive ? Colors.red : const Color(0xFFFCD34D)),
              size: 20),
          const SizedBox(width: 12),
          Text(
            text,
            style: TextStyle(
              color: color ?? (isDestructive ? Colors.red : Colors.white),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _loadDailyVerse() async {
    final verse = await VerseService.getCurrentVerse();
    if (mounted) {
      setState(() {
        currentVerse = verse["text"]!;
        currentRef = verse["ref"]!;
      });
    }
  }

  // Handle content tap: show premiere animation if is_premiere, otherwise run fallback
  // Fix cover_image URLs that may contain localhost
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

  // Handle content tap: show premiere animation if is_premiere, otherwise run fallback
  void _handleContentTap(Map<String, dynamic> item, VoidCallback fallback) {
    final isPremiere = item['is_premiere'] == true;
    final coverImage = _fixCoverUrl(item['cover_image'] as String?);
    final title = item['title'] ?? 'Contenido';
    final url = item['url'] ?? '';
    final type = item['type'] ?? 'youtube';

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
            type: type, // Pass type to PremiereCard
          ),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    } else {
      // Standard content -> Divine Gate -> Content
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => DivineGateScreen(
            onUnlock: () {
              if (type == 'youtube' || type == 'message') {
                _playYoutube(url);
              } else if (type == 'spotify') {
                _openSpotify(url);
              } else {
                fallback(); // Default fallback (url launcher)
              }
            },
          ),
        ),
      );
    }
  }

  void _playYoutube(String url) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlayerScreen(videoUrl: url),
      ),
    );
  }

  void _openSpotify(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _shareApp() {
    final String downloadUrl = "${ApiConfig.baseUrl}/updates/ManaApp.apk";
    Share.share(
        "¡Descarga la App MANÁ y recibe palabra de Dios diaria! 📲✨\n$downloadUrl");
  }

  Widget _buildContentCard({
    required String title,
    required String type, // 'youtube', 'spotify', 'message'
    required VoidCallback onTap,
    bool isPremiere = false,
    String? coverImage,
  }) {
    final isYoutube = type == 'youtube';
    final isSpotify = type == 'spotify';

    // Base Color (Fallback)
    final baseColor = isYoutube
        ? const Color(0xFFEF4444)
        : isSpotify
            ? const Color(0xFF1DB954)
            : const Color(0xFF3B82F6);

    // Icon & Label
    final iconPath = isYoutube
        ? 'assets/youtube_logo.png'
        : isSpotify
            ? 'assets/spotify_logo.png'
            : null;

    final actionLabel = isYoutube
        ? "VER VIDEO"
        : isSpotify
            ? "ESCUCHAR AHORA"
            : "MENSAJE DEL SEÑOR";

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 100, // Compact height
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: isPremiere
                  ? const Color(0xFFFCD34D).withOpacity(0.4)
                  : Colors.black.withOpacity(0.5),
              blurRadius: isPremiere ? 20 : 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            children: [
              // 1. Background Gradient
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        baseColor,
                        Colors.black,
                      ],
                    ),
                  ),
                ),
              ),

              // 2. Dark Overlay for Text Readability
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.6),
                        Colors.black.withOpacity(0.9),
                      ],
                      stops: const [0.3, 0.7, 1.0],
                    ),
                  ),
                ),
              ),

              // 3. Premiere Badge (Floating)
              if (isPremiere)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFCD34D),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFCD34D).withOpacity(0.6),
                          blurRadius: 10,
                        )
                      ],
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
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                            color: Colors.black,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ],
                    ),
                  )
                      .animate(
                          onPlay: (controller) =>
                              controller.repeat(reverse: true))
                      .scale(
                          duration: 800.ms,
                          begin: const Offset(1, 1),
                          end: const Offset(1.05, 1.05))
                      .shimmer(delay: 2000.ms, duration: 1500.ms),
                ),

              // 4. Content Content
              Positioned(
                bottom: 10,
                left: 12,
                right: 60, // Space for play button
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      actionLabel,
                      style: GoogleFonts.inter(
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                        color: Colors.white.withOpacity(0.8),
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                            color: Colors.black.withOpacity(0.5),
                            offset: const Offset(0, 2),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // 5. Play Button Circle
              Positioned(
                bottom: 10,
                right: 12,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: baseColor.withOpacity(0.6),
                        blurRadius: 15,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: Center(
                    child: iconPath != null
                        ? Image.asset(iconPath, height: 24)
                        : Icon(Icons.radio, color: baseColor, size: 24),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ).animate(onPlay: (controller) => controller.repeat(reverse: true)).scale(
          duration: 3000.ms,
          begin: const Offset(1.0, 1.0),
          end: const Offset(1.015, 1.015),
          curve: Curves.easeInOut,
        );
  }

  void _showRewardedAd() {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Anuncios no disponibles en Web")),
      );
      return;
    }
    UnityAds.showVideoAd(
      placementId: _rewardedPlacementId,
      onStart: (placementId) => debugPrint('Video Ad $placementId started'),
      onClick: (placementId) => debugPrint('Video Ad $placementId click'),
      onSkipped: (placementId) => debugPrint('Video Ad $placementId skipped'),
      onComplete: (placementId) {
        debugPrint('Video Ad $placementId completed');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("¡Gracias por tu apoyo!")),
        );
      },
      onFailed: (placementId, error, message) =>
          debugPrint('Video Ad $placementId failed: $error $message'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          IndexedStack(
            index: _currentIndex,
            children: [
              // 0: Home Feed
              _buildHomeContent(),
              // 1: Bible Reader
              const BibleScreen(),
              // 2: Media Library
              const MediaScreen(),
              // 3: Channels
              const ChannelsScreen(),
              // 4: Ads
              const AdsScreen(),
            ],
          ),
          // Version Watermark
          Positioned(
            bottom: 5,
            right: 8,
            child: IgnorePointer(
              child: Text(
                _appVersion,
                style: GoogleFonts.inter(
                  color: Colors.white.withOpacity(0.15),
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
      // Bottom Navigation
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          border: Border(top: BorderSide(color: Colors.white.withOpacity(0.1))),
        ),
        child: BottomNavigationBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: const Color(0xFFFCD34D),
          unselectedItemColor: Colors.grey,
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          items: [
            const BottomNavigationBarItem(
                icon: Icon(Icons.home), label: "Inicio"),
            const BottomNavigationBarItem(
                icon: Icon(Icons.menu_book), label: "Biblia"),
            const BottomNavigationBarItem(
                icon: Icon(Icons.play_circle_filled), label: "Medios"),
            const BottomNavigationBarItem(
                icon: Icon(Icons.subscriptions), label: "Canales"),
            BottomNavigationBarItem(
              icon: AnimatedBuilder(
                animation: AdsNotifier.instance,
                builder: (context, child) {
                  final count = AdsNotifier.instance.badgeCount;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.campaign),
                      if (count > 0)
                        Positioned(
                          right: -5,
                          top: -5,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 16,
                              minHeight: 16,
                            ),
                            child: Text(
                              '$count',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ).animate().scale(
                                duration: 300.ms,
                                curve: Curves.elasticOut,
                              ),
                        ),
                    ],
                  );
                },
              ),
              label: "Anuncios",
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHomeContent() {
    return Stack(
      children: [
        // Divine Background Gradient
        Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.5),
              radius: 1.5,
              colors: [
                Color(0xFF1E293B),
                Color(0xFF0F172A),
                Color(0xFF020617),
              ],
            ),
          ),
        ),

        // Main Content
        SafeArea(
          child: RefreshIndicator(
            onRefresh: _fetchFromBackend,
            color: const Color(0xFFFCD34D),
            backgroundColor: const Color(0xFF1E293B),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 100),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Styled Header "Cuadro"
                    Container(
                      margin: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B).withOpacity(0.9),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: const Color(0xFFFCD34D).withOpacity(0.3),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 15,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          // Logo Left
                          Image.asset(
                            'assets/app_logo.png',
                            height:
                                60, // Slightly larger than original 50 but smaller than 80
                            filterQuality: FilterQuality.high,
                          ),

                          // Centered Text
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  "MANÁ",
                                  style: GoogleFonts.playfairDisplay(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFFFCD34D),
                                    letterSpacing: 2.0,
                                  ),
                                )
                                    .animate(
                                        onPlay: (c) => c.repeat(reverse: true))
                                    .shimmer(
                                        duration: 3000.ms,
                                        color: Colors.white.withOpacity(0.3)),
                                Text(
                                  "Palabra de Dios",
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w500,
                                    color: Colors.white.withOpacity(0.7),
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Profile Menu Right
                          PopupMenuButton<String>(
                            tooltip: 'Menú de usuario',
                            // Custom child for custom layout (Icon + Name)
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8.0),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.person_outline,
                                      color: Color(0xFFFCD34D), size: 30),
                                  if (_currentUser != null)
                                    Flexible(
                                      child: Text(
                                        _currentUser!['name'] ?? '',
                                        style: GoogleFonts.inter(
                                            fontSize: 10,
                                            color: const Color(0xFFFCD34D),
                                            fontWeight: FontWeight.w500),
                                        overflow: TextOverflow.ellipsis,
                                        maxLines: 1,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            color: const Color(0xFF1E293B),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                              side: BorderSide(
                                  color:
                                      const Color(0xFFFCD34D).withOpacity(0.3)),
                            ),
                            onSelected: (value) async {
                              if (value == 'logout') {
                                await _authService.logout();
                                if (mounted) {
                                  setState(() => _currentUser = null);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text("Sesión cerrada")),
                                  );
                                }
                              } else if (value == 'register') {
                                final result = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const RegisterScreen()));
                                if (result == true) _checkSession();
                              } else if (value == 'login') {
                                final result = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => const LoginScreen()));
                                if (result == true) _checkSession();
                              } else if (value == 'edit') {
                                Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const EditProfileScreen()));
                              } else if (value == 'bible') {
                                setState(() => _currentIndex = 2);
                              } else if (value == 'bible') {
                                setState(() => _currentIndex = 1);
                              } else if (value == 'ads') {
                                // Navigate directly to Create Ad
                                Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const CreateAdScreen()));
                              } else if (value == 'reward') {
                                _showRewardedAd();
                              } else if (value == 'overlay_settings') {
                                if (kIsWeb) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              "Función exclusiva de la App (No disponible en Web)")));
                                  return;
                                }
                                final bool status = await FlutterOverlayWindow
                                    .isPermissionGranted();
                                if (!status) {
                                  await FlutterOverlayWindow
                                      .requestPermission();
                                }
                                Workmanager().registerPeriodicTask(
                                  "overlay_30min",
                                  "showOverlay",
                                  frequency: const Duration(minutes: 30),
                                  constraints: Constraints(
                                      networkType: NetworkType.connected),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                        content: Text(
                                            "Pantalla de Bloqueo Activada (Cada 1 hora)")));
                              } else if (value == 'share') {
                                _shareApp();
                              }
                            },
                            itemBuilder: (context) {
                              final List<PopupMenuEntry<String>> commonItems = [
                                const PopupMenuDivider(),
                                _buildMenuItem("Versículos", Icons.menu_book,
                                    value: 'bible'),
                                _buildMenuItem("Compartir App", Icons.share,
                                    value: 'share'),
                                _buildMenuItem("Apoyar App", Icons.star,
                                    value: 'reward'),
                                _buildMenuItem("Anúnciate", Icons.campaign,
                                    value: 'ads',
                                    color: const Color(0xFFFCD34D)),
                                _buildMenuItem(
                                    "Config. Bloqueo", Icons.lock_clock,
                                    value: 'overlay_settings'),
                              ];
                              if (_currentUser == null) {
                                return [
                                  _buildMenuItem("Iniciar Sesión", Icons.login,
                                      value: 'login'),
                                  _buildMenuItem(
                                      "Registrarse", Icons.person_add,
                                      value: 'register'),
                                  ...commonItems,
                                ];
                              } else {
                                return [
                                  PopupMenuItem(
                                      enabled: false,
                                      child: Text(
                                          "Hola, ${_currentUser!['name']}",
                                          style: const TextStyle(
                                              color: Colors.grey))),
                                  const PopupMenuDivider(),
                                  _buildMenuItem("Editar Perfil", Icons.edit,
                                      value: 'edit'),
                                  _buildMenuItem("Cerrar Sesión", Icons.logout,
                                      isDestructive: true, value: 'logout'),
                                  ...commonItems,
                                ];
                              }
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Verse Card with Animated Golden Border
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        child: Stack(
                          children: [
                            // Animated Golden Border (underneath)
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(30),
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFFFCD34D),
                                      Color(0xFFB8860B),
                                      Colors.transparent,
                                      Color(0xFFB8860B),
                                      Color(0xFFFCD34D),
                                    ],
                                    stops: [0.0, 0.15, 0.5, 0.85, 1.0],
                                  ),
                                ),
                              )
                                  .animate(
                                      onPlay: (controller) =>
                                          controller.repeat())
                                  .shimmer(
                                    duration: 2500.ms,
                                    color: const Color(0xFFFCD34D)
                                        .withOpacity(0.8),
                                    angle: 0.5,
                                  ),
                            ),
                            // Inner Card Content
                            Container(
                              margin:
                                  const EdgeInsets.all(2), // Border thickness
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1E293B),
                                borderRadius: BorderRadius.circular(28),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    "\"$currentVerse\"",
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.playfairDisplay(
                                      fontSize: 24,
                                      height: 1.5,
                                      color: Colors.white,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  Text(
                                    "— $currentRef",
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      color: Colors.grey,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Banner Ad (between verse and content)
                    if (!kIsWeb)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: UnityBannerAd(
                            placementId: _bannerPlacementId,
                            onLoad: (placementId) =>
                                debugPrint('Banner loaded: $placementId'),
                            onFailed: (placementId, error, message) => debugPrint(
                                'Banner Ad $placementId failed: $error $message'),
                          ),
                        ),
                      ),

                    const SizedBox(height: 16),

                    // Content Cards (premiere + normal per type)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: [
                          // YouTube Premiere
                          if (ytPremiere != null)
                            _buildContentCard(
                              title: ytPremiere!['title'],
                              type: 'youtube',
                              isPremiere: true,
                              coverImage: ytPremiere!['cover_image'],
                              onTap: () => _handleContentTap(
                                ytPremiere!,
                                () => _playYoutube(ytPremiere!['url']),
                              ),
                            ),
                          // YouTube Normal
                          if (ytNormal != null)
                            _buildContentCard(
                              title: ytNormal!['title'],
                              type: 'youtube',
                              isPremiere: false,
                              coverImage: ytNormal!['cover_image'],
                              onTap: () => _handleContentTap(
                                ytNormal!,
                                () => _playYoutube(ytNormal!['url']),
                              ),
                            ),
                          // Spotify Premiere
                          if (spPremiere != null)
                            _buildContentCard(
                              title: spPremiere!['title'],
                              type: 'spotify',
                              isPremiere: true,
                              coverImage: spPremiere!['cover_image'],
                              onTap: () => _handleContentTap(
                                spPremiere!,
                                () => _openSpotify(spPremiere!['url']),
                              ),
                            ),
                          // Spotify Normal
                          if (spNormal != null)
                            _buildContentCard(
                              title: spNormal!['title'],
                              type: 'spotify',
                              isPremiere: false,
                              coverImage: spNormal!['cover_image'],
                              onTap: () => _handleContentTap(
                                spNormal!,
                                () => _openSpotify(spNormal!['url']),
                              ),
                            ),
                          // Message Premiere
                          if (msgPremiere != null)
                            _buildContentCard(
                              title: msgPremiere!['title'],
                              type: 'message',
                              isPremiere: true,
                              coverImage: msgPremiere!['cover_image'],
                              onTap: () => _handleContentTap(
                                msgPremiere!,
                                () => _openSpotify(msgPremiere!['url']),
                              ),
                            ),
                          // Message Normal
                          if (msgNormal != null)
                            _buildContentCard(
                              title: msgNormal!['title'],
                              type: 'message',
                              isPremiere: false,
                              coverImage: msgNormal!['cover_image'],
                              onTap: () => _handleContentTap(
                                msgNormal!,
                                () => _openSpotify(msgNormal!['url']),
                              ),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 30),
                  ]
                      .animate(interval: 100.ms)
                      .fadeIn(duration: 800.ms)
                      .slideY(begin: 0.2, end: 0, curve: Curves.easeOutQuad),
                ),
              ),
            ),
          ),
        ),

        // Interstitial Ad Overlay
        if (showingAd)
          Container(
            color: Colors.black.withOpacity(0.95),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "ANUNCIO PATROCINADO",
                    style: TextStyle(
                      color: Color(0xFFFCD34D),
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 30),
                  const CircularProgressIndicator(color: Color(0xFFFCD34D)),
                  const SizedBox(height: 30),
                  Text(
                    "Apoya nuestro ministerio...",
                    style: TextStyle(color: Colors.grey[400]),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Animated Premiere Badge with subtle pulse effect
class _PremiereBadge extends StatefulWidget {
  const _PremiereBadge();

  @override
  State<_PremiereBadge> createState() => _PremiereBadgeState();
}

class _PremiereBadgeState extends State<_PremiereBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.06).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _glowAnimation = Tween<double>(begin: 8.0, end: 16.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFFCD34D),
                  Color(0xFFFFE066),
                  Color(0xFFFCD34D)
                ],
              ),
              borderRadius: BorderRadius.circular(6),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFCD34D).withOpacity(0.7),
                  blurRadius: _glowAnimation.value,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.flash_on, size: 14, color: Colors.black),
                const SizedBox(width: 4),
                Text(
                  "ESTRENO",
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

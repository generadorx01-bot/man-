import 'package:flutter/material.dart';
import '../services/api_config.dart'; // Config API
import 'package:flutter/foundation.dart'; // Web check
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart'; // AdMob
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
  NativeAd? _nativeAd;
  bool _isNativeAdLoaded = false;
  RewardedAd? _rewardedAd;
  final String _nativeAdUnitId = 'ca-app-pub-3291559024809087/2663852316';

  final String _rewardedAdUnitId = 'ca-app-pub-3291559024809087/6535940295';
  // TODO: Replace with Real Banner ID
  final String _bannerAdUnitId = 'ca-app-pub-3291559024809087/9391605281';
  BannerAd? _bannerAd;
  bool _isBannerAdLoaded = false;

  // Current Verse State
  String currentVerse = "Todo lo puedo en Cristo que me fortalece.";
  String currentRef = "Filipenses 4:13";

  // Media State
  Map<String, dynamic>? latestYoutube;
  Map<String, dynamic>? latestSpotify;
  Map<String, dynamic>? latestMessage;

  // Navigation State
  int _currentIndex = 0;
  bool showingAd = false; // Placeholder for ad logic

  // Animation
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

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

    _loadDailyVerse();
    _fetchFromBackend();
    _checkSession();
    _loadAds();

    // Auto-update check
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) UpdateService.checkForUpdates(context);
    });
  }

  Future<void> _checkSession() async {
    final user = await _authService.getUserSession();
    if (mounted) {
      setState(() => _currentUser = user);
    }
  }

  @override
  void dispose() {
    _nativeAd?.dispose();

    _bannerAd?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _fadeController.dispose();
    super.dispose();
  }

  void _loadAds() {
    if (kIsWeb) return; // Disable ads on web
    _nativeAd = NativeAd(
      adUnitId: _nativeAdUnitId,
      factoryId: 'listTile',
      request: const AdRequest(),
      listener: NativeAdListener(
        onAdLoaded: (ad) {
          setState(() {
            _isNativeAdLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          print('NativeAd failed to load: $error');
        },
      ),
    )..load();

    RewardedAd.load(
        adUnitId: _rewardedAdUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            _rewardedAd = ad;
          },
          onAdFailedToLoad: (error) {
            print('RewardedAd failed to load: $error');
          },
        ));

    _bannerAd = BannerAd(
      adUnitId: _bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          setState(() {
            _isBannerAdLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          print('BannerAd failed to load: $error');
        },
      ),
    )..load();
  }

  void _showRewardedAd() {
    if (_rewardedAd != null) {
      _rewardedAd!.show(onUserEarnedReward: (ad, reward) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("¡Gracias por apoyar la app!")));
      });
      _rewardedAd = null;
      _loadAds(); // Reload
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("El anuncio aún no está listo. Intenta luego.")));
    }
  }

  Future<void> _fetchFromBackend() async {
    try {
      final response =
          await http.get(Uri.parse('${ApiConfig.baseUrl}/api/content'));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final List data = json['data'];

        Map<String, dynamic>? yt;
        Map<String, dynamic>? sp;
        Map<String, dynamic>? msg;

        // Find latest of each type
        for (var item in data) {
          final type = item['type'] as String? ?? 'youtube';
          if (type == 'youtube' && yt == null) yt = item;
          if (type == 'spotify' && sp == null) sp = item;
          if (type == 'message' && msg == null) msg = item;
          if (yt != null && sp != null && msg != null) break;
        }

        if (mounted) {
          setState(() {
            latestYoutube = yt;
            latestSpotify = sp;
            latestMessage = msg;
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching home data: $e");
    }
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
  void _handleContentTap(Map<String, dynamic> item, VoidCallback fallback) {
    final isPremiere = item['is_premiere'] == true;
    final coverImage = item['cover_image'];
    final title = item['title'] ?? 'Contenido';
    final url = item['url'] ?? '';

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
          ),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(opacity: animation, child: child);
          },
        ),
      );
    } else {
      fallback();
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
        height: 130, // Compact height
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
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
                            size: 14, color: Colors.black),
                        const SizedBox(width: 4),
                        Text(
                          "ESTRENO",
                          style: GoogleFonts.inter(
                            fontSize: 10,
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
                bottom: 16,
                left: 16,
                right: 80, // Space for play button
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      actionLabel,
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Colors.white.withOpacity(0.8),
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.outfit(
                        fontSize: 22,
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
                bottom: 16,
                right: 16,
                child: Container(
                  width: 50,
                  height: 50,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          // 0: Home Feed
          _buildHomeContent(),
          // 1: Bible Reader
          const BibleScreen(),
          // 2: Media Library
          const MediaScreen(),
          // 3: Channels
          // 3: Channels
          const ChannelsScreen(),
          // 4: Ads
          const AdsScreen(),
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
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home), label: "Inicio"),
            BottomNavigationBarItem(
                icon: Icon(Icons.menu_book), label: "Biblia"),
            BottomNavigationBarItem(
                icon: Icon(Icons.play_circle_filled), label: "Medios"),
            BottomNavigationBarItem(
                icon: Icon(Icons.subscriptions), label: "Canales"),
            BottomNavigationBarItem(
                icon: Icon(Icons.campaign), label: "Anuncios"),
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

                    const SizedBox(height: 30),

                    if (_isNativeAdLoaded && _nativeAd != null)
                      Container(
                        height: 72,
                        margin: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12),
                          border:
                              Border.all(color: Colors.white.withOpacity(0.1)),
                        ),
                        child: AdWidget(ad: _nativeAd!),
                      ),

                    const SizedBox(height: 10),

                    // Content Cards (Latest of EACH platform)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: [
                          if (latestYoutube != null)
                            _buildContentCard(
                              title: latestYoutube!['title'],
                              type: 'youtube',
                              isPremiere: latestYoutube!['is_premiere'] == true,
                              coverImage: latestYoutube!['cover_image'],
                              onTap: () => _handleContentTap(
                                latestYoutube!,
                                () => _playYoutube(latestYoutube!['url']),
                              ),
                            ),
                          if (latestSpotify != null)
                            _buildContentCard(
                              title: latestSpotify!['title'],
                              type: 'spotify',
                              isPremiere: latestSpotify!['is_premiere'] == true,
                              coverImage: latestSpotify!['cover_image'],
                              onTap: () => _handleContentTap(
                                latestSpotify!,
                                () => _openSpotify(latestSpotify!['url']),
                              ),
                            ),
                          if (latestMessage != null)
                            _buildContentCard(
                              title: latestMessage!['title'],
                              type: 'message',
                              isPremiere: latestMessage!['is_premiere'] == true,
                              coverImage: latestMessage!['cover_image'],
                              onTap: () => _handleContentTap(
                                latestMessage!,
                                () => _openSpotify(latestMessage!['url']),
                              ),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 40),

                    // Ad Banner Placeholder
                    if (_isBannerAdLoaded && _bannerAd != null)
                      SizedBox(
                        height: _bannerAd!.size.height.toDouble(),
                        width: _bannerAd!.size.width.toDouble(),
                        child: AdWidget(ad: _bannerAd!),
                      ),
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

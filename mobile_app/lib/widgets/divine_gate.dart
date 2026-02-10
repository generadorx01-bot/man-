import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kReleaseMode, kIsWeb;
import 'package:o3d/o3d.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'dart:math';

/// Standalone 3D gate screen.
/// Shows a random 3D object, user taps "ABRIR", watches rewarded ad,
/// then `onUnlock` is called and the screen pops.
class DivineGateScreen extends StatefulWidget {
  final VoidCallback onUnlock;

  const DivineGateScreen({
    super.key,
    required this.onUnlock,
  });

  @override
  State<DivineGateScreen> createState() => _DivineGateScreenState();
}

class _DivineGateScreenState extends State<DivineGateScreen> {
  // Real Ad Unit ID: ca-app-pub-3291559024809087/6535940295
  // Test ID: ca-app-pub-3940256099942544/5224354917
  final String _adUnitId = kReleaseMode
      ? 'ca-app-pub-3291559024809087/6535940295'
      : 'ca-app-pub-3940256099942544/5224354917';

  RewardedAd? _rewardedAd;
  bool _isAdLoaded = false;
  O3DController controller = O3DController();

  // 10 Divine 3D Models
  static final List<Map<String, String>> _allModels = [
    {
      'src':
          'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Models/master/2.0/Box/glTF-Binary/Box.glb',
      'name': 'Cofre de Tesoros',
      'prophecy': 'Haced tesoros en el cielo. (Mateo 6:20)'
    },
    {
      'src':
          'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Models/master/2.0/Lantern/glTF-Binary/Lantern.glb',
      'name': 'Lámpara de Fe',
      'prophecy': 'Lámpara es a mis pies tu palabra. (Salmos 119:105)'
    },
    {
      'src':
          'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Models/master/2.0/Duck/glTF-Binary/Duck.glb',
      'name': 'Creación Divina',
      'prophecy': 'Y vio Dios que era bueno. (Génesis 1:25)'
    },
    {
      'src':
          'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Models/master/2.0/DamagedHelmet/glTF-Binary/DamagedHelmet.glb',
      'name': 'Yelmo de Salvación',
      'prophecy': 'Y tomad el yelmo de la salvación. (Efesios 6:17)'
    },
    {
      'src':
          'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Models/master/2.0/Avocado/glTF-Binary/Avocado.glb',
      'name': 'Fruto del Espíritu',
      'prophecy': 'Mas el fruto del Espíritu es amor. (Gálatas 5:22)'
    },
    {
      'src':
          'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Models/master/2.0/BoomBox/glTF-Binary/BoomBox.glb',
      'name': 'Alabanza Sonora',
      'prophecy': 'Cantad alegres a Dios. (Salmos 81:1)'
    },
    {
      'src':
          'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Models/master/2.0/CesiumMan/glTF-Binary/CesiumMan.glb',
      'name': 'El Caminante',
      'prophecy': 'Enoc caminó con Dios. (Génesis 5:24)'
    },
    {
      'src':
          'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Models/master/2.0/Corset/glTF-Binary/Corset.glb',
      'name': 'Vestiduras Santas',
      'prophecy': 'Vestíos de toda la armadura de Dios. (Efesios 6:11)'
    },
    {
      'src':
          'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Models/master/2.0/WaterBottle/glTF-Binary/WaterBottle.glb',
      'name': 'Agua de Vida',
      'prophecy': 'El que bebiere del agua que yo le daré. (Juan 4:14)'
    },
    {
      'src':
          'https://raw.githubusercontent.com/KhronosGroup/glTF-Sample-Models/master/2.0/MetalRoughSpheres/glTF-Binary/MetalRoughSpheres.glb',
      'name': 'Perlas de Gran Precio',
      'prophecy':
          'El reino de los cielos es semejante a una perla. (Mateo 13:46)'
    },
  ];

  late Map<String, String> _currentModel;

  @override
  void initState() {
    super.initState();
    _currentModel = _allModels[Random().nextInt(_allModels.length)];
    if (!kIsWeb) {
      _loadRewardedAd();
    } else {
      // On web, AdMob is not available, skip ad
      setState(() => _isAdLoaded = true);
    }
  }

  void _loadRewardedAd() {
    RewardedAd.load(
      adUnitId: _adUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          debugPrint('✅ RewardedAd loaded.');
          setState(() {
            _rewardedAd = ad;
            _isAdLoaded = true;
          });
        },
        onAdFailedToLoad: (LoadAdError error) {
          debugPrint('❌ RewardedAd failed to load: $error');
          setState(() => _isAdLoaded = false);
        },
      ),
    );
  }

  void _showAdAndUnlock() {
    if (_rewardedAd == null) {
      debugPrint('Warning: Ad not loaded. Unlocking directly.');
      _unlock();
      return;
    }

    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (RewardedAd ad) {
        ad.dispose();
      },
      onAdFailedToShowFullScreenContent: (RewardedAd ad, AdError error) {
        debugPrint('Ad failed to show: $error');
        ad.dispose();
        _unlock();
      },
    );

    _rewardedAd!.setImmersiveMode(true);
    _rewardedAd!.show(
      onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
        debugPrint('🎁 Reward earned: ${reward.amount} ${reward.type}');
        _unlock();
      },
    );
  }

  /// Fallback for web where O3D doesn't render
  Widget _buildWebFallback() {
    final icons = [
      Icons.diamond_outlined,
      Icons.auto_awesome,
      Icons.church_outlined,
      Icons.water_drop_outlined,
      Icons.local_fire_department_outlined,
      Icons.shield_outlined,
      Icons.brightness_7_outlined,
      Icons.flare_outlined,
      Icons.star_outline_rounded,
      Icons.landscape_outlined,
    ];
    final icon = icons[Random().nextInt(icons.length)];

    return Center(
      child: Icon(
        icon,
        size: 180,
        color: const Color(0xFFFCD34D),
      )
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .scale(
              begin: const Offset(0.85, 0.85),
              end: const Offset(1.15, 1.15),
              duration: 2000.ms,
              curve: Curves.easeInOut)
          .shimmer(duration: 2500.ms, color: Colors.white.withOpacity(0.5)),
    );
  }

  void _unlock() {
    if (mounted) {
      Navigator.pop(context); // Pop the DivineGate screen
      widget
          .onUnlock(); // Execute the action (navigate to player, launch url, etc.)
    }
  }

  @override
  void dispose() {
    _rewardedAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. Mystical Background
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.0,
                colors: [
                  Color(0xFF2E1065),
                  Colors.black,
                ],
              ),
            ),
          ),

          // 2. Floating particles effect
          ...List.generate(20, (index) {
            final random = Random(index);
            return Positioned(
              left: random.nextDouble() * MediaQuery.of(context).size.width,
              top: random.nextDouble() * MediaQuery.of(context).size.height,
              child: Container(
                width: 3 + random.nextDouble() * 4,
                height: 3 + random.nextDouble() * 4,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFFCD34D)
                      .withOpacity(0.3 + random.nextDouble() * 0.4),
                ),
              )
                  .animate(onPlay: (c) => c.repeat(reverse: true))
                  .fadeIn(
                      duration:
                          Duration(milliseconds: 800 + random.nextInt(1200)))
                  .then()
                  .fadeOut(
                      duration:
                          Duration(milliseconds: 800 + random.nextInt(1200)))
                  .moveY(
                      begin: 0,
                      end: -20 - random.nextDouble() * 30,
                      duration:
                          Duration(milliseconds: 2000 + random.nextInt(2000))),
            );
          }),

          // 3. 3D Object
          Center(
            child: SizedBox(
              height: 350,
              width: double.infinity,
              child: kIsWeb
                  ? _buildWebFallback()
                  : O3D(
                      controller: controller,
                      src: _currentModel['src']!,
                      autoPlay: true,
                      autoRotate: true,
                      cameraControls: true,
                    ),
            ),
          ),

          // 4. Overlay UI
          Positioned(
            bottom: 80,
            left: 0,
            right: 0,
            child: Column(
              children: [
                // Title
                Text(
                  _currentModel['name']!,
                  style: GoogleFonts.cinzel(
                    color: const Color(0xFFFCD34D),
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      const Shadow(
                        blurRadius: 15,
                        color: Color(0xFFFCD34D),
                        offset: Offset(0, 0),
                      ),
                    ],
                  ),
                )
                    .animate(onPlay: (c) => c.repeat())
                    .shimmer(duration: 2500.ms, color: Colors.white),

                const SizedBox(height: 8),

                // Prophecy
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    _currentModel['prophecy']!,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      color: Colors.white70,
                      fontSize: 14,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Instruction
                Text(
                  "Toca para recibir el mensaje",
                  style: GoogleFonts.inter(
                    color: Colors.white54,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 20),

                // CTA Button
                GestureDetector(
                  onTap: () {
                    if (_isAdLoaded) {
                      _showAdAndUnlock();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Cargando experiencia divina..."),
                          backgroundColor: Color(0xFF2E1065),
                        ),
                      );
                      Future.delayed(const Duration(seconds: 2), _unlock);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 48, vertical: 16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFCD34D), Color(0xFFF59E0B)],
                      ),
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFCD34D).withOpacity(0.5),
                          blurRadius: 25,
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                    child: _isAdLoaded
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(Icons.lock_open,
                                  color: Colors.black, size: 22),
                              SizedBox(width: 10),
                              Text(
                                "ABRIR",
                                style: TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  letterSpacing: 2,
                                ),
                              ),
                            ],
                          )
                        : const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                                color: Colors.black, strokeWidth: 3),
                          ),
                  ),
                )
                    .animate()
                    .scale(duration: 600.ms, curve: Curves.easeInOut)
                    .then(delay: 300.ms)
                    .shake(hz: 3, curve: Curves.easeInOut),
              ],
            ),
          ),

          // 5. Close Button
          Positioned(
            top: 45,
            right: 20,
            child: IconButton(
              icon: const Icon(Icons.close, color: Colors.white54, size: 28),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    );
  }
}

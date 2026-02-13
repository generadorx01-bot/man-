import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kReleaseMode, kIsWeb;
// import 'package:o3d/o3d.dart'; // Removed 3D widget for native particles
import 'package:unity_ads_plugin/unity_ads_plugin.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons/lucide_icons.dart';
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
  // Unity Ads Placement ID
  final String _adPlacementId = 'Rewarded_Android';
  bool _isAdLoaded = false;
  // O3DController controller = O3DController(); // Removed

  // 10 Divine 3D Models
  // Divine Messages
  // Divine Messages with specific Icons
  static final List<Map<String, dynamic>> _allMessages = [
    {
      'name': 'Cofre de Tesoros',
      'prophecy': 'Haced tesoros en el cielo. (Mateo 6:20)',
      'icon': LucideIcons.gem,
      'file': 'cofre.png'
    },
    {
      'name': 'Lámpara de Fe',
      'prophecy': 'Lámpara es a mis pies tu palabra. (Salmos 119:105)',
      'icon': LucideIcons.lamp,
      'file': 'lampara.png'
    },
    {
      'name': 'Creación Divina',
      'prophecy': 'Y vio Dios que era bueno. (Génesis 1:25)',
      'icon': LucideIcons.globe,
      'file': 'creacion.png'
    },
    {
      'name': 'Yelmo de Salvación',
      'prophecy': 'Y tomad el yelmo de la salvación. (Efesios 6:17)',
      'icon': LucideIcons.shield,
      'file': 'yelmo.png'
    },
    {
      'name': 'Fruto del Espíritu',
      'prophecy': 'Mas el fruto del Espíritu es amor. (Gálatas 5:22)',
      'icon': LucideIcons.sprout,
      'file': 'fruto.png'
    },
    {
      'name': 'Alabanza Sonora',
      'prophecy': 'Cantad alegres a Dios. (Salmos 81:1)',
      'icon': LucideIcons.music,
      'file': 'alabanza.png'
    },
    {
      'name': 'El Caminante',
      'prophecy': 'Enoc caminó con Dios. (Génesis 5:24)',
      'icon': LucideIcons.footprints,
      'file': 'caminante.png'
    },
    {
      'name': 'Vestiduras Santas',
      'prophecy': 'Vestíos de toda la armadura de Dios. (Efesios 6:11)',
      'icon': LucideIcons.shirt,
      'file': 'vestiduras.png'
    },
    {
      'name': 'Agua de Vida',
      'prophecy': 'El que bebiere del agua que yo le daré. (Juan 4:14)',
      'icon': LucideIcons.droplets,
      'file': 'agua.png'
    },
    {
      'name': 'Perlas de Gran Precio',
      'prophecy':
          'El reino de los cielos es semejante a una perla. (Mateo 13:46)',
      'icon': LucideIcons.circleDot,
      'file': 'perla.png'
    },
  ];

  late Map<String, dynamic> _currentModel;

  @override
  void initState() {
    super.initState();
    super.initState();
    _currentModel = _allMessages[Random().nextInt(_allMessages.length)];
    if (!kIsWeb) {
      _loadAd();
      // Auto-enable after 3s if ad fails to load
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted && !_isAdLoaded) {
          setState(() => _isAdLoaded = true);
        }
      });
    } else {
      // On web, Ads not available, skip ad
      setState(() => _isAdLoaded = true);
    }
  }

  void _loadAd() {
    UnityAds.load(
      placementId: _adPlacementId,
      onComplete: (placementId) {
        debugPrint('✅ Unity Ad Loaded: $placementId');
        setState(() {
          _isAdLoaded = true;
        });
      },
      onFailed: (placementId, error, message) {
        debugPrint('❌ Unity Ad Failed: $placementId $error $message');
        setState(() => _isAdLoaded = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error Carga Anuncio: $error - $message'),
              backgroundColor: Colors.redAccent,
              duration: const Duration(seconds: 4),
            ),
          );
        }
      },
    );
  }

  void _showAdAndUnlock() {
    UnityAds.showVideoAd(
      placementId: _adPlacementId,
      onComplete: (placementId) {
        debugPrint('🎁 Video Ad Complete: $placementId');
        _unlock();
      },
      onFailed: (placementId, error, message) {
        debugPrint('❌ Video Ad Failed: $placementId $error $message');
        _unlock(); // Unlock anyway on error
      },
      onSkipped: (placementId) {
        debugPrint('⏩ Video Ad Skipped: $placementId');
        _unlock();
      },
    );
  }

  /// New Divine Visuals (Particles/Light) replacing 3D objects
  Widget _buildDivineVisuals() {
    return Center(
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 1. Core Glow (Pulsing)
          Container(
            width: 150,
            height: 150,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                    color: const Color(0xFFFCD34D).withOpacity(0.6),
                    blurRadius: 60,
                    spreadRadius: 20),
                BoxShadow(
                    color: Colors.white.withOpacity(0.4),
                    blurRadius: 30,
                    spreadRadius: 5),
              ],
            ),
          ).animate(onPlay: (c) => c.repeat(reverse: true)).scale(
              begin: const Offset(0.9, 0.9),
              end: const Offset(1.1, 1.1),
              duration: 2000.ms),

          // 2. Rotating Light Rays (Subtle - using Lucide Sun)
          Icon(LucideIcons.sun,
                  size: 300, color: const Color(0xFFFCD34D).withOpacity(0.08))
              .animate(onPlay: (c) => c.repeat())
              .rotate(duration: 20000.ms),

          Icon(LucideIcons.sparkles,
                  size: 220, color: const Color(0xFFFCD34D).withOpacity(0.15))
              .animate(onPlay: (c) => c.repeat())
              .rotate(duration: 15000.ms, begin: 0, end: -1),

          // 3. Central Emblem (Dynamic Image or Icon - MAIN FOCAL POINT)
          Image.asset(
            'assets/divine_icons/${_currentModel['file']}',
            width: 160,
            height: 160,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              // Fallback to Icon if image file is missing
              return Icon(
                _currentModel['icon'] as IconData,
                size: 140, // Increased size
                color: Colors.white,
                shadows: [
                  BoxShadow(
                    color: const Color(0xFFFCD34D).withOpacity(0.8),
                    blurRadius: 20,
                    spreadRadius: 5,
                  ),
                ],
              );
            },
          )
              .animate(onPlay: (c) => c.repeat(reverse: true))
              .shimmer(duration: 3000.ms, color: const Color(0xFFFCD34D))
              .scale(
                  begin: const Offset(1.0, 1.0),
                  end: const Offset(1.05, 1.05),
                  duration: 2000.ms),
        ],
      ),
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
                  ? _buildDivineVisuals()
                  : _buildDivineVisuals(), // Use divine visuals everywhere, replaced 3D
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
                  "Ver anuncio para desbloquear",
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

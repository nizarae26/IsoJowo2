import 'package:flutter/material.dart';
import 'package:isojowo_app/screens/pepak_battle_screen.dart';
import 'package:isojowo_app/screens/pengaturan_screen.dart';
import 'package:isojowo_app/screens/profil_screen.dart';
import 'package:isojowo_app/screens/gendhing_chill_screen.dart';
import 'aksara_lab_screen.dart';
import 'auto_alus_screen.dart';
import 'flash_jowo_screen.dart';
import 'njawi_look_screen.dart';
import 'login_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../theme/app_theme.dart'; // Import AppColors agar AppBar adaptif

class JowoColors {
  static const Color navyBg = Color(0xFF13324E);
  static const Color creamCard = Color(0xFFF9EAD7);
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final List<Map<String, dynamic>> menuData = [
    {'title': 'Njawi Look', 'image': 'assets/src/njawilook.png'},
    {'title': 'Aksara Lab', 'image': 'assets/src/aksaralab.png'},
    {'title': 'Pepak Battle', 'image': 'assets/src/pepakbattle.png'},
    {'title': 'Auto Alus', 'image': 'assets/src/autoalus.png'},
    {'title': 'Flash Jowo', 'image': 'assets/src/flashjowo.png'},
    {'title': 'Gendhing Chill', 'image': 'assets/src/gendingchill.png'},
  ];

  void _showGuestRestrictionDialog(BuildContext context, String title) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E4A6E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text(
          'Akses Terbatas',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Fitur "$title" membutuhkan akun untuk menyimpan progres Anda.\n\nSilakan Login atau Daftar terlebih dahulu untuk bermain!',
          style: const TextStyle(color: Colors.white70, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Nanti Saja', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC6964B),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
            child: const Text('Login Sekarang', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _navigateToScreen(BuildContext context, String title) {
    final user = Supabase.instance.client.auth.currentUser;
    final isGuest = user == null;
    
    // Fitur yang bebas diakses Guest
    final allowedForGuest = ['Flash Jowo', 'Gendhing Chill'];
    
    if (isGuest && !allowedForGuest.contains(title)) {
      _showGuestRestrictionDialog(context, title);
      return;
    }

    Widget targetScreen;
    switch (title) {
      case 'Njawi Look':
        targetScreen = const NjawiLookScreen();
        break;
      case 'Aksara Lab':
        targetScreen = const AksaraLabScreen();
        break;
      case 'Pepak Battle':
        targetScreen = const PepakBattleScreen();
        break;
      case 'Auto Alus':
        targetScreen = const AutoAlusScreen();
        break;
      case 'Flash Jowo':
        targetScreen = const FlashJowoScreen();
        break;
      case 'Gendhing Chill':
        targetScreen = const GendingChillScreen();
        break;
      default:
        return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => targetScreen)).then((result) {
      if (result is int && mounted) {
        setState(() => _selectedIndex = result);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      // FIX: Mengikuti scaffoldBackgroundColor dari tema agar mode light berubah krem/terang
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: GestureDetector(
          onTap: () => setState(() => _selectedIndex = 0),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'Iso',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colors.titleText,
                    fontSize: 22,
                  ),
                ),
                TextSpan(
                  text: 'Jowo',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFF6D1A5),
                    fontSize: 22,
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.notifications_none_rounded,
              color: colors.titleText,
            ),
            onPressed: () => setState(() => _selectedIndex = 1),
          ),
          IconButton(
            icon: Icon(Icons.account_circle, size: 30, color: colors.titleText),
            onPressed: () => setState(() => _selectedIndex = 2),
          ),
          IconButton(
            icon: Icon(Icons.settings_outlined, color: colors.titleText),
            onPressed: () => setState(() => _selectedIndex = 3),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          // Background batik diatur opasitasnya agar tidak mengotori text saat mode Light aktif
          Positioned.fill(
            child: Image.asset(
              'assets/src/background.png',
              fit: BoxFit.cover,
              opacity: AlwaysStoppedAnimation(isDark ? 0.8 : 0.04),
            ),
          ),
          Positioned.fill(
            child: Column(
              children: [
                SizedBox(
                  height: MediaQuery.of(context).padding.top + kToolbarHeight,
                ),
                Expanded(
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: [
                      // Index 0: Konten Utama Grid Menu
                      SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 20),
                            Container(
                              height: 210,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(20),
                                image: const DecorationImage(
                                  image: AssetImage(
                                    'assets/src/banner_wilujeng.png',
                                  ),
                                  fit: BoxFit.fill,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.3),
                                    blurRadius: 10,
                                    offset: const Offset(0, 5),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 20),
                            GridView.builder(
                              padding: const EdgeInsets.only(bottom: 20),
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 15,
                                    mainAxisSpacing: 15,
                                    childAspectRatio: 1.0,
                                  ),
                              itemCount: menuData.length,
                              itemBuilder: (context, index) {
                                final title = menuData[index]['title']
                                    .toString();
                                return InkWell(
                                  onTap: () =>
                                      _navigateToScreen(context, title),
                                  borderRadius: BorderRadius.circular(25),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: JowoColors.creamCard,
                                      borderRadius: BorderRadius.circular(25),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Image.asset(
                                          menuData[index]['image'],
                                          width: 60,
                                          height: 60,
                                          fit: BoxFit.contain,
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          title,
                                          style: const TextStyle(
                                            color: JowoColors.navyBg,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      // Index 1: Notifikasi
                      ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: colors.cardBackground,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.black, width: 1.5),
                              boxShadow: const [
                                BoxShadow(color: Colors.black, offset: Offset(4, 4), blurRadius: 0),
                              ],
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.celebration_rounded, color: Color(0xFFC6964B), size: 32),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Sugeng Rawuh!',
                                        style: TextStyle(
                                          color: colors.cardText,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Selamat datang di aplikasi IsoJowo! Mari belajar bahasa dan budaya Jawa dengan cara yang menyenangkan bersama-sama.',
                                        style: TextStyle(
                                          color: colors.cardText,
                                          height: 1.5,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'Oleh Tim Developer',
                                        style: TextStyle(
                                          color: colors.cardText.withOpacity(0.6),
                                          fontSize: 12,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const ProfilScreen(),
                      const PengaturanScreen(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton.extended(
        onPressed: () {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              backgroundColor: colors.cardBackground,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              title: Text('Misi Harian', style: TextStyle(color: colors.cardText, fontWeight: FontWeight.bold)),
              content: Text(
                'Fitur Misi Harian sedang dalam pengembangan. Nantikan segera berbagai misi berhadiah XP!',
                style: TextStyle(color: colors.cardText, height: 1.5),
              ),
              actions: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFC6964B),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Tutup', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          );
        },
        backgroundColor: const Color(0xFFC6964B),
        icon: const Icon(Icons.stars_rounded, color: Colors.white),
        label: const Text('Misi', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ) : null,
    );
  }
}

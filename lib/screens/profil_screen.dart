import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'login_screen.dart';

class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  Map<String, dynamic>? _profileData;
  bool _isLoading = true;
  StreamSubscription? _profileSubscription;

  @override
  void initState() {
    super.initState();
    _listenToProfile();
  }

  void _listenToProfile() {
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      _profileSubscription = Supabase.instance.client
          .from('profiles')
          .stream(primaryKey: ['id'])
          .eq('id', user.id)
          .listen((data) {
        if (mounted && data.isNotEmpty) {
          setState(() {
            _profileData = data.first;
            _isLoading = false;
          });
        }
      }, onError: (error) {
        if (mounted) setState(() => _isLoading = false);
      });
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _profileSubscription?.cancel();
    super.dispose();
  }

  Future<void> _fetchProfile() async {
    // Dummy method agar widget.onEditSuccess() di bawah tidak error
  }

  Future<void> _manualRefresh() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      try {
        final data = await Supabase.instance.client
            .from('profiles')
            .select()
            .eq('id', user.id)
            .single();
        if (mounted) {
          setState(() {
            _profileData = data;
          });
        }
      } catch (_) {}
    }
  }

  Future<void> _logout() async {
    await Supabase.instance.client.auth.signOut();
    if (mounted) {
      Navigator.of(context, rootNavigator: true).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor =
        isDark ? const Color(0xFFEBDECE) : const Color(0xFF13324E);

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFFC6964B)));
    }

    final fullName = _profileData?['full_name'] ?? 'Tamu (Belum Login)';
    final level = _profileData?['level'] ?? 1;
    final xpPercent = _profileData?['xp_percent'] ?? 0;
    final skorPepakBattle = _profileData?['skor_pepak_battle'] ?? 0;
    final aksaraTertulis = _profileData?['aksara_tertulis'] ?? 0;
    final koleksiNjawiLook = _profileData?['koleksi_njawi_look'] ?? 0;
    final avatarUrl = _profileData?['avatar_url'];

    final isGuest = Supabase.instance.client.auth.currentUser == null;

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: Image.asset(
            'assets/src/background.png',
            fit: BoxFit.cover,
            opacity: AlwaysStoppedAnimation(isDark ? 0.8 : 0.04),
          ),
        ),
        RefreshIndicator(
          onRefresh: _manualRefresh,
          color: const Color(0xFFC6964B),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _ProfileAvatar(avatarUrl: avatarUrl),
                const SizedBox(height: 18),
                Text(
                  fullName,
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    color: primaryTextColor,
                    letterSpacing: -1.6,
                    shadows: const [
                      Shadow(color: Colors.black, blurRadius: 2),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                _LevelBar(level: level, xpPercent: xpPercent),
                const SizedBox(height: 16),
                _StatCardsRow(
                  skorPepakBattle: skorPepakBattle,
                  aksaraTertulis: aksaraTertulis,
                  koleksiNjawiLook: koleksiNjawiLook,
                ),
                const SizedBox(height: 28),
                _AchievementsSection(
                  level: level,
                  aksaraTertulis: aksaraTertulis,
                  skorPepakBattle: skorPepakBattle,
                ),
                const SizedBox(height: 28),
                if (!isGuest) ...[
                  _EditProfilButton(
                    currentName: fullName,
                    currentAvatarUrl: avatarUrl,
                    onEditSuccess: _fetchProfile,
                  ),
                  const SizedBox(height: 12),
                ],
                _LogoutButton(onLogout: _logout, isGuest: isGuest),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  final String? avatarUrl;
  const _ProfileAvatar({this.avatarUrl});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 168,
      height: 168,
      decoration: BoxDecoration(
        color: const Color(0xFF1E4A6E),
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0xFFC6964B), width: 4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.45),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipOval(
        child: avatarUrl != null && avatarUrl!.isNotEmpty
            ? Image.network(
                avatarUrl!,
                fit: BoxFit.cover,
                loadingBuilder: (_, child, progress) => progress == null
                    ? child
                    : const Center(
                        child: CircularProgressIndicator(color: Color(0xFFC6964B), strokeWidth: 2)),
                errorBuilder: (_, __, ___) => const Icon(Icons.person_rounded, size: 72, color: Color(0xFFC6964B)),
              )
            : const Icon(Icons.person_rounded, size: 72, color: Color(0xFFC6964B)),
      ),
    );
  }
}

class _LevelBar extends StatelessWidget {
  final int level;
  final int xpPercent;
  const _LevelBar({required this.level, required this.xpPercent});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark ? Colors.white : const Color(0xFF13324E);
    final trackColor = isDark ? Colors.white.withOpacity(0.30) : const Color(0x3313324E);
    final percentVal = (xpPercent.clamp(0, 100)) / 100.0;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Level $level', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: primaryTextColor)),
            Text('${xpPercent}%', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: primaryTextColor)),
          ],
        ),
        const SizedBox(height: 8),
        Stack(
          children: [
            Container(height: 5, decoration: BoxDecoration(color: trackColor, borderRadius: BorderRadius.circular(26))),
            FractionallySizedBox(
              widthFactor: percentVal,
              child: Container(height: 5, decoration: BoxDecoration(color: const Color(0xFFFF8121), borderRadius: BorderRadius.circular(26))),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCardsRow extends StatelessWidget {
  final int skorPepakBattle;
  final int aksaraTertulis;
  final int koleksiNjawiLook;

  const _StatCardsRow({
    required this.skorPepakBattle,
    required this.aksaraTertulis,
    required this.koleksiNjawiLook,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _StatCard(label: 'Skor\nPepak Battle', value: '$skorPepakBattle', icon: const Icon(Icons.monetization_on_rounded, color: Color(0xFFC6964B), size: 20))),
        const SizedBox(width: 10),
        Expanded(child: _StatCard(label: 'Aksara\nTertulis', value: '$aksaraTertulis', icon: const Icon(Icons.draw_rounded, color: Color(0xFFC6964B), size: 20))),
        const SizedBox(width: 10),
        Expanded(child: _StatCard(label: 'Koleksi\nNjawi Look', value: '$koleksiNjawiLook', icon: const Icon(Icons.content_paste_rounded, color: Color(0xFFC6964B), size: 20))),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Widget icon;
  const _StatCard({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF9EAD7),
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [BoxShadow(color: Color(0xFF000000), blurRadius: 9.2, offset: Offset(3, 3))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black, height: 1.3)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [icon, const SizedBox(width: 3), Flexible(child: Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.black)))],
          ),
        ],
      ),
    );
  }
}

class _AchievementsSection extends StatelessWidget {
  final int level;
  final int aksaraTertulis;
  final int skorPepakBattle;

  const _AchievementsSection({
    required this.level,
    required this.aksaraTertulis,
    required this.skorPepakBattle,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sectionTextColor = isDark ? const Color(0xFFF3EDE7) : const Color(0xFF13324E);

    final badges = [
      _BadgeData(
        label: 'Aksara\nMaster', 
        imageUrl: 'https://api.builder.io/api/v1/image/assets/TEMP/fa6e2f348b861e6ad14b7ee3dbefbd8d9c81855c?width=160',
        isUnlocked: aksaraTertulis >= 50,
      ),
      _BadgeData(
        label: 'Pepak\nWarrior', 
        imageUrl: 'https://api.builder.io/api/v1/image/assets/TEMP/f8981ba2bd4bfdde544ea3d8f60777707ee1631c?width=160',
        isUnlocked: skorPepakBattle >= 500,
      ),
      _BadgeData(
        label: 'Pepak\nMaster', 
        imageUrl: 'https://api.builder.io/api/v1/image/assets/TEMP/edb1ae2179ef8778b7311377e015290bf4efedd3?width=160',
        isUnlocked: skorPepakBattle >= 2000,
      ),
      _BadgeData(
        label: 'Macapat\nLover', 
        imageUrl: 'https://api.builder.io/api/v1/image/assets/TEMP/7ddf42ae7e276da3f1ed9dc9d0e67a0e04a39a5c?width=160',
        isUnlocked: level >= 5,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Lencana Pencapaian', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: sectionTextColor, letterSpacing: -1.0, shadows: const [Shadow(color: Colors.black, blurRadius: 2)])),
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: badges.map((badge) => _BadgeWidget(badge: badge)).toList()),
      ],
    );
  }
}

class _BadgeData {
  final String label;
  final String imageUrl;
  final bool isUnlocked;
  const _BadgeData({required this.label, required this.imageUrl, this.isUnlocked = false});
}

class _BadgeWidget extends StatelessWidget {
  final _BadgeData badge;
  const _BadgeWidget({required this.badge});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final badgeTextColor = isDark ? const Color(0xFFF3EDE7) : const Color(0xFF13324E);

    return Column(
      children: [
        Container(
          width: 74,
          height: 74,
          decoration: BoxDecoration(
            shape: BoxShape.circle, 
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(badge.isUnlocked ? 0.35 : 0.1), 
                blurRadius: 8, 
                offset: const Offset(2, 3)
              )
            ]
          ),
          child: ClipOval(
            child: ColorFiltered(
              colorFilter: badge.isUnlocked
                  ? const ColorFilter.mode(Colors.transparent, BlendMode.multiply)
                  : const ColorFilter.matrix(<double>[
                      0.2126, 0.7152, 0.0722, 0, 0,
                      0.2126, 0.7152, 0.0722, 0, 0,
                      0.2126, 0.7152, 0.0722, 0, 0,
                      0,      0,      0,      1, 0,
                    ]), // Grayscale filter
              child: Opacity(
                opacity: badge.isUnlocked ? 1.0 : 0.4,
                child: Image.network(
                  badge.imageUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: const Color(0xFF1E4A6E),
                    child: Icon(
                      badge.isUnlocked ? Icons.emoji_events_rounded : Icons.lock_rounded, 
                      color: badge.isUnlocked ? const Color(0xFFC6964B) : Colors.grey, 
                      size: 36
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          badge.label, 
          textAlign: TextAlign.center, 
          style: TextStyle(
            fontSize: 13, 
            fontWeight: FontWeight.w600, 
            color: badge.isUnlocked ? badgeTextColor : Colors.grey, 
            letterSpacing: -0.28, 
            height: 1.3
          )
        ),
      ],
    );
  }
}

class _EditProfilButton extends StatelessWidget {
  final String currentName;
  final String? currentAvatarUrl;
  final VoidCallback onEditSuccess;

  const _EditProfilButton({
    required this.currentName,
    this.currentAvatarUrl,
    required this.onEditSuccess,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (dialogContext) => _EditProfilDialog(
            currentName: currentName,
            currentAvatarUrl: currentAvatarUrl,
            onEditSuccess: onEditSuccess,
          ),
        );
      },
      child: Container(
        width: double.infinity,
        height: 50,
        decoration: BoxDecoration(
          color: const Color(0xFFC6964B),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black, width: 1),
          boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(2, 2), blurRadius: 0)],
        ),
        child: const Center(child: Text('Edit Profil', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Color(0xFFF3EDE7), letterSpacing: -1.2))),
      ),
    );
  }
}

class _EditProfilDialog extends StatefulWidget {
  final String currentName;
  final String? currentAvatarUrl;
  final VoidCallback onEditSuccess;

  const _EditProfilDialog({
    required this.currentName,
    this.currentAvatarUrl,
    required this.onEditSuccess,
  });

  @override
  State<_EditProfilDialog> createState() => _EditProfilDialogState();
}

class _EditProfilDialogState extends State<_EditProfilDialog> {
  late TextEditingController _nameController;
  bool _isLoading = false;
  XFile? _newAvatarFile;
  Uint8List? _newAvatarBytes;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.currentName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _newAvatarFile = image;
        _newAvatarBytes = bytes;
      });
    }
  }

  Future<void> _updateProfile() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    setState(() => _isLoading = true);

    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user != null) {
        String? uploadedUrl;

        // Upload foto profil jika ada
        if (_newAvatarFile != null && _newAvatarBytes != null) {
          final fileExt = _newAvatarFile!.name.split('.').last;
          final fileName = '${user.id}_${DateTime.now().millisecondsSinceEpoch}.$fileExt';

          await Supabase.instance.client.storage.from('avatars').uploadBinary(
            fileName,
            _newAvatarBytes!,
            fileOptions: FileOptions(contentType: 'image/$fileExt', upsert: true),
          );
          uploadedUrl = Supabase.instance.client.storage.from('avatars').getPublicUrl(fileName);
        }

        // Update data ke tabel profiles
        final updateData = {
          'full_name': name,
          'updated_at': DateTime.now().toIso8601String(),
        };
        if (uploadedUrl != null) {
          updateData['avatar_url'] = uploadedUrl;
        }

        await Supabase.instance.client.from('profiles').update(updateData).eq('id', user.id);

        if (mounted) {
          Navigator.pop(context); // Tutup dialog
          widget.onEditSuccess(); // Refresh profil
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Profil sukses dianyari!')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        // Tampilkan pesan error yang sesungguhnya agar kita tahu masalah aslinya
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF1E4A6E),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      title: const Text('Owah Profil', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: _pickImage,
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: const Color(0xFF13324E),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFC6964B), width: 2),
                  ),
                  child: ClipOval(
                    child: _newAvatarBytes != null
                        ? Image.memory(_newAvatarBytes!, fit: BoxFit.cover)
                        : (widget.currentAvatarUrl != null && widget.currentAvatarUrl!.isNotEmpty
                            ? Image.network(widget.currentAvatarUrl!, fit: BoxFit.cover)
                            : const Icon(Icons.person, size: 40, color: Color(0xFFC6964B))),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Color(0xFFC6964B),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _nameController,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: "Jeneng Lengkap Anyar",
              hintStyle: const TextStyle(color: Colors.white54),
              filled: true,
              fillColor: const Color(0xFF13324E),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal', style: TextStyle(color: Colors.white70)),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFC6964B),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: _isLoading ? null : _updateProfile,
          child: _isLoading
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : const Text('Simpen', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

class _LogoutButton extends StatelessWidget {
  final VoidCallback onLogout;
  final bool isGuest;
  const _LogoutButton({required this.onLogout, this.isGuest = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onLogout,
      child: Container(
        width: double.infinity,
        height: 50,
        decoration: BoxDecoration(
          color: isGuest ? const Color(0xFFC6964B) : Colors.redAccent.withOpacity(0.9),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black, width: 1),
          boxShadow: const [BoxShadow(color: Colors.black, offset: Offset(2, 2), blurRadius: 0)],
        ),
        child: Center(
          child: Text(
            isGuest ? 'Masuk / Daftar' : 'Keluar', 
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: -1.2)
          )
        ),
      ),
    );
  }
}
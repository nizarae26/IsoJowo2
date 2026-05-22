import 'dart:convert';
import 'dart:typed_data';

import 'package:universal_html/js.dart' as js; // FIX: Menggunakan jembatan universal agar aman di Android & Web
import 'dart:io' show Platform; // AMAN: Untuk membaca ekosistem mobile OS

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb; // Deteksi runtime platform (Web vs Mobile)
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart'; // Library penyimpan galeri mobile
import 'package:image/image.dart' as img;

// SET KE false JIKA INGIN MENGGUNAKAN API KEY GEMINI ASLI KAMU
const bool _kUseMockAI = false;

// ---------------------------------------------------------------------------
// Daftar API Key Stability AI (Akan dipilih secara acak untuk menghindari limit)
// ---------------------------------------------------------------------------
const List<String> _kStabilityApiKeys = [
  'sk-89mURIR44cvmxMzQrS40V6wShAnfqF9lNNWtcgF7Xvgnzmca', // Key 1 (Mungkin sudah habis)
  'sk-G4NlVYF6hA0erSacFPNp30gHAPW242ukVaeU55NP5l9dOcUc',
  'sk-pOADLtNKmlVVtbnsoXktMBXnhEdAvDHNL8cARdXbiDAh8n8A',
  'sk-wpixmmdA7LTv9zJU2COPJwJq3oLiI5fEAl7InDhb6ZLw1Gc8',
  'sk-VvpSTPpOU3PfE9OE0RklW3JfqeF81gWkYr2UCZsiAaFEEexT',
];

const String _kStabilityEndpoint =
    'https://api.stability.ai/v1/generation/stable-diffusion-xl-1024-v1-0/image-to-image';

const String _kTransformPrompt =
    'Transform this person in the photo to wear authentic traditional Javanese '
    'cultural clothing. For a man, dress them in a batik shirt (baju batik), '
    'blangkon (traditional Javanese head cover), and jarik (batik sarong). '
    'For a woman, dress them in a kebaya with batik jarik, and add sanggul '
    '(traditional Javanese hair bun) with accessories like a flower ornament. '
    'Keep the person\'s face and identity clearly visible and realistic. '
    'The background should reflect a Javanese cultural atmosphere. '
    'Make the result look natural, beautiful, and photorealistic.';

// ---------------------------------------------------------------------------

class NjawiLookScreen extends StatefulWidget {
  const NjawiLookScreen({super.key});

  @override
  State<NjawiLookScreen> createState() => _NjawiLookScreenState();
}

class _NjawiLookScreenState extends State<NjawiLookScreen> {
  final ImagePicker _picker = ImagePicker();
  final _supabaseClient = Supabase.instance.client;

  XFile? _selectedImage;
  Uint8List? _selectedImageBytes;
  Uint8List? _resultImageBytes;
  String? _resultImageUrl;
  bool _isLoading = false;
  bool _isDownloading = false; // Indikator progress download gambar
  String? _errorMessage;

  // ---------- Pick image ----------

  Future<void> _pickFromCamera() async {
    setState(() {
      _resultImageBytes = null;
      _resultImageUrl = null;
      _errorMessage = null;
    });
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.camera,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (file != null) {
        final bytes = await file.readAsBytes();
        setState(() {
          _selectedImage = file;
          _selectedImageBytes = bytes;
        });
      }
    } catch (e) {
      setState(() => _errorMessage = 'Gagal buka kamera: $e');
    }
  }

  Future<void> _pickFromGallery() async {
    setState(() {
      _resultImageBytes = null;
      _resultImageUrl = null;
      _errorMessage = null;
    });
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
      );
      if (file != null) {
        final bytes = await file.readAsBytes();
        setState(() {
          _selectedImage = file;
          _selectedImageBytes = bytes;
        });
      }
    } catch (e) {
      setState(() => _errorMessage = 'Gagal pilih foto: $e');
    }
  }

  // ---------- Gemini AI transform & Supabase Pipeline ----------

  Future<void> _incrementKoleksiNjawiLook() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      try {
        final res = await Supabase.instance.client
            .from('profiles')
            .select('koleksi_njawi_look, level, xp_percent')
            .eq('id', user.id)
            .single();
        final current = res['koleksi_njawi_look'] as int? ?? 0;
        int level = res['level'] as int? ?? 1;
        int xp = res['xp_percent'] as int? ?? 0;

        // Tambah XP untuk generasi AI njawi look (misal 20 XP)
        xp += 20;
        while (xp >= 100) {
          level += 1;
          xp -= 100;
        }

        await Supabase.instance.client
            .from('profiles')
            .update({
              'koleksi_njawi_look': current + 1,
              'level': level,
              'xp_percent': xp,
            })
            .eq('id', user.id);
      } catch (_) {}
    }
  }

  Future<void> _transformWithAI() async {
    if (_selectedImage == null || _selectedImageBytes == null) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _resultImageUrl = null;
    });

    if (_kUseMockAI) {
      await Future.delayed(const Duration(seconds: 2));

      final mockUrl =
          'https://images.unsplash.com/photo-1607604276583-eef5d076aa5f?w=512&auto=format&fit=crop&q=80';
      final mockText =
          "Matur nuwun! Hasil analisis foto nuduhake yen sampeyan cocok banget nganggo Baju Beskap Jawi jangkep kaliyan Blangkon Motif Gajah Oling.";

      try {
        await _supabaseClient.from('njawi_look').insert({
          'text_result': mockText,
          'image_url': mockUrl,
        });
        await _incrementKoleksiNjawiLook();

        final List<dynamic> responseData = await _supabaseClient
            .from('njawi_look')
            .select('text_result, image_url')
            .order('created_at', ascending: false)
            .limit(1);

        if (responseData.isNotEmpty) {
          setState(() {
            _isLoading = false;
            _resultImageUrl = responseData.first['image_url'] as String?;
          });
        }
      } catch (e) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Gagal sinkronisasi database Supabase: $e';
        });
        return;
      }

      if (mounted && _errorMessage == null) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Supabase Cloud Success'),
            content: const Text(
              "Data hasil transformasi wis kasil dilebokake nang database Supabase lan ditarik maneh menyang bingkai polaroid.",
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
      return;
    }

    try {
      // Proses resize / crop agar berdimensi tepat 1024x1024 (syarat mutlak SDXL)
      Uint8List finalBytes = _selectedImageBytes!;
      final originalImage = img.decodeImage(finalBytes);
      if (originalImage != null) {
        final int size = originalImage.width < originalImage.height ? originalImage.width : originalImage.height;
        final int x = (originalImage.width - size) ~/ 2;
        final int y = (originalImage.height - size) ~/ 2;
        
        final img.Image croppedImage = img.copyCrop(originalImage, x: x, y: y, width: size, height: size);
        final img.Image resizedImage = img.copyResize(croppedImage, width: 1024, height: 1024);
        
        finalBytes = img.encodeJpg(resizedImage, quality: 95);
      }

      // Pilih API Key secara acak dari daftar (Load Balancing ala mahasiswa)
      final activeApiKey = _kStabilityApiKeys[DateTime.now().millisecond % _kStabilityApiKeys.length];

      var request = http.MultipartRequest('POST', Uri.parse(_kStabilityEndpoint));
      request.headers.addAll({
        'Accept': 'application/json',
        'Authorization': 'Bearer $activeApiKey',
      });
      
      request.fields['init_image_mode'] = 'IMAGE_STRENGTH';
      request.fields['image_strength'] = '0.35'; // Semakin kecil semakin banyak AI memodifikasi bajunya
      request.fields['text_prompts[0][text]'] = _kTransformPrompt;
      request.fields['text_prompts[0][weight]'] = '1.0';
      request.fields['cfg_scale'] = '7';
      request.fields['samples'] = '1';
      request.fields['steps'] = '30';
      
      request.files.add(
        http.MultipartFile.fromBytes(
          'init_image',
          finalBytes,
          filename: _selectedImage!.name.isNotEmpty ? _selectedImage!.name : 'image.png',
        ),
      );
      
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final artifacts = json['artifacts'] as List?;
        if (artifacts != null && artifacts.isNotEmpty) {
          final base64Result = artifacts.first['base64'] as String?;
          if (base64Result != null) {
            final resultBytes = base64Decode(base64Result);

            // Karena kita menggunakan Base64 Bytes dari AI, kita tampilkan langsung.
            // Untuk menyimpan ke Supabase, kamu perlu upload resultBytes ini ke Supabase Storage terlebih dahulu.
            await _incrementKoleksiNjawiLook();

            if (mounted) {
              setState(() {
                _resultImageBytes = resultBytes;
                _errorMessage = null;
              });

              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Transformasi Sukses!'),
                  content: const Text('Foto Njawi Look kamu sudah jadi dan diterapkan di bingkai!'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            }
            return;
          }
        }
      } else {
        if (response.statusCode == 401 || response.statusCode == 403) {
          setState(() => _errorMessage = 'Salah satu API Key Stability habis limit atau tidak valid. Silakan coba klik tombol lagi untuk menggunakan key lain.');
        } else {
          setState(() => _errorMessage = 'API Error: ${response.statusCode} - ${response.body}');
        }
      }
    } catch (e) {
      setState(() => _errorMessage = 'Terjadi error internal: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  // ---------- FIX UTAMA: Fungsi Download Pintar Berbasis Deteksi Platform OS ----------
  Future<void> _downloadImageFile() async {
    if (_resultImageUrl == null) return;

    setState(() {
      _isDownloading = true;
      _errorMessage = null;
    });

    try {
      // 1. Download data biner asli gambar dari Cloud CDN (Berlaku untuk Web & Mobile)
      final response = await http.get(Uri.parse(_resultImageUrl!));
      final Uint8List bytes = response.bodyBytes;

      if (kIsWeb) {
        // --- ARCHITECTURE A: RUNNING ON BROWSERS (Web JavaScript Base64 Injection) ---
        final base64Bytes = base64Encode(bytes);
        js.context.callMethod('eval', [
          '''
          var link = document.createElement('a');
          link.href = 'data:image/jpeg;base64,$base64Bytes';
          link.download = 'njawi_look_${DateTime.now().millisecondsSinceEpoch}.jpg';
          document.body.appendChild(link);
          link.click();
          document.body.removeChild(link);
        ''',
        ]);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Gambar kasil diunduh menyang folder Downloads!'),
            ),
          );
        }
      } else {
        // --- ARCHITECTURE B: RUNNING ON MOBILE DEVICES (Android & iOS Gallery Stream) ---
        final result = await ImageGallerySaverPlus.saveImage(
          bytes,
          quality: 100,
          name: "njawi_look_${DateTime.now().millisecondsSinceEpoch}",
        );

        if (mounted) {
          if (result != null && result['isSuccess'] == true) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Gambar kasil disimpen langsung ing Galeri HP! 📸',
                ),
              ),
            );
          } else {
            setState(
              () => _errorMessage = 'Gagal menyimpan berkas ke galeri ponsel.',
            );
          }
        }
      }
    } catch (e) {
      setState(() => _errorMessage = 'Gagal memproses pengunduhan: $e');
    } finally {
      setState(() => _isDownloading = false);
    }
  }

  void _resetAll() {
    setState(() {
      _selectedImage = null;
      _selectedImageBytes = null;
      _resultImageBytes = null;
      _resultImageUrl = null;
      _errorMessage = null;
    });
  }

  // ---------- Build ----------

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryTextColor = isDark ? Colors.white : const Color(0xFF13324E);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: primaryTextColor),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(
              Icons.notifications_none_rounded,
              color: primaryTextColor,
            ),
            onPressed: () => Navigator.pop(context, 1),
          ),
          IconButton(
            icon: Icon(Icons.account_circle, size: 30, color: primaryTextColor),
            onPressed: () => Navigator.pop(context, 2),
          ),
          IconButton(
            icon: Icon(Icons.settings_outlined, color: primaryTextColor),
            onPressed: () => Navigator.pop(context, 3),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Decorative background
          Opacity(
            opacity: isDark ? 0.8 : 0.04,
            child: Image.asset(
              'assets/src/background.png',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                // ── Title & Subtitle ─────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: 'Njawi ',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFF6D1A5),
                              ),
                            ),
                            TextSpan(
                              text: 'Look',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: primaryTextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                        const SizedBox(height: 6),
                        Text(
                          'Upload fotomu dan biarkan AI yang merubah foto kamu jadi nuansa Jawa paling otentik.',
                          style: TextStyle(
                            fontSize: 13,
                            color: primaryTextColor,
                            height: 1.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 18),
                          Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            _SourceButton(
                              label: 'Kamera',
                              icon: Icons.camera_alt_outlined,
                              filled: true,
                              onTap: _pickFromCamera,
                            ),
                            _SourceButton(
                              label: 'Upload Foto',
                              icon: Icons.upload_outlined,
                              filled: false,
                              onTap: _pickFromGallery,
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Center(
                          child: _PolaroidFrame(
                            selectedFile: _selectedImage,
                            selectedImageBytes: _selectedImageBytes,
                            resultBytes: _resultImageBytes,
                            resultImageUrl: _resultImageUrl,
                            isLoading: _isLoading,
                            onShutter: _selectedImage == null
                                ? _pickFromCamera
                                : null,
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (_errorMessage != null)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFECEC),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.red.shade300),
                            ),
                            child: Text(
                              _errorMessage!,
                              style: TextStyle(
                                color: Colors.red.shade800,
                                fontSize: 13,
                              ),
                            ),
                          ),

                        // ---- Action Buttons Terintegrasi Cross-Platform Download ----
                        if (_selectedImage != null && !_isLoading) ...[
                          const SizedBox(height: 16),
                          if (_resultImageUrl == null && _resultImageBytes == null)
                            _TransformButton(onTap: _transformWithAI)
                          else
                            Column(
                              children: [
                                _TransformButton(
                                  label: 'Transform Ulang',
                                  onTap: _transformWithAI,
                                ),
                                const SizedBox(height: 12),
                                // PENYUNTIKAN TOMBOL UNDUH HYBRID MULTIPLATFORM
                                _DownloadButton(
                                  onTap: _downloadImageFile,
                                  isLoading: _isDownloading,
                                ),
                                const SizedBox(height: 12),
                                _OutlineButton(
                                  label: 'Mulai Ulang',
                                  onTap: _resetAll,
                                ),
                              ],
                            ),
                        ],
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Polaroid Frame Widget
// ---------------------------------------------------------------------------
class _PolaroidFrame extends StatelessWidget {
  final XFile? selectedFile;
  final Uint8List? selectedImageBytes;
  final Uint8List? resultBytes;
  final String? resultImageUrl;
  final bool isLoading;
  final VoidCallback? onShutter;

  const _PolaroidFrame({
    this.selectedFile,
    required this.selectedImageBytes,
    required this.resultBytes,
    this.resultImageUrl,
    required this.isLoading,
    this.onShutter,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFD9D9D9),
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: Colors.black, blurRadius: 9, offset: Offset(3, 3)),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final double concreteWidth = constraints.maxWidth;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  width: concreteWidth,
                  height: 280,
                  color: Colors.black,
                  child: _buildImageContent(concreteWidth),
                ),
              ),
              const SizedBox(height: 12),
              if (resultImageUrl != null || resultBytes != null)
                const Text(
                  'Tampilan Njawi kamu siap!',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                )
              else if (isLoading)
                const Column(
                  children: [
                    SizedBox(
                      width: 36,
                      height: 36,
                      child: CircularProgressIndicator(
                        color: Color(0xFFFF8121),
                        strokeWidth: 3,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'AI lagi ngubah ke nuansa Jawa...',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                )
              else if (onShutter != null)
                GestureDetector(
                  onTap: onShutter,
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF8121),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.black),
                      boxShadow: const [
                        BoxShadow(color: Colors.black, offset: Offset(2, 2)),
                      ],
                    ),
                    child: const Icon(
                      Icons.camera_alt,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                )
              else
                const Text(
                  'Upload Foto Terbaikmu Disini!',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildImageContent(double targetWidth) {
    if (isLoading && selectedImageBytes != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          SizedBox(
            width: targetWidth,
            height: 280,
            child: kIsWeb && selectedFile != null
                ? Image.network(selectedFile!.path, fit: BoxFit.cover)
                : Image.memory(selectedImageBytes!, fit: BoxFit.cover),
          ),
          Container(color: Colors.black54),
          const Center(
            child: CircularProgressIndicator(color: Color(0xFFFF8121)),
          ),
        ],
      );
    }

    if (resultBytes != null) {
      return SizedBox(
        width: targetWidth,
        height: 280,
        child: Image.memory(
          resultBytes!,
          fit: BoxFit.cover,
        ),
      );
    }

    if (resultImageUrl != null) {
      return SizedBox(
        width: targetWidth,
        height: 280,
        child: Image.network(
          resultImageUrl!,
          fit: BoxFit.cover,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFFFF8121)),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.broken_image_outlined,
                    color: Colors.white,
                    size: 36,
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Gagal memuat visual dari Supabase',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 11),
                  ),
                ],
              ),
            );
          },
        ),
      );
    }

    if (selectedImageBytes != null) {
      return SizedBox(
        width: targetWidth,
        height: 280,
        child: kIsWeb && selectedFile != null
            ? Image.network(selectedFile!.path, fit: BoxFit.cover)
            : Image.memory(selectedImageBytes!, fit: BoxFit.cover),
      );
    }
    return const Center(
      child: Icon(Icons.account_circle, size: 100, color: Colors.white),
    );
  }
}

// ---------------------------------------------------------------------------
// Widget Custom Tombol Unduh Gambar AI (Navy Blue Custom Theme)
// ---------------------------------------------------------------------------
class _DownloadButton extends StatelessWidget {
  final VoidCallback onTap;
  final bool isLoading;

  const _DownloadButton({required this.onTap, required this.isLoading});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: GestureDetector(
        onTap: isLoading ? null : onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFF13324E),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.black),
            boxShadow: const [
              BoxShadow(color: Colors.black, offset: Offset(3, 3)),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(
                      Icons.download_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
              const SizedBox(width: 8),
              const Text(
                'Unduh Gambar AI',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Subsistem Komponen Pendukung
// ---------------------------------------------------------------------------
class _SourceButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;
  const _SourceButton({
    required this.label,
    required this.icon,
    required this.filled,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: filled ? const Color(0xFFFF8121) : Colors.white,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: Colors.black),
          boxShadow: const [
            BoxShadow(color: Colors.black, offset: Offset(2, 2)),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: filled ? Colors.white : Colors.black),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: filled ? Colors.white : Colors.black,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TransformButton extends StatelessWidget {
  final VoidCallback onTap;
  final String label;
  const _TransformButton({
    required this.onTap,
    this.label = 'Transform ke Njawi Look',
  });
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFFF8121),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.black),
            boxShadow: const [
              BoxShadow(color: Colors.black, offset: Offset(3, 3)),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.auto_fix_high_rounded,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _OutlineButton({required this.label, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.black),
            boxShadow: const [
              BoxShadow(color: Colors.black, offset: Offset(3, 3)),
            ],
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.black,
            ),
          ),
        ),
      ),
    );
  }
}



import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_math_fork/flutter_math.dart';

    void main() {
      runApp(const SolverApp());
    }

    class SolverApp extends StatelessWidget {
      const SolverApp({Key? key}) : super(key: key);

      @override
      Widget build(BuildContext context) {
        return MaterialApp(
          title: 'Solver Sains',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFFFAFAFA),
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF4FACFE),
              surface: const Color(0xFFFAFAFA),
            ),
            textTheme: GoogleFonts.poppinsTextTheme(Theme.of(context).textTheme),
          ),
          home: const SolverHomeScreen(),
        );
      }
    }

    class SolverHomeScreen extends StatefulWidget {
      const SolverHomeScreen({Key? key}) : super(key: key);

      @override
      State<SolverHomeScreen> createState() => _SolverHomeScreenState();
    }

    class _SolverHomeScreenState extends State<SolverHomeScreen> {
      File? _imageFile;
      bool _isLoading = false;
      String _answerText = "";
      final ImagePicker _picker = ImagePicker();
      final ScrollController _scrollController = ScrollController();
      bool _isFabVisible = true;
      bool _isDialOpen = false;

      Widget _renderMathText(String text) {
        List<Widget> children = [];
        String cleanText = text.replaceAll('### ', '').replaceAll('**', '');
        
        List<String> blockParts = cleanText.split('\$\$');

        for (int i = 0; i < blockParts.length; i++) {
          if (i % 2 != 0) {
            children.add(
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Center(
                  child: Math.tex(
                    blockParts[i].trim(),
                    mathStyle: MathStyle.display,
                    textStyle: GoogleFonts.poppins(fontSize: 15),
                  ),
                ),
              )
            );
          } else {
            List<String> inlineParts = blockParts[i].split('\$');
            List<InlineSpan> spans = [];
            for (int j = 0; j < inlineParts.length; j++) {
              if (j % 2 != 0) {
                spans.add(WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Math.tex(
                    inlineParts[j].trim(),
                    mathStyle: MathStyle.text,
                    textStyle: GoogleFonts.poppins(fontSize: 14),
                  ),
                ));
              } else {
                if (inlineParts[j].isNotEmpty) {
                  spans.add(TextSpan(text: inlineParts[j]));
                }
              }
            }
            if (spans.isNotEmpty) {
              children.add(RichText(
                text: TextSpan(
                  style: GoogleFonts.poppins(color: const Color(0xFF334155), fontSize: 14, height: 1.6),
                  children: spans,
                ),
              ));
            }
          }
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        );
      }

      @override
      void initState() {
        super.initState();
        _scrollController.addListener(() {
          if (_scrollController.offset <= 10) {
            if (!_isFabVisible) {
              setState(() {
                _isFabVisible = true;
              });
            }
          } else {
            if (_isFabVisible || _isDialOpen) {
              setState(() {
                _isFabVisible = false;
                _isDialOpen = false;
              });
            }
          }
        });
      }

      @override
      void dispose() {
        _scrollController.dispose();
        super.dispose();
      }

      // Fungsi untuk mengambil foto dari kamera
      Future<void> _takePhoto() async {
        final XFile? photo = await _picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 85,
        );
        if (photo != null) {
          setState(() {
            _imageFile = File(photo.path);
            _answerText = "";
            _isDialOpen = false;
          });
          _sendImageToServer();
        }
      }

      // Fungsi opsional untuk memilih dari galeri
      Future<void> _pickFromGallery() async {
        final XFile? image = await _picker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 85,
        );
        if (image != null) {
          setState(() {
            _imageFile = File(image.path);
            _answerText = "";
            _isDialOpen = false;
          });
          _sendImageToServer();
        }
      }

      // Fungsi untuk mengirim file ke server FastAPI backend
      Future<void> _sendImageToServer() async {
        if (_imageFile == null) return;

        setState(() {
          _isLoading = true;
        });

        try {
          // =================================================================
          // MASUKKAN IP ADDRESS LOKAL KOMPUTER ANDA DI SINI
          // Jika menggunakan Android Emulator, gunakan '10.0.2.2'
          // Jika menggunakan HP Fisik, gunakan IP WiFi komputer (contoh: 192.168.1.x)
          // =================================================================
          const String serverUrl = 'http://192.168.0.128:8000/solve'; // <-- Ubah di sini jika pakai HP Fisik

          var request = http.MultipartRequest('POST', Uri.parse(serverUrl));

          // Menambahkan file dengan key 'file'
          request.files.add(await http.MultipartFile.fromPath(
            'file',
            _imageFile!.path,
          ));

          var streamedResponse = await request.send();
          var response = await http.Response.fromStream(streamedResponse);

          if (response.statusCode == 200) {
            final Map<String, dynamic> data = jsonDecode(response.body);
            setState(() {
              // Mendukung key 'answer' dari backend sesuai instruksi Task 2
              // Serta fallback ke 'solution' dari Task 1 backend
              _answerText = data['answer'] ?? data['solution'] ?? "Tidak ada jawaban yang dikembalikan.";
            });
          } else {
            setState(() {
              _answerText = "Gagal memproses gambar. (Status Code: ${streamedResponse.statusCode})";
            });
          }
        } catch (e) {
          setState(() {
            _answerText = "Terjadi kesalahan koneksi ke server backend: $e";
          });
        } finally {
          setState(() {
            _isLoading = false;
          });
        }
      }

      @override
      Widget build(BuildContext context) {
        return Scaffold(
          backgroundColor: const Color(0xFFFAFAFA),
          body: Stack(
            children: [
              CustomScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverAppBar(
                    pinned: true,
                    expandedHeight: 350,
                    backgroundColor: const Color(0xFFFAFAFA),
                    centerTitle: true,
                    title: ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        colors: [Color(0xFF4FACFE), Color(0xFF8B5CF6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ).createShader(bounds),
                      child: Text(
                        'Solver Sains',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w800,
                          fontSize: 24,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    flexibleSpace: FlexibleSpaceBar(
                      background: LayoutBuilder(
                        builder: (context, constraints) {
                          final double currentHeight = constraints.biggest.height;
                          const double maxHeight = 350.0;
                          final double minHeight = kToolbarHeight + MediaQuery.of(context).padding.top;
                          final double fadeRatio = ((currentHeight - minHeight) / (maxHeight - minHeight)).clamp(0.0, 1.0);

                          return Opacity(
                            opacity: fadeRatio,
                            child: SafeArea(
                              child: Padding(
                                padding: const EdgeInsets.only(top: kToolbarHeight + 10, left: 20, right: 20, bottom: 10),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(24),
                                    boxShadow: [
                                      BoxShadow(
                                        color: const Color(0xFF000000).withOpacity(0.03),
                                        blurRadius: 24,
                                        offset: const Offset(0, 8),
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(24),
                                    child: _imageFile != null
                                        ? Stack(
                                            fit: StackFit.expand,
                                            children: [
                                              Image.file(
                                                _imageFile!,
                                                fit: BoxFit.cover,
                                              ),
                                              Positioned.fill(
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                    gradient: LinearGradient(
                                                      begin: Alignment.topCenter,
                                                      end: Alignment.bottomCenter,
                                                      colors: [
                                                        Colors.transparent,
                                                        Colors.black.withOpacity(0.4),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          )
                                        : Container(
                                            color: const Color(0xFFF5F9FF),
                                            child: Column(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets.all(20),
                                                  decoration: BoxDecoration(
                                                    color: const Color(0xFFE0EFFF),
                                                    shape: BoxShape.circle,
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: const Color(0xFF4FACFE).withOpacity(0.1),
                                                        blurRadius: 16,
                                                        offset: const Offset(0, 4),
                                                      ),
                                                    ],
                                                  ),
                                                  child: const Icon(
                                                    Icons.camera_alt_rounded,
                                                    size: 40,
                                                    color: Color(0xFF3B82F6),
                                                  ),
                                                ),
                                                const SizedBox(height: 16),
                                                Text(
                                                  'Pindai & Pamareh Soal lah been',
                                                  style: GoogleFonts.poppins(
                                                    color: const Color(0xFF1E293B),
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                                const SizedBox(height: 8),
                                                Padding(
                                                  padding: const EdgeInsets.symmetric(horizontal: 32.0),
                                                  child: Text(
                                                    'Foto soal lah angguy kamera, otabeh ngalak foto soal lah neng galeri nah been.',
                                                    textAlign: TextAlign.center,
                                                    style: GoogleFonts.poppins(
                                                      color: const Color(0xFF64748B),
                                                      fontSize: 13,
                                                      height: 1.4,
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
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 120, left: 20, right: 20, top: 20),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF000000).withOpacity(0.03),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(20.0),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: _isLoading
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const SizedBox(
                                        width: 80,
                                        height: 80,
                                        child: AtomDrawingAnimation(),
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'A nganalisis soal...',
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          color: const Color(0xFF64748B),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 4,
                                          height: 20,
                                          decoration: BoxDecoration(
                                            gradient: const LinearGradient(
                                              colors: [Color(0xFF4FACFE), Color(0xFF8B5CF6)],
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                            ),
                                            borderRadius: BorderRadius.circular(2),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Panyalassa anna:',
                                          style: GoogleFonts.poppins(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: const Color(0xFF1E293B),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Divider(height: 24, color: Color(0xFFF1F5F9), thickness: 1.5),
                                    _answerText.isEmpty
                                        ? Text(
                                            'Gik tadek analisis. Foto soal lah otabeh ngalak neng galeri.',
                                            style: GoogleFonts.poppins(
                                              fontSize: 14,
                                              height: 1.6,
                                              color: const Color(0xFF64748B),
                                            ),
                                          )
                                        : _renderMathText(_answerText),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Positioned(
                bottom: 30,
                right: 20,
                child: AnimatedOpacity(
                  opacity: _isFabVisible ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 300),
                  child: IgnorePointer(
                    ignoring: !_isFabVisible,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (_isDialOpen) ...[
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.6),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Kamera',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              FloatingActionButton.small(
                                heroTag: 'camera_fab',
                                onPressed: _isLoading ? null : _takePhoto,
                                backgroundColor: const Color(0xFF4FACFE),
                                child: const Icon(Icons.camera_alt_rounded, color: Colors.white),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.6),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Galeri',
                                  style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              FloatingActionButton.small(
                                heroTag: 'gallery_fab',
                                onPressed: _isLoading ? null : _pickFromGallery,
                                backgroundColor: const Color(0xFFEFF6FF),
                                child: const Icon(Icons.photo_library_rounded, color: Color(0xFF3B82F6)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                        ],
                        FloatingActionButton(
                          heroTag: 'main_fab',
                          onPressed: () {
                            setState(() {
                              _isDialOpen = !_isDialOpen;
                            });
                          },
                          backgroundColor: const Color(0xFF4FACFE),
                          elevation: 4,
                          child: Icon(
                            _isDialOpen ? Icons.close : Icons.science,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }
    }

    class AtomDrawingAnimation extends StatefulWidget {
      const AtomDrawingAnimation({Key? key}) : super(key: key);

      @override
      State<AtomDrawingAnimation> createState() => _AtomDrawingAnimationState();
    }

    class _AtomDrawingAnimationState extends State<AtomDrawingAnimation>
        with SingleTickerProviderStateMixin {
      late AnimationController _controller;

      @override
      void initState() {
        super.initState();
        _controller = AnimationController(
          vsync: this,
          duration: const Duration(seconds: 2),
        )..repeat();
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
            return CustomPaint(
              painter: AtomPainter(_controller.value),
            );
          },
        );
      }
    }

    class AtomPainter extends CustomPainter {
      final double progress;
      AtomPainter(this.progress);

      @override
      void paint(Canvas canvas, Size size) {
        final paintBase = Paint()
          ..color = const Color(0x264FACFE) // ~15% opacity Color(0xFF4FACFE)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.0
          ..strokeCap = StrokeCap.round;

        final paintComet = Paint()
          ..color = const Color(0xFF4FACFE)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.5
          ..strokeCap = StrokeCap.round;

        final center = Offset(size.width / 2, size.height / 2);
        final radiusX = size.width / 2 - 4;
        final radiusY = size.height / 6;

        // 1. Draw Orbits (Base Track + Comet)
        for (int i = 0; i < 3; i++) {
          canvas.save();
          // Translate to center and rotate
          canvas.translate(center.dx, center.dy);
          canvas.rotate(i * 3.141592653589793 / 3); // 0, 60, 120 degrees
          canvas.translate(-center.dx, -center.dy);

          // Phase shift for each orbit: 0, 0.35, 0.70
          final double shift = i * 0.35;
          final double orbitProgress = (progress + shift) % 1.0;

          // Create ellipse path centered at center
          final path = Path()
            ..addOval(Rect.fromCenter(
              center: center,
              width: radiusX * 2,
              height: radiusY * 2,
            ));

          // Draw the full Base Track first
          canvas.drawPath(path, paintBase);

          // Trace path using progress and comet tail
          for (final pathMetric in path.computeMetrics()) {
            final double totalLength = pathMetric.length;
            final double cometLength = totalLength * 0.85; // 85% length (15% spinning gap)
            final double head = orbitProgress * totalLength;
            final double tail = (head - cometLength + totalLength) % totalLength;

            if (tail > head) {
              // Wrapping case
              final extractPath1 = pathMetric.extractPath(tail, totalLength);
              final extractPath2 = pathMetric.extractPath(0.0, head);
              canvas.drawPath(extractPath1, paintComet);
              canvas.drawPath(extractPath2, paintComet);
            } else {
              // Normal case
              final extractPath = pathMetric.extractPath(tail, head);
              canvas.drawPath(extractPath, paintComet);
            }
          }

          canvas.restore();
        }

        // 2. Draw Nucleus (Solid circle in center, drawn last so it is on top)
        final nucleusPaint = Paint()
          ..color = const Color(0xFF4FACFE)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, 6.0, nucleusPaint);
      }

      @override
      bool shouldRepaint(covariant AtomPainter oldDelegate) {
        return oldDelegate.progress != progress;
      }
    }
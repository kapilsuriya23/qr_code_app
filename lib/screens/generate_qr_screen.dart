import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import '../widgets/qr_widget.dart';
//import '../widgets/text_input.dart';
//import '../widgets/custom_button.dart';
import '../services/history_service.dart';

class GenerateQRScreen extends StatefulWidget {
  @override
  State<GenerateQRScreen> createState() => _GenerateQRScreenState();
}

class _GenerateQRScreenState extends State<GenerateQRScreen>
    with SingleTickerProviderStateMixin {
  TextEditingController controller = TextEditingController();
  String qrData = "";
  bool _downloading = false;
  bool _downloaded = false;
  bool _buttonPressed = false;

  // Key to capture the white QR widget as an image
  final GlobalKey _qrKey = GlobalKey();

  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;

  // ── CRED-style palette ───────────────────────────────────
  static const Color _bg = Color(0xFF2A2A2A);
  static const Color _surface = Color(0xFF333333);
  static const Color _card = Color(0xFF303030);
  static const Color _accent = Color(0xFFCCFF00); // electric lime
  static const Color _textPrimary = Color(0xFFFFFFFF);
  static const Color _textSecondary = Color(0xFF999999);
  static const Color _border = Color(0xFF3D3D3D);

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animController, curve: Curves.easeOut);
    _scaleAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutBack),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    controller.dispose();
    super.dispose();
  }

  Future<void> generateQR() async {
    if (controller.text.isEmpty) return;
    final data = controller.text.trim();
    setState(() {
      qrData = data;
      _downloaded = false;
    });
    _animController.forward(from: 0);
    // Persist to the logged-in user's history in SharedPreferences
    await HistoryService.addHistory(data);
  }

  Future<void> _downloadQR() async {
    if (_downloading) return;
    try {
      setState(() => _downloading = true);

      // Capture the RepaintBoundary wrapping the white QR box
      final boundary =
          _qrKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;

      // Render at 3× for crisp gallery image
      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      if (byteData == null) return;

      final Uint8List pngBytes = byteData.buffer.asUint8List();

      // Save to gallery using gal
      await Gal.putImageBytes(
        pngBytes,
        name: 'QR_${DateTime.now().millisecondsSinceEpoch}',
      );

      if (mounted) {
        setState(() {
          _downloading = false;
          _downloaded = true;
        });
        // Reset tick after 2s
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) setState(() => _downloaded = false);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: _accent, size: 18),
                const SizedBox(width: 10),
                const Text(
                  'QR saved to gallery!',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF303030),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _downloading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to save: $e',
              style: const TextStyle(color: Colors.white),
            ),
            backgroundColor: const Color(0xFFFF5C5C),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: _accent,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: _accent.withOpacity(0.7), blurRadius: 8),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              "QR GENERATOR",
              style: TextStyle(
                color: _textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                letterSpacing: 4,
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: _border, height: 1),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeroHeader(),
              const SizedBox(height: 36),
              _buildInputCard(),
              const SizedBox(height: 24),
              _buildGenerateButton(),
              const SizedBox(height: 40),
              if (qrData.isNotEmpty) _buildQRCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroHeader() {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _surface,
            border: Border.all(color: _accent.withOpacity(0.4), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: _accent.withOpacity(0.15),
                blurRadius: 24,
                spreadRadius: 4,
              ),
            ],
          ),
          child: Icon(Icons.qr_code_2_rounded, color: _accent, size: 36),
        ),
        const SizedBox(height: 20),
        Text(
          "Create Your\nQR Code",
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w800,
            height: 1.15,
            color: _textPrimary,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          "Enter any text, URL, or message below",
          textAlign: TextAlign.center,
          style: TextStyle(color: _textSecondary, fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildInputCard() {
    return Container(
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.edit_rounded, color: _accent, size: 15),
              const SizedBox(width: 8),
              Text(
                "INPUT DATA",
                style: TextStyle(
                  color: _accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: controller,
            style: TextStyle(color: _textPrimary, fontSize: 15),
            maxLines: 3,
            minLines: 1,
            cursorColor: _accent,
            decoration: InputDecoration(
              hintText: "https://example.com or any text…",
              hintStyle: TextStyle(
                color: _textSecondary.withOpacity(0.6),
                fontSize: 14,
              ),
              filled: true,
              fillColor: _surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: _border, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: _accent, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenerateButton() {
    return GestureDetector(
      onTapDown: (_) => setState(() => _buttonPressed = true),
      onTapUp: (_) {
        setState(() => _buttonPressed = false);
        generateQR(); // async, intentionally not awaited here — UI updates via setState inside
      },
      onTapCancel: () => setState(() => _buttonPressed = false),
      child: AnimatedScale(
        scale: _buttonPressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeInOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          height: 54,
          decoration: BoxDecoration(
            color: _buttonPressed ? _accent.withOpacity(0.80) : _accent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: _buttonPressed
                ? [
                    BoxShadow(
                      color: _accent.withOpacity(0.12),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: _accent.withOpacity(0.3),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.qr_code_rounded, color: Color(0xFF1A1A1A), size: 22),
              SizedBox(width: 10),
              Text(
                "GENERATE QR",
                style: TextStyle(
                  color: Color(0xFF1A1A1A),
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQRCard() {
    return FadeTransition(
      opacity: _fadeAnim,
      child: ScaleTransition(
        scale: _scaleAnim,
        child: Container(
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _accent.withOpacity(0.3), width: 1),
            boxShadow: [
              BoxShadow(
                color: _accent.withOpacity(0.07),
                blurRadius: 40,
                spreadRadius: 6,
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.4),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: _accent.withOpacity(0.08),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                  border: Border(
                    bottom: BorderSide(color: _accent.withOpacity(0.2)),
                  ),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: _accent,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: _accent, blurRadius: 6)],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      "YOUR QR CODE",
                      style: TextStyle(
                        color: _accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2.5,
                      ),
                    ),
                    const Spacer(),
                    Icon(Icons.check_circle_rounded, color: _accent, size: 16),
                    const SizedBox(width: 4),
                    Text(
                      "Ready",
                      style: TextStyle(color: _accent, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(28),
                child: RepaintBoundary(
                  key: _qrKey,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: _accent.withOpacity(0.15),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(16),
                    child: QRWidget(data: qrData),
                  ),
                ),
              ),
              // ── Data preview row ──────────────────────────
              Container(
                margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: _surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _border),
                ),
                child: Row(
                  children: [
                    Icon(Icons.link_rounded, color: _textSecondary, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        qrData,
                        style: TextStyle(color: _textSecondary, fontSize: 13),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              // ── Download button ───────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: GestureDetector(
                  onTap: _downloadQR,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: 52,
                    decoration: BoxDecoration(
                      color: _downloaded ? _accent.withOpacity(0.15) : _accent,
                      borderRadius: BorderRadius.circular(14),
                      border: _downloaded
                          ? Border.all(
                              color: _accent.withOpacity(0.6),
                              width: 1.5,
                            )
                          : null,
                      boxShadow: _downloaded
                          ? []
                          : [
                              BoxShadow(
                                color: _accent.withOpacity(0.35),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _downloading
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation(
                                    const Color(0xFF1A1A1A),
                                  ),
                                ),
                              )
                            : Icon(
                                _downloaded
                                    ? Icons.check_rounded
                                    : Icons.download_rounded,
                                color: _downloaded
                                    ? _accent
                                    : const Color(0xFF1A1A1A),
                                size: 20,
                              ),
                        const SizedBox(width: 10),
                        Text(
                          _downloading
                              ? "Saving…"
                              : _downloaded
                              ? "Saved to Gallery!"
                              : "Download to Gallery",
                          style: TextStyle(
                            color: _downloaded
                                ? _accent
                                : const Color(0xFF1A1A1A),
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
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

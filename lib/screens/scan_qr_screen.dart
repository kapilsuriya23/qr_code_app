import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:url_launcher/url_launcher.dart';

class ScanQRScreen extends StatefulWidget {
  const ScanQRScreen({super.key});

  @override
  State<ScanQRScreen> createState() => _ScanQRScreenState();
}

class _ScanQRScreenState extends State<ScanQRScreen>
    with SingleTickerProviderStateMixin {
  // ── CRED-style palette ───────────────────────────────────
  //static const Color _bg = Color(0xFF2A2A2A);
  static const Color _surface = Color(0xFF333333);
  static const Color _card = Color(0xFF303030);
  static const Color _accent = Color(0xFFCCFF00);
  static const Color _textPrimary = Color(0xFFFFFFFF);
  static const Color _textSecondary = Color(0xFF999999);
  static const Color _border = Color(0xFF3D3D3D);

  bool _hasScanned = false;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnim;

  // MobileScannerController lets us start/stop the camera programmatically
  final MobileScannerController _scannerController = MobileScannerController();

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture, BuildContext context) {
    if (_hasScanned) return;
    for (final barcode in capture.barcodes) {
      final code = barcode.rawValue;
      if (code != null) {
        setState(() => _hasScanned = true);
        _pulseController.stop();
        // Stop scanner so it doesn't keep detecting while sheet is open
        _scannerController.stop();
        _showResultSheet(context, code);
        break;
      }
    }
  }

  void _showResultSheet(BuildContext context, String code) {
    // Shared reset logic — used by both Scan Again button and sheet dismiss
    void resetScanner() {
      setState(() => _hasScanned = false);
      _scannerController.start();
      _pulseController.repeat(reverse: true);
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isDismissible: true, // swipe-down also resets scanner
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewPadding.bottom,
        ),
        child: _ResultSheet(
          code: code,
          onScanAgain: () {
            Navigator.pop(context);
            resetScanner();
          },
        ),
      ),
    ).whenComplete(() {
      // Fires when sheet is closed ANY way (swipe, tap outside, back button)
      // Only reset if not already reset by the button
      if (_hasScanned) resetScanner();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        centerTitle: true,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            margin: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _border),
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: _textPrimary,
              size: 16,
            ),
          ),
        ),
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
              "QR SCANNER",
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
      body: Stack(
        children: [
          // ── Live camera feed ──────────────────────────────
          MobileScanner(
            controller: _scannerController,
            onDetect: (capture) => _onDetect(capture, context),
          ),

          // ── Dark vignette overlay ─────────────────────────
          _buildVignette(),

          // ── Scan frame + UI ───────────────────────────────
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 24),
                _buildInstructionPill(),
                const Spacer(),
                AnimatedBuilder(
                  animation: _pulseAnim,
                  builder: (_, __) => Transform.scale(
                    scale: _pulseAnim.value,
                    child: _ScanFrame(accent: _accent),
                  ),
                ),
                const Spacer(),
                _buildStatusBar(),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionPill() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 40),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.55),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: _border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.qr_code_scanner_rounded, color: _accent, size: 16),
          const SizedBox(width: 8),
          Text(
            _hasScanned ? "Code detected!" : "Align QR code within the frame",
            style: TextStyle(color: _textPrimary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildVignette() {
    return IgnorePointer(
      child: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 0.85,
            colors: [Colors.transparent, Colors.black.withOpacity(0.72)],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 28),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: _card.withOpacity(0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _accent.withOpacity(0.25)),
        boxShadow: [
          BoxShadow(
            color: _accent.withOpacity(0.06),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: _accent.withOpacity(0.3)),
            ),
            child: Icon(Icons.flashlight_on_rounded, color: _accent, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _hasScanned ? "Code detected!" : "Scanning…",
                  style: TextStyle(
                    color: _hasScanned ? _accent : _textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                Text(
                  "Hold steady for best results",
                  style: TextStyle(color: _textSecondary, fontSize: 12),
                ),
              ],
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: _hasScanned ? _accent : _textSecondary,
              shape: BoxShape.circle,
              boxShadow: _hasScanned
                  ? [BoxShadow(color: _accent, blurRadius: 8)]
                  : [],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Scan frame corners ──────────────────────────────────────────────────────
class _ScanFrame extends StatelessWidget {
  final Color accent;
  const _ScanFrame({required this.accent});

  @override
  Widget build(BuildContext context) {
    const size = 240.0;
    const corner = 28.0;
    const strokeW = 3.5;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Center(
            child: Container(
              width: size - 20,
              height: size - 20,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.03),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          ..._corners(size, corner, strokeW, accent),
        ],
      ),
    );
  }

  static List<Widget> _corners(
    double size,
    double corner,
    double sw,
    Color color,
  ) {
    final shadow = [BoxShadow(color: color.withOpacity(0.7), blurRadius: 8)];
    return [
      Positioned(
        top: 0,
        left: 0,
        child: _Corner(
          corner: corner,
          sw: sw,
          color: color,
          shadow: shadow,
          top: true,
          left: true,
        ),
      ),
      Positioned(
        top: 0,
        right: 0,
        child: _Corner(
          corner: corner,
          sw: sw,
          color: color,
          shadow: shadow,
          top: true,
          left: false,
        ),
      ),
      Positioned(
        bottom: 0,
        left: 0,
        child: _Corner(
          corner: corner,
          sw: sw,
          color: color,
          shadow: shadow,
          top: false,
          left: true,
        ),
      ),
      Positioned(
        bottom: 0,
        right: 0,
        child: _Corner(
          corner: corner,
          sw: sw,
          color: color,
          shadow: shadow,
          top: false,
          left: false,
        ),
      ),
    ];
  }
}

class _Corner extends StatelessWidget {
  final double corner, sw;
  final Color color;
  final List<BoxShadow> shadow;
  final bool top, left;
  const _Corner({
    required this.corner,
    required this.sw,
    required this.color,
    required this.shadow,
    required this.top,
    required this.left,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: corner,
      height: corner,
      child: CustomPaint(
        painter: _CornerPainter(
          color: color,
          sw: sw,
          top: top,
          left: left,
          radius: 8,
        ),
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  final Color color;
  final double sw;
  final bool top, left;
  final double radius;
  const _CornerPainter({
    required this.color,
    required this.sw,
    required this.top,
    required this.left,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = sw
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path();
    final w = size.width;
    final h = size.height;

    if (top && left) {
      path.moveTo(0, h);
      path.lineTo(0, radius);
      path.arcToPoint(Offset(radius, 0), radius: Radius.circular(radius));
      path.lineTo(w, 0);
    } else if (top && !left) {
      path.moveTo(0, 0);
      path.lineTo(w - radius, 0);
      path.arcToPoint(Offset(w, radius), radius: Radius.circular(radius));
      path.lineTo(w, h);
    } else if (!top && left) {
      path.moveTo(0, 0);
      path.lineTo(0, h - radius);
      path.arcToPoint(Offset(radius, h), radius: Radius.circular(radius));
      path.lineTo(w, h);
    } else {
      path.moveTo(0, h);
      path.lineTo(w - radius, h);
      path.arcToPoint(Offset(w, h - radius), radius: Radius.circular(radius));
      path.lineTo(w, 0);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_CornerPainter old) => false;
}

// ── Result bottom sheet ─────────────────────────────────────────────────────
class _ResultSheet extends StatefulWidget {
  final String code;
  final VoidCallback onScanAgain;

  const _ResultSheet({required this.code, required this.onScanAgain});

  @override
  State<_ResultSheet> createState() => _ResultSheetState();
}

class _ResultSheetState extends State<_ResultSheet> {
  static const Color _bg = Color(0xFF2A2A2A);
  static const Color _card = Color(0xFF303030);
  static const Color _surface = Color(0xFF333333);
  static const Color _accent = Color(0xFFCCFF00);
  static const Color _textPrimary = Color(0xFFFFFFFF);
  static const Color _textSecondary = Color(0xFF999999);
  static const Color _border = Color(0xFF3D3D3D);

  bool _copied = false;

  bool get _isUrl {
    final lower = widget.code.toLowerCase();
    return lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.startsWith('www.');
  }

  Future<void> _copyToClipboard() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    setState(() => _copied = true);
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copied = false);
  }

  Future<void> _openLink() async {
    try {
      String rawUrl = widget.code.trim();
      if (!rawUrl.startsWith('http://') && !rawUrl.startsWith('https://')) {
        rawUrl = 'https://$rawUrl';
      }
      final uri = Uri.parse(rawUrl);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open link: ${widget.code}'),
            backgroundColor: const Color(0xFF303030),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: _accent.withOpacity(0.25)),
        boxShadow: [
          BoxShadow(
            color: _accent.withOpacity(0.08),
            blurRadius: 40,
            spreadRadius: 4,
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Drag handle ──────────────────────────────────
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: _border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),

          // ── Success icon ─────────────────────────────────
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: _accent.withOpacity(0.12),
              shape: BoxShape.circle,
              border: Border.all(color: _accent.withOpacity(0.4), width: 1.5),
              boxShadow: [
                BoxShadow(color: _accent.withOpacity(0.2), blurRadius: 20),
              ],
            ),
            child: Icon(Icons.check_rounded, color: _accent, size: 32),
          ),
          const SizedBox(height: 16),

          Text(
            "QR Code Scanned!",
            style: TextStyle(
              color: _textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _isUrl ? "Link detected" : "Text detected",
            style: TextStyle(color: _textSecondary, fontSize: 13),
          ),

          const SizedBox(height: 20),

          // ── Link / text card ─────────────────────────────
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _accent.withOpacity(0.25)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: _accent.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _accent.withOpacity(0.3)),
                  ),
                  child: Icon(
                    _isUrl ? Icons.link_rounded : Icons.text_fields_rounded,
                    color: _accent,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.code,
                    style: TextStyle(
                      color: _isUrl ? _accent : _textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      decoration: _isUrl
                          ? TextDecoration.underline
                          : TextDecoration.none,
                      decorationColor: _accent,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ── Copy & Open buttons ───────────────────────────
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: _copyToClipboard,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: 52,
                    decoration: BoxDecoration(
                      color: _copied ? _accent.withOpacity(0.15) : _surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _copied ? _accent.withOpacity(0.7) : _border,
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _copied ? Icons.check_rounded : Icons.copy_rounded,
                          color: _copied ? _accent : _textSecondary,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _copied ? "Copied!" : "Copy",
                          style: TextStyle(
                            color: _copied ? _accent : _textSecondary,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: _isUrl ? _openLink : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: 52,
                    decoration: BoxDecoration(
                      color: _isUrl ? _accent : _accent.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: _isUrl
                          ? [
                              BoxShadow(
                                color: _accent.withOpacity(0.35),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ]
                          : [],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.open_in_browser_rounded,
                          color: _isUrl
                              ? const Color(0xFF1A1A1A)
                              : const Color(0xFF1A1A1A).withOpacity(0.4),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "Open",
                          style: TextStyle(
                            color: _isUrl
                                ? const Color(0xFF1A1A1A)
                                : const Color(0xFF1A1A1A).withOpacity(0.4),
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // ── Scan Again button ─────────────────────────────
          GestureDetector(
            onTap: widget.onScanAgain,
            child: Container(
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _border, width: 1.5),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.qr_code_scanner_rounded,
                    color: _textSecondary,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    "SCAN AGAIN",
                    style: TextStyle(
                      color: _textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      letterSpacing: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

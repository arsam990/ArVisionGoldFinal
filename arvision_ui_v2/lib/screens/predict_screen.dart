import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data'; 
import 'dart:math' as math;
import '../theme/app_theme.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/glass_shell.dart';
import '../widgets/gradient_button.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'ar_camera_screen.dart';

enum Verdict { waiting, buy, sell, wait }

class PredictScreen extends StatefulWidget {
  const PredictScreen({super.key});

  @override
  State<PredictScreen> createState() => _PredictScreenState();
}

class _PredictScreenState extends State<PredictScreen>
    with TickerProviderStateMixin {
  String _timeframe = '15m';
  String _selectedModel = 'LightGBM'; 
  
  // API & Image State Variables
  final ImagePicker _picker = ImagePicker();
  Uint8List? _imageBytes;
  
  double _imgW = 0;
  double _imgH = 0;
  
  bool _isAnalyzing = false;
  Map<String, dynamic>? _apiResponse;
  Verdict _verdict = Verdict.waiting;

  late final AnimationController _scan =
      AnimationController(vsync: this, duration: const Duration(seconds: 2))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _scan.dispose();
    super.dispose();
  }

  // 1. IMAGE PICKER LOGIC
  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        final bytes = await image.readAsBytes();
        
        // Native trick to calculate resolution automatically
        final decodedImage = await decodeImageFromList(bytes);
        
        setState(() {
          _imageBytes = bytes;
          _imgW = decodedImage.width.toDouble();  
          _imgH = decodedImage.height.toDouble(); 
          _apiResponse = null; 
          _verdict = Verdict.waiting;
        });
      }
    } catch (e) {
      debugPrint("Image picking error: $e");
    }
  }

  String _normalizeTimeframe(String uiValue) {
    switch (uiValue.toLowerCase()) {
      case '1h': return '1h';
      case '1d': return '1d';
      case '5m': return '5m';
      case '1m': return '5m';
      default: return '15m';
    }
  }

  Verdict _verdictFromApi(dynamic raw) {
    switch (raw?.toString().toUpperCase()) {
      case 'BUY': return Verdict.buy;
      case 'SELL': return Verdict.sell;
      default: return Verdict.wait;
    }
  }

  // 2. FASTAPI INTEGRATION LOGIC
  Future<void> _runDiagnostics() async {
    if (_imageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Operator Error: Please upload an image first.', style: TextStyle(color: Colors.white)),
          backgroundColor: ARVisionTheme.neonRed,
        ),
      );
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _verdict = Verdict.waiting;
    });

    try {
      // 🚀 JADOO FIX: Purane /predict ki jagah advanced /ar_vision endpoint use karo
      final apiUrl = '${ApiService.baseUrl}/api/ar_vision';
      final request = http.MultipartRequest('POST', Uri.parse(apiUrl));

      request.fields['timeframe'] = _normalizeTimeframe(_timeframe);
      // Removed model_type & user_id from fields to strictly match /ar_vision signature and prevent FastAPI 422 errors.

      request.files.add(
        http.MultipartFile.fromBytes('file', _imageBytes!, filename: 'chart_upload.jpg'),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        setState(() {
          _apiResponse = data;
          _verdict = _verdictFromApi(data['verdict']);
        });
      } else {
        throw Exception('Server error: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('API Error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Connection error: $e', style: const TextStyle(color: Colors.white)),
          backgroundColor: ARVisionTheme.neonRed,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isAnalyzing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      currentIndex: 1,
      onTab: (i) {
        if (i == 0) Navigator.pushReplacementNamed(context, '/home');
        if (i == 2) Navigator.pushReplacementNamed(context, '/data');
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('VISUAL CORTEX', ARVisionTheme.neonCyan),
            const SizedBox(height: 12),
            _inputMethodCard(),
            const SizedBox(height: 16),
            _inputPreview(),
            const SizedBox(height: 20),
            _sectionTitle('CONTROLS', ARVisionTheme.neonViolet),
            const SizedBox(height: 12),
            _controls(),
            const SizedBox(height: 20),
            _sectionTitle('ANALYSIS OUTPUT', ARVisionTheme.neonGold),
            const SizedBox(height: 12),
            _outputCards(),
            const SizedBox(height: 16),
            _verdictBox(),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String t, Color c) => Row(
        children: [
          Container(width: 4, height: 18, color: c),
          const SizedBox(width: 10),
          Text(t,
              style: TextStyle(
                  color: c,
                  letterSpacing: 4,
                  fontSize: 12,
                  fontWeight: FontWeight.w800)),
        ],
      );

  Widget _inputMethodCard() {
    return GlassShell(
      glowColor: ARVisionTheme.neonCyan,
      glowOpacity: 0.12,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min, 
        children: [
          const Text('INPUT METHOD',
              style: TextStyle(
                  color: ARVisionTheme.neonCyan,
                  letterSpacing: 3,
                  fontSize: 11,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 12), 
          Row(
            children: [
              Expanded(
                child: _compactActionButton(
                  label: 'UPLOAD IMAGE',
                  icon: Icons.upload_file,
                  color: ARVisionTheme.neonCyan,
                  onTap: _pickImage, 
                ),
              ),
              const SizedBox(width: 10), 
              Expanded(
                child: _compactActionButton(
                  label: 'CAMERA SCAN',
                  icon: Icons.qr_code_scanner,
                  color: ARVisionTheme.neonViolet,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ARCameraScreen(),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _compactActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8), 
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.6)),
          gradient: LinearGradient(
            colors: [
              color.withOpacity(0.12),
              Colors.transparent,
            ],
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 6),
            Flexible(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: color, fontSize: 11, letterSpacing: 1.2)),
            ),
          ],
        ),
      ),
    );
  }

  // 🚀 JADOO FIX: Advanced JSON parser for /ar_vision response format
  Map<String, dynamic>? get _visionData {
    if (_apiResponse != null && _apiResponse!.containsKey('detections')) {
      List<dynamic> dets = _apiResponse!['detections'] ?? [];
      if (dets.isNotEmpty) {
        // Find best confidence detection to show in text below image
        var best = dets.reduce((a, b) => 
            (a['confidence'] ?? 0) > (b['confidence'] ?? 0) ? a : b);
        return {
          'pattern': best['pattern'],
          'confidence': best['confidence'],
          'detections': dets,
          'resolution': _apiResponse!['resolution']
        };
      } else {
        return {'pattern': 'No patterns found', 'confidence': 0, 'detections': []};
      }
    }
    return null;
  }

  Map<String, dynamic>? get _quantData {
    final q = _apiResponse?['quant_data'];
    return q is Map<String, dynamic> ? q : null;
  }

  Widget _inputPreview() {
    String source = _imageBytes != null ? 'Local Upload' : 'None';
    final vision = _visionData;
    String pattern = 'Awaiting Data...';
    String confidence = '--';
    List<dynamic> detections = [];
    
    double origW = _imgW; 
    double origH = _imgH;

    if (vision != null) {
      pattern = vision['pattern']?.toString() ?? 'Unknown';
      final conf = vision['confidence'];
      confidence = conf != null ? '$conf%' : '--';
      
      detections = vision['detections'] ?? [];
      final res = vision['resolution'];
      if (res != null) {
        origW = (res['width'] ?? _imgW).toDouble();
        origH = (res['height'] ?? _imgH).toDouble();
      }
    }

    return GlassShell(
      glowColor: ARVisionTheme.neonCyan,
      glowOpacity: 0.18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('INPUT PREVIEW',
              style: TextStyle(
                  color: ARVisionTheme.neonCyan,
                  letterSpacing: 3,
                  fontSize: 11,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          
          Container(
            width: double.infinity,
            constraints: BoxConstraints(
              minHeight: 250, 
              maxHeight: MediaQuery.of(context).size.height * 0.45,
            ),
            clipBehavior: Clip.hardEdge,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3), 
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ARVisionTheme.glassBorder),
            ),
            child: _imageBytes != null
                ? LayoutBuilder(
                    builder: (context, constraints) {
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          InteractiveViewer(
                            panEnabled: true,
                            boundaryMargin: const EdgeInsets.all(20),
                            minScale: 1.0,
                            maxScale: 5.0,
                            child: Image.memory(
                              _imageBytes!,
                              fit: BoxFit.contain, 
                              width: double.infinity,
                            ),
                          ),
                          if (detections.isNotEmpty && origW > 0 && origH > 0)
                            CustomPaint(
                              painter: _DetectionOverlayPainter(
                                detections: detections,
                                originalResolution: Size(origW, origH),
                              ),
                            ),
                        ],
                      );
                    },
                  )
                : const Center(
                    child: Text(
                      'Awaiting Upload / Camera Feed',
                      style: TextStyle(color: ARVisionTheme.inkMuted),
                    ),
                  ),
          ),

          const SizedBox(height: 24), 

          _previewRow('Source', source),
          _previewRow('Pattern', pattern),
          _previewRow('ML Confidence', confidence),
        ],
      ),
    );
  }

  Widget _previewRow(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            Text(k,
                style: const TextStyle(
                    color: ARVisionTheme.inkMuted, fontSize: 11)),
            const Spacer(),
            Text(v,
                style: const TextStyle(
                    color: ARVisionTheme.inkPrimary, fontSize: 11)),
          ],
        ),
      );

  Widget _controls() {
    return GlassShell(
      child: Column(
        children: [
          Row(
            children: [
              const Text('Timeframe', style: TextStyle(color: ARVisionTheme.inkMuted)),
              const SizedBox(width: 16), 
              Expanded( 
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    border: Border.all(color: ARVisionTheme.glassBorder),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true, 
                      value: _timeframe,
                      dropdownColor: const Color(0xFF0C1222),
                      style: const TextStyle(color: ARVisionTheme.inkPrimary),
                      items: const ['5m', '15m', '1h', '1d']
                          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                          .toList(),
                      onChanged: (v) => setState(() => _timeframe = v!),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          Row(
            children: [
              const Text('AI Engine', style: TextStyle(color: ARVisionTheme.inkMuted)),
              const SizedBox(width: 16),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    border: Border.all(color: ARVisionTheme.glassBorder),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true, 
                      value: _selectedModel,
                      dropdownColor: const Color(0xFF0C1222),
                      style: const TextStyle(color: ARVisionTheme.neonViolet), 
                      items: const ['LightGBM', 'XGBoost', 'Random Forest'] 
                          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedModel = v!),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          
          _isAnalyzing
              ? const Center(
                  child: CircularProgressIndicator(color: ARVisionTheme.neonCyan),
                )
              : GradientButton(
                  label: 'RUN DIAGNOSTICS',
                  icon: Icons.bolt,
                  massive: true,
                  onPressed: _runDiagnostics, 
                ),
        ],
      ),
    );
  }

  Widget _outputCards() {
    final wide = MediaQuery.of(context).size.width > 700;
    
    final quant = _quantData;
    String livePrice = '--';
    String rsiValue = '--';
    String aiTrend = '--';
    
    if (quant != null) {
      if (quant['error'] != null) {
        livePrice = 'Quant error';
        rsiValue = quant['error'].toString();
      } else {
        final price = quant['current_price'];
        if (price != null) livePrice = '\$$price';
        final rsi = quant['rsi'];
        if (rsi != null) rsiValue = 'RSI: $rsi';
        aiTrend = quant['ai_trend']?.toString() ?? '--';
      }
    }

    final cards = [
      _InfoCard('LIVE PRICE', livePrice, 'XAUUSD', ARVisionTheme.neonGold),
      _InfoCard('QUANT IND', rsiValue, 'Momentum', ARVisionTheme.neonCyan),
      _InfoCard('AI BIAS', aiTrend, 'Overall Trend', ARVisionTheme.neonViolet),
    ];

    return GridView.count(
      crossAxisCount: wide ? 3 : 2,
      shrinkWrap: true,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: wide ? 1.5 : 1.3, 
      physics: const NeverScrollableScrollPhysics(),
      children: cards,
    );
  }

  Widget _verdictBox() {
    final cfg = switch (_verdict) {
      Verdict.buy => (ARVisionTheme.neonLime, 'BUY', Icons.trending_up),
      Verdict.sell => (ARVisionTheme.neonRed, 'SELL', Icons.trending_down),
      Verdict.wait => (ARVisionTheme.neonAmber, 'WAIT', Icons.hourglass_top),
      Verdict.waiting => (ARVisionTheme.inkMuted, 'AWAITING DATA...', Icons.radar),
    };
    final c = cfg.$1, txt = cfg.$2, ic = cfg.$3;

    return GlassShell(
      glowColor: c,
      glowOpacity: _verdict == Verdict.waiting ? 0.10 : 0.55,
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
      child: Column(
        children: [
          const Text('FINAL VERDICT',
              style: TextStyle(
                  color: ARVisionTheme.inkMuted,
                  letterSpacing: 5,
                  fontSize: 11)),
          const SizedBox(height: 16),
          Icon(ic, color: c, size: 48),
          const SizedBox(height: 12),
          Text(
            txt,
            style: TextStyle(
              color: c,
              fontSize: 38,
              fontWeight: FontWeight.w900,
              letterSpacing: 6,
              shadows: [
                Shadow(color: c.withOpacity(0.8), blurRadius: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String label, value, sub;
  final Color accent;
  const _InfoCard(this.label, this.value, this.sub, this.accent);

  @override
  Widget build(BuildContext context) {
    return GlassShell(
      glowColor: accent,
      glowOpacity: 0.15,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label,
              style: TextStyle(
                  color: accent,
                  letterSpacing: 3,
                  fontSize: 11,
                  fontWeight: FontWeight.w700)),
          const Spacer(), 
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: ARVisionTheme.inkPrimary,
                  fontSize: 20, 
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(sub,
              style:
                  const TextStyle(color: ARVisionTheme.inkMuted, fontSize: 10)),
        ],
      ),
    );
  }
}

// 🚀 CUSTOM PAINTER: Dabbay draw karne ki logic
class _DetectionOverlayPainter extends CustomPainter {
  final List<dynamic> detections;
  final Size originalResolution;

  _DetectionOverlayPainter({
    required this.detections,
    required this.originalResolution,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double scaleX = size.width / originalResolution.width;
    final double scaleY = size.height / originalResolution.height;
    
    final double scale = math.min(scaleX, scaleY);

    final double offsetX = (size.width - (originalResolution.width * scale)) / 2;
    final double offsetY = (size.height - (originalResolution.height * scale)) / 2;

    for (var detection in detections) {
      final List<dynamic> box = detection['box'];
      final String pattern = detection['pattern'];
      final String signal = detection['signal'];
      final double confidence = (detection['confidence'] ?? 0).toDouble();

      final Color sigColor = signal == 'BUY'
          ? ARVisionTheme.neonLime
          : signal == 'SELL'
              ? ARVisionTheme.neonRed
              : ARVisionTheme.inkMuted;

      final paint = Paint()
        ..color = sigColor
        ..strokeWidth = 2.0
        ..style = PaintingStyle.stroke;

      final rect = Rect.fromLTRB(
        (box[0].toDouble() * scale) + offsetX,
        (box[1].toDouble() * scale) + offsetY,
        (box[2].toDouble() * scale) + offsetX,
        (box[3].toDouble() * scale) + offsetY,
      );

      canvas.drawRect(rect, paint);

      final textPainter = TextPainter(
        text: TextSpan(
          text: '[$signal] $pattern (${confidence.toStringAsFixed(0)}%)',
          style: TextStyle(
            color: sigColor,
            fontSize: 10,
            fontWeight: FontWeight.bold,
            backgroundColor: Colors.black.withOpacity(0.6),
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      
      textPainter.paint(
        canvas,
        Offset(rect.left, rect.top - textPainter.height),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
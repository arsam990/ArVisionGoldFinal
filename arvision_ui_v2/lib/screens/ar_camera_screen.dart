import 'dart:convert';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../services/api_service.dart';

class ARCameraScreen extends StatefulWidget {
  const ARCameraScreen({super.key});

  @override
  State<ARCameraScreen> createState() => _ARCameraScreenState();
}

class _ARCameraScreenState extends State<ARCameraScreen> {
  CameraController? _cameraController;
  bool _isInitializing = true;
  String? _errorMessage;

  bool _isProcessing = false;
  Uint8List? _capturedImageBytes;
  List<dynamic> _detections = [];
  Size _backendImageSize = Size.zero;
  String? _verdict;
  Map<String, dynamic>? _quantData;

  // 1. Naye variables Timeframe selection ke liye
  String _selectedTimeframe = '1d';
  final List<String> _timeframes = ['5m', '15m', '1h', '1d'];

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        setState(() {
          _errorMessage = 'No camera found on this device or browser.';
          _isInitializing = false;
        });
        return;
      }

      _cameraController = kIsWeb
          ? CameraController(
              cameras.first,
              ResolutionPreset.medium,
              enableAudio: false,
              imageFormatGroup: ImageFormatGroup.jpeg,
            )
          : CameraController(
              cameras.first,
              ResolutionPreset.high,
              enableAudio: false,
            );

      await _cameraController!.initialize();
      if (!mounted) return;

      setState(() {
        _isInitializing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Camera Error: $e';
        _isInitializing = false;
      });
    }
  }

  Future<void> _captureAndScan() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) return;

    setState(() {
      _isProcessing = true;
      _detections = [];
      _verdict = null;
      _quantData = null;
    });

    try {
      final XFile imageFile = await controller.takePicture();
      final bytes = await imageFile.readAsBytes();

      if (!mounted) return;
      setState(() {
        _capturedImageBytes = bytes;
      });

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiService.baseUrl}/api/ar_vision'),
      );

      // 2. Backend ko selected timeframe bhejne ke liye line
      request.fields['timeframe'] = _selectedTimeframe;

      request.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: 'capture.jpg'),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (!mounted) return;

      if (response.statusCode == 200) {
        final result = json.decode(response.body) as Map<String, dynamic>;
        if (result['status'] == 'success') {
          final resolution = result['resolution'] as Map<String, dynamic>?;
          setState(() {
            if (resolution != null) {
              _backendImageSize = Size(
                (resolution['width'] as num).toDouble(),
                (resolution['height'] as num).toDouble(),
              );
            }
            _verdict = result['verdict']?.toString();
            _quantData = result['quant_data'] as Map<String, dynamic>?;
            _detections = result['detections'] as List<dynamic>? ?? [];
          });
        }
      } else {
        throw Exception('Server returned ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('AR Processing Error: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('AR scan failed: $e'),
          backgroundColor: Colors.red.shade900,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
      }
    }
  }

  void _resetCamera() async {
    // 1. UI ko wapas clear karo aur loading state on karo
    setState(() {
      _isInitializing = true; 
      _capturedImageBytes = null;
      _detections = [];
      _backendImageSize = Size.zero;
      _verdict = null;
      _quantData = null;
    });

    // 2. THE BULLETPROOF FIX: Stuck hardware camera ko force-kill karo
    try {
      await _cameraController?.dispose();
    } catch (e) {
      debugPrint('Camera dispose error: $e');
    }

    // 3. Camera ko foran naye sire se start karo (jaise screen pehli dafa khuli ho)
    await _initCamera();
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitializing) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: CircularProgressIndicator(color: Colors.cyan),
        ),
      );
    }
    if (_errorMessage != null) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          iconTheme: const IconThemeData(color: Colors.cyanAccent),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ),
      );
    }

    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Text(
            'Camera unavailable.',
            style: TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text(
          'AR VISION SCANNER',
          style: TextStyle(color: Colors.cyanAccent, letterSpacing: 2),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.cyanAccent),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_capturedImageBytes == null)
            CameraPreview(controller)
          else
            Stack(
              fit: StackFit.expand,
              children: [
                Image.memory(
                  _capturedImageBytes!,
                  fit: BoxFit.cover,
                ),
                if (_detections.isNotEmpty)
                  CustomPaint(
                    painter: ARBoxPainter(
                      detections: _detections,
                      backendImageSize: _backendImageSize,
                    ),
                  ),
              ],
            ),
          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.cyanAccent),
                    SizedBox(height: 20),
                    Text(
                      'AI Processing...',
                      style: TextStyle(
                        color: Colors.cyanAccent,
                        fontSize: 18,
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          
          // 4. Timeframe Selector Dropdown Overlay
          Positioned(
            top: 16, // Thora set kiya hai taake app bar ke fauran neechay aaye
            right: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.cyanAccent, width: 1), // Cyberpunk theme matching
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _selectedTimeframe,
                  dropdownColor: Colors.black87,
                  icon: const Icon(Icons.arrow_drop_down, color: Colors.cyanAccent),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                  items: _timeframes.map((String tf) {
                    return DropdownMenuItem<String>(
                      value: tf,
                      child: Text(tf),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    if (newValue != null) {
                      setState(() {
                        _selectedTimeframe = newValue;
                      });
                    }
                  },
                ),
              ),
            ),
          ),

          Positioned(
            bottom: 110,
            left: 16,
            right: 16,
            child: _buildVerdictBanner(),
          ),
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_capturedImageBytes == null)
                  FloatingActionButton(
                    heroTag: 'capture_btn',
                    backgroundColor: Colors.cyanAccent,
                    onPressed: _isProcessing ? null : _captureAndScan,
                    child: const Icon(
                      Icons.camera_alt,
                      color: Colors.black,
                      size: 30,
                    ),
                  )
                else
                  FloatingActionButton.extended(
                    heroTag: 'retake_btn',
                    backgroundColor: Colors.white24,
                    icon: const Icon(Icons.refresh, color: Colors.white),
                    label: const Text(
                      'RESCAN',
                      style: TextStyle(color: Colors.white),
                    ),
                    onPressed: _resetCamera,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerdictBanner() {
    if (_capturedImageBytes == null || _isProcessing || _verdict == null) {
      return const SizedBox.shrink();
    }

    final verdict = _verdict!.toUpperCase();
    final Color verdictColor = switch (verdict) {
      'BUY' => Colors.greenAccent,
      'SELL' => Colors.redAccent,
      _ => Colors.amberAccent,
    };

    final confidence = (_quantData?['confidence'] as num?)?.toDouble();
    final confidenceText = confidence == null
        ? ''
        : '  •  ${confidence.toStringAsFixed(1)}% confidence';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.78),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: verdictColor.withOpacity(0.9), width: 1.8),
        boxShadow: [
          BoxShadow(
            color: verdictColor.withOpacity(0.25),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.insights_rounded, color: verdictColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'VERDICT: $verdict$confidenceText',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: verdictColor,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ARBoxPainter extends CustomPainter {
  final List<dynamic> detections;
  final Size backendImageSize;

  ARBoxPainter({required this.detections, required this.backendImageSize});

  @override
  void paint(Canvas canvas, Size size) {
    if (backendImageSize.width == 0 || backendImageSize.height == 0) return;

    final double scaleX = size.width / backendImageSize.width;
    final double scaleY = size.height / backendImageSize.height;

    for (final det in detections) {
      final List<dynamic> box = det['box'];
      final String signal = det['signal']?.toString() ?? '';
      final String pattern = det['pattern']?.toString() ?? '';
      final double conf = (det['confidence'] as num?)?.toDouble() ?? 0;

      final rect = Rect.fromLTRB(
        box[0] * scaleX,
        box[1] * scaleY,
        box[2] * scaleX,
        box[3] * scaleY,
      );

      final normalizedSignal = signal.toUpperCase();
      final Color color = normalizedSignal.contains('BUY')
          ? Colors.greenAccent
          : normalizedSignal.contains('SELL')
          ? Colors.redAccent
          : Colors.amberAccent;

      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0;

      canvas.drawRect(rect, paint);

      final label = signal.isEmpty
          ? '$pattern (${conf.toStringAsFixed(0)}%)'
          : '[$signal] $pattern (${conf.toStringAsFixed(0)}%)';

      final textSpan = TextSpan(
        text: ' $label ',
        style: TextStyle(
          color: Colors.black,
          backgroundColor: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      );
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(rect.left, rect.top - 20));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
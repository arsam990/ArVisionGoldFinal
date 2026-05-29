import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:math' as math;
import '../theme/app_theme.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/glass_shell.dart';
import '../widgets/gradient_button.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<OHLCCandle> _liveData = [];
  bool _isLoading = true;
  String? _error;
  
  String _selectedTimeframe = '15m'; 
  double _minPrice = 0;
  double _maxPrice = 0;

  @override
  void initState() {
    super.initState();
    _fetchLiveChart();
  }

  Future<void> _fetchLiveChart() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.get(Uri.parse('${ApiService.baseUrl}/api/quant/chart?timeframe=$_selectedTimeframe'));
      
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        final List<dynamic> data = decoded['data'];
        
        if (data.isEmpty) throw Exception("No data received");

        List<OHLCCandle> parsedCandles = [];
        double currentMin = double.infinity;
        double currentMax = 0;

        for (var item in data) {
          double o = item['open'].toDouble();
          double h = item['high'].toDouble();
          double l = item['low'].toDouble();
          double c = item['close'].toDouble();
          
          parsedCandles.add(OHLCCandle(open: o, high: h, low: l, close: c));
          
          if (l < currentMin) currentMin = l;
          if (h > currentMax) currentMax = h;
        }

        setState(() {
          _liveData = parsedCandles;
          _minPrice = currentMin - 2; 
          _maxPrice = currentMax + 2; 
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = "Server Error: ${response.statusCode}";
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = "API Connection Failed.";
        _isLoading = false;
      });
    }
  }

  Widget _timeframeTabs() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal, 
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: ['5m', '15m', '1h', '1d'].map((tf) {
          bool isSelected = _selectedTimeframe == tf;
          return GestureDetector(
            onTap: () {
              if (!isSelected) {
                setState(() => _selectedTimeframe = tf);
                _fetchLiveChart(); 
              }
            },
            child: Container(
              margin: const EdgeInsets.only(left: 6),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected ? ARVisionTheme.neonCyan.withOpacity(0.2) : Colors.transparent,
                border: Border.all(color: isSelected ? ARVisionTheme.neonCyan : ARVisionTheme.glassBorder),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                tf.toUpperCase(), 
                style: TextStyle(
                  color: isSelected ? ARVisionTheme.neonCyan : Colors.white, 
                  fontSize: 10
                )
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      currentIndex: 0,
      onTab: (i) {
        if (i == 1 && AuthService.isLoggedIn) {
          Navigator.pushReplacementNamed(context, '/predict');
        } else if (i == 2 || (!AuthService.isLoggedIn && i == 1)) {
          Navigator.pushReplacementNamed(context, '/data');
        }
      },
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _hero(context),
            const SizedBox(height: 28),
            
            // 🚀 FIX: Expanded lagaya taake Row ki chaurai control ho
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('MARKET ACTION (XAU)',
                    style: TextStyle(
                        color: ARVisionTheme.neonGold,
                        letterSpacing: 3,
                        fontSize: 12,
                        fontWeight: FontWeight.w800)),
                const SizedBox(width: 8),
                Expanded(child: _timeframeTabs()), // <--- OVERFLOW FIX
              ],
            ),
            const SizedBox(height: 14),
            _buildCandlestickChart(),
            const SizedBox(height: 36),

            const Text('QUICK ACCESS',
                style: TextStyle(
                    color: ARVisionTheme.inkMuted,
                    letterSpacing: 3,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 14),
            _quickGrid(context),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _hero(BuildContext ctx) {
    return GlassShell(
      padding: const EdgeInsets.all(28),
      glowColor: ARVisionTheme.neonGold,
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('VISION GOLD PROTOCOL',
                    style: TextStyle(
                        color: ARVisionTheme.neonGold,
                        letterSpacing: 4,
                        fontSize: 12)),
                const SizedBox(height: 8),
                const Text(
                  'Vision meets Quant.',
                  style: TextStyle(
                      color: ARVisionTheme.inkPrimary,
                      fontSize: 30,
                      fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 10),
                const Text(
                  'A multimodal trading intelligence layer combining computer vision pattern recognition with 12+ quantitative ML models for institutional-grade signal synthesis.',
                  style: TextStyle(color: ARVisionTheme.inkMuted, height: 1.5),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: 220,
                  child: GradientButton(
                    label: AuthService.isLoggedIn ? 'ENTER TERMINAL' : 'LOGIN TO TRADE',
                    icon: AuthService.isLoggedIn ? Icons.arrow_forward_rounded : Icons.lock,
                    onPressed: () {
                      if (AuthService.isLoggedIn) {
                        Navigator.pushReplacementNamed(ctx, '/predict');
                      } else {
                        Navigator.pushReplacementNamed(ctx, '/login');
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          if (MediaQuery.of(ctx).size.width > 700)
            Expanded(
              flex: 1,
              child: Center(
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const RadialGradient(
                      colors: [ARVisionTheme.neonGold, Colors.transparent],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: ARVisionTheme.neonGold.withOpacity(0.5),
                        blurRadius: 60,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.auto_awesome,
                      color: Colors.black, size: 64),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCandlestickChart() {
    if (_isLoading) {
      return const GlassShell(
        padding: EdgeInsets.all(20),
        child: AspectRatio(
          aspectRatio: 2.2,
          child: Center(child: CircularProgressIndicator(color: ARVisionTheme.neonGold)),
        ),
      );
    }

    if (_error != null) {
      return GlassShell(
        padding: const EdgeInsets.all(20),
        child: AspectRatio(
          aspectRatio: 2.2,
          child: Center(child: Text(_error!, style: const TextStyle(color: ARVisionTheme.neonRed))),
        ),
      );
    }

    double step = (_maxPrice - _minPrice) / 5;
    List<double> priceLabels = [
      _maxPrice,
      _maxPrice - step,
      _maxPrice - (step * 2),
      _maxPrice - (step * 3),
      _maxPrice - (step * 4),
      _minPrice,
    ];

    return GlassShell(
      padding: const EdgeInsets.all(20),
      child: AspectRatio(
        aspectRatio: 2.2, 
        child: Row(
          children: [
            Expanded(
              child: CustomPaint(
                painter: CandlestickPainter(
                  candles: _liveData, 
                  minPrice: _minPrice, 
                  maxPrice: _maxPrice
                ),
                child: Container(),
              ),
            ),
            Container(
              width: 50,
              padding: const EdgeInsets.only(left: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: priceLabels.map((price) => Text(
                  price.toStringAsFixed(1), 
                  style: const TextStyle(color: ARVisionTheme.inkMuted, fontSize: 10)
                )).toList(),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _quickGrid(BuildContext ctx) {
    final wide = MediaQuery.of(ctx).size.width > 700;
    final items = [
      ('Vision Terminal', AuthService.isLoggedIn ? 'Run AI diagnostics on charts.' : 'Login Required to Access',
          AuthService.isLoggedIn ? Icons.center_focus_strong : Icons.lock, 
          ARVisionTheme.neonCyan, AuthService.isLoggedIn ? '/predict' : '/login'),
      ('Quant Models', '12 ML engines, live news sentiment.',
          Icons.analytics_rounded, ARVisionTheme.neonViolet, '/data'),
      ('Portfolio', 'Manage simulated assets.', Icons.pie_chart_rounded,
          ARVisionTheme.neonGold, null),
      ('Alerts', 'Configure webhook signals.', Icons.notifications_active_rounded,
          ARVisionTheme.neonLime, null),
    ];

    return GridView.count(
      crossAxisCount: wide ? 4 : 2,
      shrinkWrap: true,
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      // 🚀 FIX: Mobile screen par AspectRatio 0.85 kar diya taake height barh jaye aur overflow na ho
      childAspectRatio: wide ? 1.2 : 0.85, 
      physics: const NeverScrollableScrollPhysics(),
      children: items
          .map((e) => InkWell(
                onTap: e.$5 != null
                    ? () => Navigator.pushReplacementNamed(ctx, e.$5!)
                    : null,
                child: GlassShell(
                  padding: const EdgeInsets.all(12),
                  glowColor: e.$4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(e.$3, color: e.$4, size: 26),
                      const Spacer(), // 🚀 FIX: Automatically push text to bottom without breaking
                      Text(e.$1,
                          maxLines: 1, // 🚀 FIX: Force single line to avoid wrap-overflow
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: ARVisionTheme.inkPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(e.$2,
                          maxLines: 2, // 🚀 FIX: Force dual line
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: ARVisionTheme.inkMuted, fontSize: 10)),
                    ],
                  ),
                ),
              ))
          .toList(),
    );
  }
}

class OHLCCandle {
  final double open;
  final double high;
  final double low;
  final double close;

  OHLCCandle({required this.open, required this.high, required this.low, required this.close});
  bool get isBullish => close >= open;
}

class CandlestickPainter extends CustomPainter {
  final List<OHLCCandle> candles;
  final double minPrice;
  final double maxPrice;
  
  CandlestickPainter({required this.candles, required this.minPrice, required this.maxPrice});

  @override
  void paint(Canvas canvas, Size size) {
    if (candles.isEmpty) return;

    double priceRange = maxPrice - minPrice;
    if (priceRange == 0) priceRange = 1; 

    final gridPaint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..strokeWidth = 1;
    for (double i = 0; i < size.width; i += size.width / 6) {
      canvas.drawLine(Offset(i, 0), Offset(i, size.height), gridPaint);
    }
    for (double i = 0; i < size.height; i += size.height / 4) {
      canvas.drawLine(Offset(0, i), Offset(size.width, i), gridPaint);
    }

    double candleSpacing = size.width / candles.length;
    double candleWidth = candleSpacing * 0.6; 

    final bullPaint = Paint()..color = ARVisionTheme.neonLime..style = PaintingStyle.fill;
    final bearPaint = Paint()..color = ARVisionTheme.neonRed..style = PaintingStyle.fill;
    
    final bullWick = Paint()..color = ARVisionTheme.neonLime..strokeWidth = 1.5;
    final bearWick = Paint()..color = ARVisionTheme.neonRed..strokeWidth = 1.5;

    for (int i = 0; i < candles.length; i++) {
      final candle = candles[i];
      double x = (i * candleSpacing) + (candleSpacing / 2); 

      double highY = size.height - ((candle.high - minPrice) / priceRange) * size.height;
      double lowY = size.height - ((candle.low - minPrice) / priceRange) * size.height;
      double openY = size.height - ((candle.open - minPrice) / priceRange) * size.height;
      double closeY = size.height - ((candle.close - minPrice) / priceRange) * size.height;

      final wickPaint = candle.isBullish ? bullWick : bearWick;
      final bodyPaint = candle.isBullish ? bullPaint : bearPaint;

      canvas.drawLine(Offset(x, highY), Offset(x, lowY), wickPaint);

      double topY = math.min(openY, closeY);
      double bottomY = math.max(openY, closeY);
      
      if (bottomY - topY < 1) bottomY = topY + 1;

      canvas.drawRect(
        Rect.fromLTRB(x - (candleWidth / 2), topY, x + (candleWidth / 2), bottomY),
        bodyPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
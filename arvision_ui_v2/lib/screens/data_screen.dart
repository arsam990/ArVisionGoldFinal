import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../theme/app_theme.dart';
import '../widgets/app_scaffold.dart';
import '../widgets/glass_shell.dart';
import '../services/api_service.dart';

class DataScreen extends StatefulWidget {
  const DataScreen({super.key});

  @override
  State<DataScreen> createState() => _DataScreenState();
}

class _DataScreenState extends State<DataScreen> {
  String _selectedTimeframe = '15m'; 
  Map<String, dynamic>? _metricsData;
  bool _isLoading = true;
  String? _errorMessage;

  List<dynamic> _liveNews = [];
  bool _isNewsLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchMetrics();
    _fetchNews();
  }

  // 1. Fetch AI Metrics
  Future<void> _fetchMetrics() async {
    try {
      final apiUrl = '${ApiService.baseUrl}/api/quant/metrics';
      final response = await http.get(Uri.parse(apiUrl));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _metricsData = data['data'];
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = "Server Error: ${response.statusCode}";
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = "API Error: Ensure Backend is Running!";
        _isLoading = false;
      });
    }
  }

  // 2. Fetch Live News
  Future<void> _fetchNews() async {
    try {
      final apiUrl = '${ApiService.baseUrl}/api/market/news';
      final response = await http.get(Uri.parse(apiUrl));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _liveNews = data['data'];
          _isNewsLoading = false;
        });
      }
    } catch (e) {
      debugPrint("News API Error: $e");
      setState(() => _isNewsLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width > 820;
    
    return AppScaffold(
      currentIndex: 2,
      onTab: (i) {
        if (i == 0) Navigator.pushReplacementNamed(context, '/home');
        if (i == 1) Navigator.pushReplacementNamed(context, '/predict');
      },
      child: wide
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _modelsPanel()),
                Expanded(child: _newsPanel()),
              ],
            )
          : DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: ARVisionTheme.glassGradient,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: ARVisionTheme.glassBorder),
                    ),
                    child: const TabBar(
                      indicator: UnderlineTabIndicator(
                        borderSide: BorderSide(color: ARVisionTheme.neonCyan, width: 3),
                      ),
                      labelColor: ARVisionTheme.inkPrimary,
                      unselectedLabelColor: ARVisionTheme.inkMuted,
                      tabs: [Tab(text: 'AI MODELS'), Tab(text: 'MARKET NEWS')],
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [_modelsPanel(), _newsPanel()],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _modelsPanel() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: ARVisionTheme.neonCyan));
    }

    if (_errorMessage != null) {
      return Center(child: Text(_errorMessage!, style: const TextStyle(color: ARVisionTheme.neonRed)));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('QUANTITATIVE MODELS',
              style: TextStyle(
                  color: ARVisionTheme.neonViolet,
                  letterSpacing: 4,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          
          _timeframeTabs(),
          const SizedBox(height: 24),
          
          if (_metricsData != null && _metricsData![_selectedTimeframe] != null)
            ..._buildModelsList(_metricsData![_selectedTimeframe]['models']),
        ],
      ),
    );
  }

  Widget _timeframeTabs() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: ['5m', '15m', '1h', '1d'].map((tf) {
        bool isSelected = _selectedTimeframe == tf;
        return GestureDetector(
          onTap: () => setState(() => _selectedTimeframe = tf),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? ARVisionTheme.neonCyan.withOpacity(0.2) : Colors.transparent,
              border: Border.all(color: isSelected ? ARVisionTheme.neonCyan : ARVisionTheme.glassBorder),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(tf.toUpperCase(), style: TextStyle(color: isSelected ? ARVisionTheme.neonCyan : Colors.white)),
          ),
        );
      }).toList(),
    );
  }

  List<Widget> _buildModelsList(Map<String, dynamic> models) {
    List<Widget> widgets = [];
    models.forEach((modelName, stats) {
      widgets.add(_modelCard(modelName, stats));
      widgets.add(const SizedBox(height: 16));
    });
    return widgets;
  }

  Widget _modelCard(String modelName, Map<String, dynamic> stats) {
    final matrix = stats['matrix'];
    
    return GlassShell(
      glowColor: ARVisionTheme.neonViolet,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$modelName — Performance',
                style: const TextStyle(
                    color: ARVisionTheme.inkPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            Row(
              children: [
                _metric('F1-SCORE', '${stats['f1_score']}', ARVisionTheme.neonCyan),
                _metric('ACCURACY', '${stats['accuracy']}%', ARVisionTheme.neonGold),
              ],
            ),
            const SizedBox(height: 24),
            const Text('CONFUSION MATRIX',
                style: TextStyle(
                    color: ARVisionTheme.inkMuted, letterSpacing: 3, fontSize: 11)),
            const SizedBox(height: 10),
            _dynamicMatrix(matrix),
            if (stats['warning'] != null) ...[
              const SizedBox(height: 10),
              Text(stats['warning'], style: const TextStyle(color: ARVisionTheme.neonRed, fontSize: 11, fontStyle: FontStyle.italic)),
            ]
          ],
        ),
      ),
    );
  }

  Widget _metric(String l, String v, Color c) => Expanded(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            border: Border.all(color: ARVisionTheme.glassBorder),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l, style: TextStyle(color: c, fontSize: 10, letterSpacing: 2)),
              const SizedBox(height: 6),
              Text(v,
                  style: const TextStyle(
                      color: ARVisionTheme.inkPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      );

  Widget _dynamicMatrix(Map<String, dynamic> m) {
    final data = [
      ['', 'Pred ↑', 'Pred ↓'],
      ['Real ↑', '${m['tp'] ?? 0}', '${m['fn'] ?? 0}'],
      ['Real ↓', '${m['fp'] ?? 0}', '${m['tn'] ?? 0}'],
    ];
    return Table(
      border: TableBorder.all(color: ARVisionTheme.glassBorder),
      children: data
          .map((row) => TableRow(
                children: row
                    .map((c) => Padding(
                          padding: const EdgeInsets.all(10),
                          child: Text(c,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: c.startsWith('Real') || c.startsWith('Pred')
                                    ? ARVisionTheme.inkMuted
                                    : ARVisionTheme.inkPrimary,
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w700,
                              )),
                        ))
                    .toList(),
              ))
          .toList(),
    );
  }

  Widget _newsPanel() {
    if (_isNewsLoading) {
      return const Center(child: CircularProgressIndicator(color: ARVisionTheme.neonGold));
    }

    // Fallback if API fails
    if (_liveNews.isEmpty) {
      return const Center(child: Text("No live news available.", style: TextStyle(color: Colors.white)));
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('LIVE MARKET INTELLIGENCE',
            style: TextStyle(
                color: ARVisionTheme.neonGold,
                letterSpacing: 4,
                fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        // ✨ YAHAN JSON FIX HUA HAI (n['key'] instead of n.$1)
        ..._liveNews.map((n) {
          final headline = n['headline'] ?? 'Market Event';
          final time = n['datetime']?.toString() ?? 'Recent';
          final sentiment = n['sentiment'] ?? 0; // Default sentiment 0

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: GlassShell(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(headline,
                            style: const TextStyle(
                                color: ARVisionTheme.inkPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 14)),
                        const SizedBox(height: 4),
                        Text(time,
                            style: const TextStyle(
                                color: ARVisionTheme.inkMuted, fontSize: 11)),
                      ],
                    ),
                  ),
                  _sentimentTag(sentiment),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _sentimentTag(int s) {
    final (c, txt) = switch (s) {
      1 => (ARVisionTheme.neonLime, '+1'),
      -1 => (ARVisionTheme.neonRed, '-1'),
      _ => (ARVisionTheme.inkMuted, '0'),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: c.withOpacity(0.15),
        border: Border.all(color: c.withOpacity(0.6)),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: c.withOpacity(0.3), blurRadius: 10)],
      ),
      child: Text(txt,
          style: TextStyle(color: c, fontWeight: FontWeight.w800, fontSize: 12)),
    );
  }
}
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_shell.dart';
import '../services/api_service.dart';

class ProfileScreen extends StatefulWidget {
  final int userId;

  const ProfileScreen({super.key, required this.userId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _email = 'Loading...';
  int _predictionCount = 0;
  List<dynamic> _history = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchProfileData();
  }

  Future<void> _fetchProfileData() async {
    try {
      final url = Uri.parse('${ApiService.baseUrl}/api/profile/${widget.userId}');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final resData = jsonDecode(response.body);
        setState(() {
          _email = resData['data']['email'];
          _predictionCount = resData['data']['prediction_count'];
          _history = resData['data']['history'];
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() { _isLoading = false; });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading profile data: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050816),
      appBar: AppBar(
        title: Text('OPERATOR PROFILE', style: GoogleFonts.orbitron(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: ARVisionTheme.neonCyan),
          onPressed: () {
            // BACK BUTTON ROUTE FIXED
            Navigator.pushReplacementNamed(context, '/home');
          },
        ),
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: ARVisionTheme.neonCyan))
        : SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. PROFILE INFO CARD
                GlassShell(
                  glowColor: ARVisionTheme.neonCyan,
                  glowOpacity: 0.15,
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 35,
                        backgroundColor: ARVisionTheme.neonCyan.withOpacity(0.1),
                        child: const Icon(Icons.psychology, size: 40, color: ARVisionTheme.neonCyan),
                      ),
                      const SizedBox(width: 20),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('OPERATOR IDENTITY', style: GoogleFonts.orbitron(fontSize: 12, color: ARVisionTheme.inkMuted, letterSpacing: 1)),
                          const SizedBox(height: 4),
                          Text(_email, style: const TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold)),
                        ],
                      )
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // 2. COUNTER CARD
                GlassShell(
                  glowColor: ARVisionTheme.neonGold,
                  glowOpacity: 0.15,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('TOTAL QUANT DIAGNOSTICS RUN', style: GoogleFonts.orbitron(fontSize: 12, color: ARVisionTheme.inkMuted, letterSpacing: 1)),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('$_predictionCount', style: GoogleFonts.orbitron(fontSize: 42, color: ARVisionTheme.neonGold, fontWeight: FontWeight.bold)),
                          const Icon(Icons.analytics, size: 48, color: Colors.white10),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),

                // 3. HISTORY HEADER
                Text('TRANSACTION ARCHIVE / RECORDS', style: GoogleFonts.orbitron(fontSize: 14, color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 1)),
                const SizedBox(height: 16),

                // 4. HISTORY LIST
                _history.isEmpty 
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32.0),
                      child: Center(child: Text('No historical predictions found in mainframe database.', style: TextStyle(color: ARVisionTheme.inkMuted))),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _history.length,
                      itemBuilder: (context, index) {
                        final item = _history[index];
                        final isBuy = item['verdict'] == 'BUY';
                        final isSell = item['verdict'] == 'SELL';
                        
                        Color tagColor = Colors.white54;
                        if (isBuy) tagColor = const Color(0xFF43FFB0);
                        if (isSell) tagColor = const Color(0xFFFF5A7A);

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.02),
                            border: Border.all(color: tagColor.withOpacity(0.15), width: 1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('DIAGNOSTIC BLOCK #${item['id']}', style: GoogleFonts.orbitron(fontSize: 11, color: ARVisionTheme.inkMuted)),
                                  const SizedBox(height: 4),
                                  Text(item['date'], style: const TextStyle(fontSize: 12, color: Colors.white60)),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                decoration: BoxDecoration(
                                  color: tagColor.withOpacity(0.05),
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: tagColor.withOpacity(0.3))
                                ),
                                child: Text(
                                  item['verdict'], 
                                  style: GoogleFonts.orbitron(fontSize: 12, fontWeight: FontWeight.bold, color: tagColor),
                                ),
                              )
                            ],
                          ),
                        );
                      },
                    ),
                
                // 5. EXIT BUTTON (Correctly placed inside the Column's children array)
                const SizedBox(height: 40),
                Center(
                  child: TextButton.icon(
                    onPressed: () => Navigator.pushReplacementNamed(context, '/home'),
                    icon: const Icon(Icons.exit_to_app, color: ARVisionTheme.inkMuted),
                    label: const Text('RETURN TO TERMINAL', style: TextStyle(color: ARVisionTheme.inkMuted, letterSpacing: 2)),
                  ),
                ),
                const SizedBox(height: 20),
              ], // End of Column children
            ),
          ),
    );
  }
}
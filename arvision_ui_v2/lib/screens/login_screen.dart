import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart'; // REQUIRED FOR CLICKABLE TEXT
import 'dart:convert'; // REQUIRED FOR JSON
import 'package:http/http.dart' as http; // REQUIRED FOR API CALLS
import 'dart:math' as math;
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_shell.dart';
import '../widgets/gradient_button.dart';
import '../widgets/neon_input.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late final TapGestureRecognizer _registerRecognizer;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
    // Register button link ko active (clickable) banana
    _registerRecognizer = TapGestureRecognizer()..onTap = _handleRegister;
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _registerRecognizer.dispose();
    super.dispose();
  }

  // Yeh function database tak data lekar jayega
  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: Email and Password are required!')),
      );
      return;
    }

    try {
      // DHYAN RAHE: 127.0.0.1 ki jagah  likhna hai CORS block se bachne ke liye
      final url = Uri.parse('${ApiService.baseUrl}/api/login'); 
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"email": email, "password": password}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        int userId = data['user']['id'];

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Login Successful!'), backgroundColor: Colors.green),
        );
        AuthService.login(userId);

        // Login pass ho gaya, ab next screen par jao
        Navigator.pushReplacementNamed(context, '/home', arguments: userId);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Login Failed: ${response.body}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Server Error: $e')),
      );
    }
  }

  // ==========================================
  // REAL BACKEND INTEGRATION LOGIC STARTS HERE
  // ==========================================

  // 1. REGISTER FUNCTION
  Future<void> _handleRegister() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Error: Email and Password are required!')),
      );
      return;
    }

    try {
      final url = Uri.parse('${ApiService.baseUrl}/api/register');
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"email": email, "password": password}),
      );

      if (response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Registration Successful! You can now Login.'),
              backgroundColor: Colors.green),
        );
      } else {
        final errorData = jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Registration Failed: ${errorData["detail"]}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Server Connection Error: $e')),
      );
    }
  }

  // ==========================================
  // UI BUILDER (YOUR ORIGINAL DESIGN)
  // ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: FullBackgroundChartPainter(),
            ),
          ),
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isWideScreen = constraints.maxWidth >= 1000;
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: isWideScreen
                        ? _buildWideLayout(constraints)
                        : _buildMobileLayout(constraints),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWideLayout(BoxConstraints constraints) {
    return Row(
      children: [
        Expanded(
          flex: 1,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 60),
            color: Colors.transparent,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ARVISION\nGOLD',
                  style: GoogleFonts.orbitron(
                    fontSize: 56,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                    color: Colors.white,
                    height: 1.05,
                    shadows: [
                      Shadow(
                        color: ARVisionTheme.neonCyan.withOpacity(0.5),
                        blurRadius: 18,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Futuristic Multimodal Trading Intelligence Layer',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontSize: 16,
                        color: ARVisionTheme.inkMuted,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 0.5,
                      ),
                ),
                const SizedBox(height: 48),
                Center(
                  child: Container(
                    width: 260,
                    height: 260,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: ARVisionTheme.neonGold.withOpacity(0.45),
                          blurRadius: 80,
                          spreadRadius: 18,
                        ),
                      ],
                    ),
                    child: Center(
                      child: _buildLocalImageLogo(size: 300),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          flex: 1,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 60),
            color: Colors.transparent,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildAuthFormCard(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout(BoxConstraints constraints) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                'ARVISION\nGOLD',
                textAlign: TextAlign.center,
                style: GoogleFonts.orbitron(
                  fontSize: 38,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  color: Colors.white,
                  height: 1.05,
                  shadows: [
                    Shadow(
                      color: ARVisionTheme.neonCyan.withOpacity(0.45),
                      blurRadius: 14,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Futuristic Multimodal Trading Intelligence Layer',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 13,
                      color: ARVisionTheme.inkMuted,
                      fontWeight: FontWeight.w400,
                      letterSpacing: 0.3,
                    ),
              ),
              const SizedBox(height: 32),
              Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: ARVisionTheme.neonGold.withOpacity(0.4),
                      blurRadius: 55,
                      spreadRadius: 12,
                    ),
                  ],
                ),
                child: Center(
                  child: _buildLocalImageLogo(size: 140),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: _buildAuthFormCard(),
        ),
      ],
    );
  }

  Widget _buildLocalImageLogo({double size = 100}) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: size * 1.2,
          height: size * 1.2,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFFD54F).withOpacity(0.45),
                blurRadius: size * 0.8,
                spreadRadius: size * 0.1,
              ),
            ],
          ),
        ),
        SizedBox(
          width: size,
          height: size,
          child: Image.asset(
            'assets/gold_brick.png',
            fit: BoxFit.contain,
          ),
        ),
      ],
    );
  }

  Widget _buildAuthFormCard() {
    return GlassShell(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 36),
      glowColor: ARVisionTheme.neonGold,
      glowOpacity: 0.20,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Welcome back, Operator',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: ARVisionTheme.inkPrimary,
                  letterSpacing: 0.8,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Secure session handshake required',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  color: ARVisionTheme.inkMuted,
                  fontWeight: FontWeight.w400,
                  letterSpacing: 0.3,
                ),
          ),
          const SizedBox(height: 28),
          NeonInput(
            controller: _emailController,
            label: 'Email',
            icon: Icons.mail_outline,
          ),
          const SizedBox(height: 16),
          NeonInput(
            controller: _passwordController,
            label: 'Password',
            icon: Icons.lock_outline,
            obscure: true,
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () {},
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
              ),
              child: Text(
                'Forgot Password?',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: ARVisionTheme.inkMuted,
                      fontWeight: FontWeight.w400,
                      decoration: TextDecoration.none,
                    ),
              ),
            ),  
          ),
          const SizedBox(height: 20),
          
          // ==============================
          // WIRED UP LOGIN BUTTON
          // ==============================
          GradientButton(
            onPressed: _handleLogin, // Calls the backend API now!
            label: 'LOGIN',
            icon: Icons.bolt,
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Divider(
                  color: ARVisionTheme.neonGold.withOpacity(0.15),
                  thickness: 1,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  'or',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: ARVisionTheme.inkMuted,
                        fontWeight: FontWeight.w400,
                        letterSpacing: 0.3,
                      ),
                ),
              ),
              Expanded(
                child: Divider(
                  color: ARVisionTheme.neonGold.withOpacity(0.15),
                  thickness: 1,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildSocialLoginButton(
                icon: Icons.security_outlined,
                label: 'Google',
                onPressed: () {},
              ),
              const SizedBox(width: 12),
              _buildSocialLoginButton(
                icon: Icons.apple,
                label: 'Apple',
                onPressed: () {},
              ),
            ],
          ),
          const SizedBox(height: 20),
          
          // ==============================
          // WIRED UP REGISTER LINK
          // ==============================
          RichText(
            text: TextSpan(
              text: 'Don\'t have an operator account? ',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    color: ARVisionTheme.inkMuted,
                    fontWeight: FontWeight.w400,
                    letterSpacing: 0.3,
                  ),
              children: [
                TextSpan(
                  text: 'Register Now',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: ARVisionTheme.neonCyan,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.4,
                        decoration: TextDecoration.underline,
                      ),
                  recognizer: _registerRecognizer, // Calls the API Now!
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSocialLoginButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return InkWell(
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(
            color: ARVisionTheme.neonGold.withOpacity(0.2),
            width: 1,
          ),
          borderRadius: BorderRadius.circular(8),
          color: ARVisionTheme.neonGold.withOpacity(0.05),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: ARVisionTheme.neonGold,
              size: 16,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 11,
                    color: ARVisionTheme.neonGold,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class FullBackgroundChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF050816),
          Color(0xFF08111F),
          Color(0xFF04070F),
        ],
      ).createShader(
        Rect.fromLTWH(0, 0, size.width, size.height),
      );

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      bgPaint,
    );

    final gridPaint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..strokeWidth = 1;

    for (double i = 0; i < size.width; i += 48) {
      canvas.drawLine(
        Offset(i, 0),
        Offset(i, size.height),
        gridPaint,
      );
    }

    for (double i = 0; i < size.height; i += 48) {
      canvas.drawLine(
        Offset(0, i),
        Offset(size.width, i),
        gridPaint,
      );
    }

    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF8CFF00).withOpacity(0.35),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.45, size.height * 0.55),
          radius: size.width * 0.4,
        ),
      );

    canvas.drawCircle(
      Offset(size.width * 0.45, size.height * 0.55),
      size.width * 0.4,
      glowPaint,
    );

    final bullPaint = Paint()
      ..color = const Color(0xFF43FFB0).withOpacity(0.85);

    final bearPaint = Paint()
      ..color = const Color(0xFFFF5A7A).withOpacity(0.82);

    final wickBull = Paint()
      ..color = const Color(0xFF43FFB0).withOpacity(0.75)
      ..strokeWidth = 2;

    final wickBear = Paint()
      ..color = const Color(0xFFFF5A7A).withOpacity(0.75)
      ..strokeWidth = 2;

    double candleWidth = 12;
    double spacing = 30;

    for (double x = -40; x < size.width + 40; x += spacing) {
      double trend =
          size.height * 0.82 - ((x / size.width) * size.height * 0.42);

      double wave = math.sin(x * 0.018) * 90 + math.cos(x * 0.035) * 35;

      double open = trend + wave;
      double close = open + (math.sin(x * 0.11) * 65);

      double high = math.min(open, close) - 26;
      double low = math.max(open, close) + 26;

      bool isBull = close < open;

      final candlePaint = isBull ? bullPaint : bearPaint;
      final wickPaint = isBull ? wickBull : wickBear;

      final glow = Paint()
        ..color = (isBull ? const Color(0xFF43FFB0) : const Color(0xFFFF5A7A))
            .withOpacity(0.16)
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          10,
        );

      canvas.drawRect(
        Rect.fromLTRB(
          x - candleWidth / 2 - 2,
          math.min(open, close) - 2,
          x + candleWidth / 2 + 2,
          math.max(open, close) + 2,
        ),
        glow,
      );

      canvas.drawLine(
        Offset(x, high),
        Offset(x, low),
        wickPaint,
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            x - candleWidth / 2,
            math.min(open, close),
            x + candleWidth / 2,
            math.max(open, close),
          ),
          const Radius.circular(3),
        ),
        candlePaint,
      );
    }

    final maGlow = Paint()
      ..color = const Color(0xFFFFD54F).withOpacity(0.25)
      ..strokeWidth = 8
      ..maskFilter = const MaskFilter.blur(
        BlurStyle.normal,
        18,
      )
      ..style = PaintingStyle.stroke;

    final maPaint = Paint()
      ..color = const Color(0xFFFFD54F).withOpacity(0.85)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final path = Path();

    bool first = true;

    for (double x = 0; x < size.width; x += 8) {
      double trend =
          size.height * 0.8 - ((x / size.width) * size.height * 0.36);

      double ma = trend + math.sin(x * 0.012) * 60;

      if (first) {
        path.moveTo(x, ma);
        first = false;
      } else {
        path.lineTo(x, ma);
      }
    }

    canvas.drawPath(path, maGlow);
    canvas.drawPath(path, maPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
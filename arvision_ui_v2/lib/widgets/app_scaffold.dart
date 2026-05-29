import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import 'ticker_tape.dart';

class AppScaffold extends StatelessWidget {
  final Widget child;
  final int currentIndex;
  final void Function(int) onTab;
  final bool showTicker;

  const AppScaffold({
    super.key,
    required this.child,
    required this.currentIndex,
    required this.onTab,
    this.showTicker = true,
  });

  // Dynamic tabs based on auth state
  List<(String, IconData, String)> get _items {
    return [
      ('Command', Icons.dashboard_rounded, '/home'),
      // Only show Vision (Predict) if logged in
      if (AuthService.isLoggedIn)
        ('Vision', Icons.center_focus_strong, '/predict'),
      ('Quant', Icons.analytics_rounded, '/data'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width > 820;

    return Scaffold(
      backgroundColor: ARVisionTheme.bgBottom,
      body: Container(
        decoration: const BoxDecoration(gradient: ARVisionTheme.backgroundGradient),
        child: SafeArea(
          child: Column(
            children: [
              _topBar(context, isWide),
              if (showTicker) const TickerTape(),
              Expanded(child: child),
            ],
          ),
        ),
      ),
      bottomNavigationBar: isWide ? null : _bottomNav(),
    );
  }

  Widget _topBar(BuildContext ctx, bool wide) {
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ARVisionTheme.glassBorder)),
      ),
      child: Row(
        children: [
          // UPDATED TITLE: VISION GOLD
          ShaderMask(
            shaderCallback: (b) =>
                ARVisionTheme.primaryButtonGradient.createShader(b),
            child: const Text(
              'VISION GOLD',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3),
            ),
          ),
          const Spacer(),
          if (wide)
            Row(
              children: List.generate(_items.length, (i) {
                // Adjust index check because missing tab shifts the index
                bool selected = false;
                if (AuthService.isLoggedIn) {
                  selected = i == currentIndex;
                } else {
                  // If not logged in, Vision is missing. 
                  // Command is 0, Quant is originally 2.
                  selected = (i == 0 && currentIndex == 0) || (i == 1 && currentIndex == 2);
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: TextButton.icon(
                    onPressed: () {
                      if (!AuthService.isLoggedIn && i == 1) {
                        onTab(2); // Route to data if quant is clicked while logged out
                      } else {
                        onTab(i);
                      }
                    },
                    icon: Icon(_items[i].$2,
                        size: 18,
                        color: selected
                            ? ARVisionTheme.neonCyan
                            : ARVisionTheme.inkMuted),
                    label: Text(
                      _items[i].$1,
                      style: TextStyle(
                        color: selected
                            ? ARVisionTheme.inkPrimary
                            : ARVisionTheme.inkMuted,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                );
              }),
            ),
          
          const SizedBox(width: 16),
          
          // USER PROFILE DROPDOWN
          _buildProfileMenu(ctx),
          
          if (!wide)
            IconButton(
              icon: const Icon(Icons.menu, color: ARVisionTheme.inkPrimary),
              onPressed: () {},
            ),
        ],
      ),
    );
  }

  Widget _buildProfileMenu(BuildContext context) {
    if (!AuthService.isLoggedIn) {
      return TextButton.icon(
        onPressed: () => Navigator.pushReplacementNamed(context, '/login'),
        icon: const Icon(Icons.login, color: ARVisionTheme.neonGold, size: 18),
        label: const Text('Login', style: TextStyle(color: ARVisionTheme.neonGold)),
      );
    }

    return PopupMenuButton<String>(
      icon: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: ARVisionTheme.neonCyan, width: 2),
        ),
        child: const CircleAvatar(
          radius: 16,
          backgroundColor: Color(0xFF0C1222),
          child: Icon(Icons.person, color: ARVisionTheme.inkPrimary, size: 18),
        ),
      ),
      color: const Color(0xFF0C1222),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: ARVisionTheme.glassBorder),
      ),
      onSelected: (value) {
        if (value == 'profile') {
          Navigator.pushReplacementNamed(context, '/profile');
        } else if (value == 'logout') {
          AuthService.logout();
          // Reload home screen to reflect logged-out state
          Navigator.pushReplacementNamed(context, '/home');
        }
      },
      itemBuilder: (BuildContext context) => [
        const PopupMenuItem(
          value: 'profile',
          child: Row(
            children: [
              Icon(Icons.settings, color: ARVisionTheme.inkPrimary, size: 18),
              SizedBox(width: 10),
              Text('Profile Settings', style: TextStyle(color: ARVisionTheme.inkPrimary)),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'logout',
          child: Row(
            children: [
              Icon(Icons.logout, color: ARVisionTheme.neonRed, size: 18),
              SizedBox(width: 10),
              Text('Logout', style: TextStyle(color: ARVisionTheme.neonRed)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _bottomNav() {
    return Container(
      decoration: const BoxDecoration(
        gradient: ARVisionTheme.glassGradient,
        border: Border(top: BorderSide(color: ARVisionTheme.glassBorder)),
        boxShadow: [ARVisionTheme.dropShadow],
      ),
      child: BottomNavigationBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        type: BottomNavigationBarType.fixed,
        currentIndex: AuthService.isLoggedIn ? currentIndex : (currentIndex == 2 ? 1 : 0),
        onTap: (i) {
          if (!AuthService.isLoggedIn && i == 1) {
            onTab(2); // Map 2nd button to Quant if logged out
          } else {
            onTab(i);
          }
        },
        selectedItemColor: ARVisionTheme.neonCyan,
        unselectedItemColor: ARVisionTheme.inkMuted,
        items: _items
            .map((e) => BottomNavigationBarItem(icon: Icon(e.$2), label: e.$1))
            .toList(),
      ),
    );
  }
}
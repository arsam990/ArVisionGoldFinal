
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class TickerTape extends StatefulWidget {
  const TickerTape({super.key});

  @override
  State<TickerTape> createState() => _TickerTapeState();
}

class _TickerTapeState extends State<TickerTape>
    with SingleTickerProviderStateMixin {
  late final ScrollController _ctrl = ScrollController();
  late final AnimationController _anim;

  final List<_Tick> ticks = const [
    _Tick('XAUUSD', 2398.42, 0.42),
    _Tick('DXY', 104.21, -0.12),
    _Tick('BTC', 67432.10, -0.55),
    _Tick('ETH', 3521.88, 0.88),
    _Tick('SPX', 5421.33, 0.21),
    _Tick('NDX', 19223.50, 0.34),
    _Tick('USOIL', 78.42, -0.91),
    _Tick('EURUSD', 1.0834, 0.05),
  ];

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(seconds: 60))
      ..addListener(_tick)
      ..repeat();
  }

  void _tick() {
    if (!_ctrl.hasClients) return;
    final max = _ctrl.position.maxScrollExtent;
    final pos = _ctrl.offset + 1.2;
    _ctrl.jumpTo(pos >= max ? 0 : pos);
  }

  @override
  void dispose() {
    _anim.dispose();
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        gradient: ARVisionTheme.glassGradient,
        border: Border(
          top: BorderSide(color: ARVisionTheme.glassBorder),
          bottom: BorderSide(color: ARVisionTheme.glassBorder),
        ),
      ),
      child: ListView.builder(
        controller: _ctrl,
        scrollDirection: Axis.horizontal,
        itemCount: ticks.length * 20,
        itemBuilder: (_, i) {
          final t = ticks[i % ticks.length];
          final up = t.change >= 0;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            child: Row(
              children: [
                Text(t.symbol,
                    style: const TextStyle(
                        color: ARVisionTheme.inkPrimary,
                        fontWeight: FontWeight.w700)),
                const SizedBox(width: 8),
                Text(t.price.toStringAsFixed(2),
                    style: const TextStyle(color: ARVisionTheme.inkMuted)),
                const SizedBox(width: 8),
                Icon(up ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                    size: 18,
                    color: up ? ARVisionTheme.neonLime : ARVisionTheme.neonRed),
                Text(
                  '${up ? '+' : ''}${t.change.toStringAsFixed(2)}%',
                  style: TextStyle(
                    color: up ? ARVisionTheme.neonLime : ARVisionTheme.neonRed,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Tick {
  final String symbol;
  final double price;
  final double change;
  const _Tick(this.symbol, this.price, this.change);
}

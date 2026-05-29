import 'package:flutter/material.dart';

class LiveDataCard extends StatelessWidget {
  final double value;
  final String rawHex;
  final List<double> history;
  final bool isLive;
  final bool hasReceivedData;
  final String? activeSource;

  const LiveDataCard({
    super.key,
    required this.value,
    required this.rawHex,
    required this.history,
    this.isLive = true,
    this.hasReceivedData = false,
    this.activeSource,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.show_chart, color: Colors.blue),
                const SizedBox(width: 8),
                const Text(
                  'Live Data',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const Spacer(),
                if (isLive) const _LiveIndicator(),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            Center(
              child: Text(
                hasReceivedData ? value.toStringAsFixed(1) : '—',
                style: TextStyle(
                  fontSize: 64,
                  fontWeight: FontWeight.bold,
                  color: hasReceivedData ? Colors.blue : Colors.grey,
                ),
              ),
            ),
            if (activeSource != null)
              Center(
                child: Text(
                  'Source: $activeSource',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            Center(
              child: Text(
                !hasReceivedData
                    ? 'Waiting for BLE data…\n(move device closer / check peripheral is sending)'
                    : 'Raw: $rawHex',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ),
            const SizedBox(height: 16),
            if (history.length > 1) _MiniChart(history: history),
          ],
        ),
      ),
    );
  }
}

class _LiveIndicator extends StatefulWidget {
  const _LiveIndicator();

  @override
  State<_LiveIndicator> createState() => _LiveIndicatorState();
}

class _LiveIndicatorState extends State<_LiveIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.red.withValues(
            alpha: 0.3 + 0.7 * _controller.value,
          ),
        ),
      ),
    );
  }
}

class _MiniChart extends StatelessWidget {
  final List<double> history;
  const _MiniChart({required this.history});

  @override
  Widget build(BuildContext context) {
    final max = history.reduce((a, b) => a > b ? a : b);
    final min = history.reduce((a, b) => a < b ? a : b);
    final range = (max - min).clamp(1.0, double.infinity);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'History (last 50 values)',
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 60,
          child: CustomPaint(
            painter: _ChartPainter(history: history, min: min, range: range),
            size: const Size(double.infinity, 60),
          ),
        ),
      ],
    );
  }
}

class _ChartPainter extends CustomPainter {
  final List<double> history;
  final double min, range;

  _ChartPainter({
    required this.history,
    required this.min,
    required this.range,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.blue.withValues(alpha: 0.7)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final path = Path();
    for (int i = 0; i < history.length; i++) {
      final x = i / (history.length - 1) * size.width;
      final y = size.height - ((history[i] - min) / range * size.height);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_ChartPainter old) => old.history != history;
}

import 'package:flutter/material.dart';
import '../models/company.dart';

class ClusterChart extends StatelessWidget {
  final List<Company> data;
  final List<int> labels;
  final List<List<double>> centers;

  const ClusterChart({
    super.key,
    required this.data,
    required this.labels,
    required this.centers,
  });

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const Center(
        child: Text("Завантажте дані, щоб побачити карту розподілу",
            style: TextStyle(color: Colors.grey)),
      );
    }

    return LayoutBuilder(builder: (ctx, constraints) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade300),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)
          ],
        ),
        width: double.infinity,
        height: double.infinity,
        child: CustomPaint(
          painter: _ClusterPainter(data, labels, centers),
        ),
      );
    });
  }
}

class _ClusterPainter extends CustomPainter {
  final List<Company> data;
  final List<int> labels;
  final List<List<double>> centers;

  _ClusterPainter(this.data, this.labels, this.centers);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final centerPaint = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;


    double minLat = double.infinity, maxLat = -double.infinity;
    double minLon = double.infinity, maxLon = -double.infinity;

    for (var c in data) {
      if (c.lat < minLat) minLat = c.lat;
      if (c.lat > maxLat) maxLat = c.lat;
      if (c.lon < minLon) minLon = c.lon;
      if (c.lon > maxLon) maxLon = c.lon;
    }


    final padding = 40.0;
    final w = size.width - padding * 2;
    final h = size.height - padding * 2;


    Offset normalize(double lat, double lon) {

      final x = padding + ((lon - minLon) / (maxLon - minLon)) * w;
      final y = size.height - (padding + ((lat - minLat) / (maxLat - minLat)) * h);
      return Offset(x, y);
    }


    for (int i = 0; i < data.length; i++) {
      final c = data[i];
      final cluster = labels.isNotEmpty && labels.length > i ? labels[i] : -1;

      // Колір залежить від кластера
      paint.color = cluster >= 0
          ? Colors.primaries[cluster % Colors.primaries.length].withOpacity(0.7)
          : Colors.grey.shade400;


      final radius = 4.0 + (c.numVehicles / 150.0) * 10.0;

      final pos = normalize(c.lat, c.lon);
      canvas.drawCircle(pos, radius, paint);
    }


  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
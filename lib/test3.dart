import 'package:flutter/material.dart';

// void main() => runApp(ScreenTouchCalibrator());

class ScreenTouchCalibrator extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Touch Calibrator',
      home: TouchScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class TouchScreen extends StatefulWidget {
  @override
  _TouchScreenState createState() => _TouchScreenState();
}

class _TouchScreenState extends State<TouchScreen> {
  List<Offset> touchPoints = [];

  void _handleTapDown(TapDownDetails details) {
    setState(() {
      touchPoints.add(details.globalPosition); // includes status bar
    });
  }

  void _clearTouches() {
    setState(() {
      touchPoints.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: _handleTapDown,
      child: Stack(
        children: [
          CustomPaint(
            size: screenSize,
            painter: FixedGridPainter(columns: 8, rows: 4),
          ),
          ...touchPoints.map((offset) {
            bool isNearRight =
                offset.dx > MediaQuery.of(context).size.width - 120;

            return Positioned(
              left: offset.dx - 10,
              top: offset.dy - 10,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
            );
          }).toList(),
          // ...touchPoints.map((offset) {
          //   bool isNearRight =
          //       offset.dx > MediaQuery.of(context).size.width - 120;
          //
          //   return Positioned(
          //     left: isNearRight ? offset.dx - 110 : offset.dx - 5,
          //     top: offset.dy + 13,
          //     child: Padding(
          //       padding:
          //           isNearRight ? EdgeInsets.only(right: 100) : EdgeInsets.zero,
          //       child: Text(
          //         '(${offset.dx.toStringAsFixed(1)}, ${offset.dy.toStringAsFixed(1)})',
          //         style: TextStyle(fontSize: 12, color: Colors.white),
          //       ),
          //     ),
          //   );
          // }).toList(),
          if (touchPoints.isEmpty)
            Center(
              child: Text(
                "Touch anywhere on screen\n(includes status bar)",
                style: TextStyle(fontSize: 18, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ),
          // Positioned(
          //   bottom: 30,
          //   right: 30,
          //   child: FloatingActionButton(
          //     onPressed: _clearTouches,
          //     backgroundColor: Colors.blue,
          //     child: Icon(Icons.clear),
          //     tooltip: "Clear Touches",
          //   ),
          // ),
        ],
      ),
    );
  }
}

class FixedGridPainter extends CustomPainter {
  final int columns;
  final int rows;

  FixedGridPainter({required this.columns, required this.rows});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.withOpacity(0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    double cellWidth = size.width / columns;
    double cellHeight = size.height / rows;

    for (int col = 0; col < columns; col++) {
      for (int row = 0; row < rows; row++) {
        Rect rect = Rect.fromLTWH(
          col * cellWidth,
          row * cellHeight,
          cellWidth,
          cellHeight,
        );
        canvas.drawRect(rect, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

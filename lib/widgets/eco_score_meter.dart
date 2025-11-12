import 'package:flutter/material.dart';

class EcoScoreMeter extends StatelessWidget {
  final double ecoScore; // Expected to be 0.0 to 1.0
  final double size;

  const EcoScoreMeter({Key? key, required this.ecoScore, this.size = 32}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final scorePercent = ecoScore * 100;
    Color meterColor;
    if (scorePercent >= 80) {
      meterColor = Colors.greenAccent;
    } else if (scorePercent >= 60) {
      meterColor = Colors.yellowAccent;
    } else {
      meterColor = Colors.redAccent;
    }

    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: CircularProgressIndicator(
            value: ecoScore,
            strokeWidth: 4,
            backgroundColor: Colors.grey.shade800,
            valueColor: AlwaysStoppedAnimation<Color>(meterColor),
          ),
        ),
        Text(
          '${scorePercent.toInt()}%',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: size * 0.35,
            color: meterColor,
          ),
        )
      ],
    );
  }
}
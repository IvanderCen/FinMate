import 'package:flutter/material.dart';

class ChartData {
  final String category;
  final double value;
  final Color color;

  const ChartData({
    required this.category,
    required this.value,
    required this.color,
  });

}

extension ChartDataList on List<ChartData> {
  double get totalValue => fold(0, (sum, item) => sum + item.value);

  String getPercentageString(ChartData item) {
    if (totalValue == 0) return '0%';
    double percentage = (item.value / totalValue) * 100;
    return '${percentage.toStringAsFixed(0)}%';
  }
}
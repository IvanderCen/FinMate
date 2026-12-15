import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Grafik batang pengeluaran harian. [values] indeks 0 = tanggal 1.
class SpendingBarChart extends StatelessWidget {
  final List<int> values;
  final List<bool> isWeekend;
  final Color weekdayColor;
  final Color weekendColor;
  final double chartHeight;

  const SpendingBarChart({
    super.key,
    required this.values,
    required this.isWeekend,
    this.weekdayColor = const Color(0xFF8EAACF),
    this.weekendColor = const Color(0xFF2A5F99),
    this.chartHeight = 140,
  });

  /// Langkah sumbu Y "bulat" (1, 2, 5 x 10^n) agar ada 3 garis bantu.
  static int niceStep(int maxValue) {
    if (maxValue <= 0) return 50000;
    final raw = maxValue / 3;
    var magnitude = 1;
    while (magnitude * 10 <= raw) {
      magnitude *= 10;
    }
    for (final m in const [1, 2, 5, 10]) {
      if (magnitude * m >= raw) return magnitude * m;
    }
    return magnitude * 10;
  }

  static String _axisLabel(int v) => v >= 1000 ? '${v ~/ 1000}K' : '$v';

  TextStyle get _labelStyle =>
      GoogleFonts.poppins(fontSize: 9, color: Colors.black54);

  @override
  Widget build(BuildContext context) {
    var maxValue = 0;
    for (final v in values) {
      if (v > maxValue) maxValue = v;
    }
    final step = niceStep(maxValue);
    final top = step * 3;

    return Column(
      children: [
        SizedBox(
          height: chartHeight,
          child: Row(
            children: [
              // Label sumbu Y
              SizedBox(
                width: 34,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    for (var k = 0; k <= 3; k++)
                      Positioned(
                        right: 6,
                        top: chartHeight - chartHeight * k / 3 - 7,
                        child: Text(_axisLabel(step * k), style: _labelStyle),
                      ),
                  ],
                ),
              ),
              // Garis bantu + batang
              Expanded(
                child: Stack(
                  children: [
                    for (var k = 0; k <= 3; k++)
                      Positioned(
                        left: 0,
                        right: 0,
                        top: chartHeight - chartHeight * k / 3,
                        child: Container(
                          height: 1,
                          color: k == 0
                              ? const Color(0xFFBDBDBD)
                              : const Color(0xFFEAEAEA),
                        ),
                      ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        for (var i = 0; i < values.length; i++)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 1,
                              ),
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: Container(
                                  height: chartHeight * (values[i] / top),
                                  decoration: BoxDecoration(
                                    color: isWeekend[i]
                                        ? weekendColor
                                        : weekdayColor,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(2),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        // Label sumbu X (tanggal 1, 8, 15, 22, 29)
        Row(
          children: [
            const SizedBox(width: 34),
            Expanded(
              child: Row(
                children: [
                  for (var i = 0; i < values.length; i++)
                    Expanded(
                      child: SizedBox(
                        height: 14,
                        child: (i % 7 == 0)
                            ? OverflowBox(
                                minWidth: 0,
                                maxWidth: 30,
                                child: Text(
                                  '${i + 1}',
                                  textAlign: TextAlign.center,
                                  style: _labelStyle,
                                ),
                              )
                            : null,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

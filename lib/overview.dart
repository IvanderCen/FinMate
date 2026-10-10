import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:finmate/chart_data.dart';


 
class Overview extends StatelessWidget {
  Overview({super.key});

  final List<ChartData> dummyData = [
    ChartData(category: 'Makan', value: 400000, color: Colors.blue),
    ChartData(category: 'Transport', value: 250000, color: Colors.orange),
    ChartData(category: 'Kuliah', value: 200000, color: Colors.yellow),
    ChartData(category: 'Hiburan', value: 150000, color: Colors.purple),
    ChartData(category: 'Lainnya', value: 100000, color: Colors.lightBlueAccent),
  ];


  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      mainAxisSize: MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          
          child: AspectRatio(
            aspectRatio: 1,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 70,
                    sections: dummyData.map((item) {
                      return PieChartSectionData(
                        radius: 20,
                        color: item.color,
                        value: item.value,
                        showTitle: false
                      );
                    }).toList(),
                  )
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Total Pengeluaran",
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.normal,
                      ),
                    ),
                    Text("Rp 500.000",
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  ],
                )
              ] 
            )
          ),
        ),  
        const SizedBox(width: 40),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.start,
            children: dummyData.map((item) {

              
              return Padding(padding: EdgeInsets.only(bottom: 12),
                child: _LegendItem(
                  label: item.category, 
                  color: item.color,
                  percentage: dummyData.getPercentageString(item),
                ),
              );
            }).toList()
          ), 
        ),
      ],
    );
  
  }
}

class _LegendItem extends StatelessWidget {
  final String label;
  final Color color;
  final String percentage;

  const _LegendItem({
    required this.label,
    required this.color,
    required this.percentage,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.max,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.normal),
              textAlign: TextAlign.end,
            ),
          ],
        ),
        Text(percentage, 
          style: GoogleFonts.poppins(
            fontSize: 14, fontWeight: FontWeight.normal
          ),
        ),
      ],
    );
  }
}
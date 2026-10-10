import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class CardBalance extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return 
      Card(
        elevation: 3,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
        child: 
          Column(
            children:[
              Container(
                color: Color(0xFF0B6B59),
                padding: EdgeInsets.symmetric(vertical: 14, horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,  
                      children: [
                        Text("Saldo Tersisa", 
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.normal,
                            color: Colors.white
                          ),
                        ),
                        SizedBox(height: 1),
                        IconButton(
                          icon: Icon(Icons.remove_red_eye),
                          iconSize: 24,
                          color: Colors.white,
                          onPressed: () {
                            print("di klik");
                          },
                        ),
                      ],
                    ),
                    SizedBox(height: 1),
                    Text("Rp 150.000", 
                      style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                color: Colors.white,
                padding: EdgeInsets.all(20),
                child: IntrinsicHeight(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text("Pemasukan", 
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.normal,
                              ),
                            ),
                            Text("+ Rp 50.000",
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0B6B59),
                              ),
                            ),
                          ],
                        ),
                        VerticalDivider(width: 20, thickness: 1, color: Colors.black),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text("Pengeluaran", 
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.normal,
                              ),
                            ),
                            Text(" - Rp 50.000",
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.redAccent,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
 
                ),
              ),
            ],
          ),
       
      );
  }
}
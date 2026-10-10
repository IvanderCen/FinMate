import 'package:finmate/card_balance.dart';
import 'package:finmate/quick_action_button.dart';
import 'package:finmate/overview.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class Home extends StatelessWidget {
  const Home({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
       child: SingleChildScrollView(
        physics: BouncingScrollPhysics(),
        child:Padding(
        padding: EdgeInsets.all(20),
        child: Column( 
          children:[ 
            SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.max,
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                  Text("Hai, Ria", 
                    style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ), 
                  ),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () {
                        print("Clicked notif button");
                      },
                      borderRadius: BorderRadius.circular(100),
                      child: Container(
                        padding: EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          border: Border.all(color: Color(0x800B6B59), width: 1),
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Icon(
                          Icons.notifications,
                          size: 24,
                          color: Color(0xFF0B6B59),
                          ),
                        ),
                    ),
                  ),  
                ],
              ),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text("Semangat kelola keuangan hari ini!", 
                  style: GoogleFonts.poppins(
                    fontSize: 14
                  ),
                ),
              ],
            ),
            SizedBox(height: 24),
            CardBalance(),
            SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: QuickActionButton(
                    label: "Tambah Pemasukan", 
                    icon: Icons.add_circle,
                    color: Color(0xFF0B6B59), 
                    onTap: () {
                      print("Hello");
                    }
                  ),
                ),
                Expanded(
                  child: QuickActionButton(
                    label: "Tambah Pengeluaran", 
                    icon: Icons.money_off,
                    color: Colors.redAccent, 
                    onTap: () {
                      print("Hello");
                    }
                  )
                ),
                Expanded(
                  child: QuickActionButton(
                    label: "Atur Budget", 
                    icon: Icons.edit_note,
                    color: Colors.green, 
                    onTap: () {
                      print("Hello");
                    }
                  ),
                ),
                Expanded(
                  child: QuickActionButton(
                    label: "Target Menabung", 
                    icon: Icons.track_changes,
                    color: Colors.purple, 
                    onTap: () {
                      print("Hello");
                    }
                  ),
                ),        
              ],
            ),
            SizedBox(height: 30),
            Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    Text("Ringkasan Bulan Ini",
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text("Lihat Semua >",
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFF0B6B59),
                      ),    
                    )
                  ],
                ),
                SizedBox(height: 40),
                Overview(),
              ],
            )
          ],
        ),
       ), 
       ) 
      ),
    );
  }
}
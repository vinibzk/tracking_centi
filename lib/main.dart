import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:tracking_centi/pages/login_page.dart';

void main() {
  runApp(const CentiLens());
}

class CentiLens extends StatelessWidget {
  const CentiLens({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        brightness: Brightness.light,
        textTheme: GoogleFonts.poppinsTextTheme(
          ThemeData(brightness: Brightness.light).textTheme,
        ),
        primarySwatch: Colors.blue,
        
      ),
      home: const LoginPage()
    );
  }
}
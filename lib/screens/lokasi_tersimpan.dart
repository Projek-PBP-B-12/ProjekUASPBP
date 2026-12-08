// Flutter Imports
import 'package:flutter/material.dart';

// Screen Imports
//--

// Widget Imports
import 'package:projekuaspbp/widgets/left_drawer.dart';
import 'package:projekuaspbp/widgets/main_app_bar.dart';

class LokasiTersimpan extends StatelessWidget {
  const LokasiTersimpan({super.key, this.tampilkanDrawer = true});

  final bool tampilkanDrawer;

  @override
  Widget build(BuildContext context) {
    // Scaffold menyediakan struktur visual dasar halaman (AppBar, Body, SnackBar).
    return Scaffold(
      appBar: MainAppBar(title: "Lokasi Tersimpan"),
      drawer: tampilkanDrawer ? LeftDrawer() : null,
      body: Placeholder()
    );
  }

}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/dokumentasi_provider.dart';
import 'screens/galeri_screen.dart';

void main() {
  runApp(const DokumentasiLapanganApp());
}

class DokumentasiLapanganApp extends StatelessWidget {
  const DokumentasiLapanganApp({super.key});
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => DokumentasiProvider()..muatDariPenyimpanan(),
      child: MaterialApp(
        title: 'Dokumentasi Lapangan',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
          useMaterial3: true,
        ),
        home: const GaleriScreen(),
      ),
    );
  }
}
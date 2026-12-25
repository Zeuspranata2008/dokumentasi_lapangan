import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';

/// Latihan 4: pratinjau kamera langsung.
class KameraPreviewScreen extends StatefulWidget {
  const KameraPreviewScreen({super.key});

  @override
  State<KameraPreviewScreen> createState() => _KameraPreviewScreenState();
}

class _KameraPreviewScreenState extends State<KameraPreviewScreen> {
  CameraController? _kamera;
  String? _pesan;
  bool _memotret = false;

  @override
  void initState() {
    super.initState();
    _siapkan();
  }

  Future<void> _siapkan() async {
    final izin = await mintaIzinKamera();
    if (!mounted) return;

    if (izin != StatusIzin.diizinkan) {
      setState(() => _pesan =
          'Izin kamera ditolak. Aktifkan izin kamera untuk memakai pratinjau.');
      return;
    }

    CameraController? kamera;
    try {
      final semua = await availableCameras();
      if (semua.isEmpty) {
        if (mounted) {
          setState(() => _pesan = 'Tidak ada kamera yang tersedia pada perangkat.');
        }
        return;
      }

      final belakang = semua.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.back,
          orElse: () => semua.first);
      kamera = CameraController(
          belakang,
          ResolutionPreset.high,
          enableAudio: false);
      await kamera.initialize();

      if (!mounted) {
        await kamera.dispose();
        return;
      }

      setState(() => _kamera = kamera);
    } catch (_) {
      await kamera?.dispose();
      if (mounted) {
        setState(() => _pesan = 'Kamera tidak dapat dibuka.');
      }
    }
  }

  Future<void> _ambil() async {
    final kamera = _kamera;
    if (kamera == null || _memotret) return;

    setState(() => _memotret = true);

    try {
      final hasil = await kamera.takePicture();
      if (!mounted) return;

      context
          .read<DokumentasiProvider>()
          .tambahFoto(FotoDokumentasi.dariPath(hasil.path));
      Navigator.pop(context);
    } on CameraException catch (_) {
      if (mounted) setState(() => _memotret = false);
    } catch (_) {
      if (mounted) setState(() => _memotret = false);
    }
  }

  @override
  void dispose() {
    _kamera?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pratinjau Kamera')),
      body: _pesan != null
          ? Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(_pesan!, textAlign: TextAlign.center),
              const TextButton(
                  onPressed: bukaPengaturanAplikasi,
                  child: Text('Buka Pengaturan')),
            ]))
          : _kamera == null
              ? const Center(child: CircularProgressIndicator())
              : Center(child: CameraPreview(_kamera!)),
      floatingActionButton: _kamera == null
          ? null
          : FloatingActionButton(
              onPressed: _memotret ? null : _ambil,
              child: const Icon(Icons.camera),
            ),
    );
  }
}

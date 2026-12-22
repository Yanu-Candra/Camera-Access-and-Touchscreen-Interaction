import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';

/// Halaman pratinjau kamera langsung menggunakan package camera.
class KameraPreviewScreen extends StatefulWidget {
  const KameraPreviewScreen({super.key});

  @override
  State<KameraPreviewScreen> createState() => _KameraPreviewScreenState();
}

class _KameraPreviewScreenState extends State<KameraPreviewScreen> {
  CameraController? _controller;
  bool _sedangMemuat = true;
  bool _sedangMemotret = false;
  bool _izinDitolakPermanen = false;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _inisialisasiKamera();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _inisialisasiKamera() async {
    final controllerLama = _controller;
    _controller = null;
    await controllerLama?.dispose();

    if (mounted) {
      setState(() {
        _sedangMemuat = true;
        _izinDitolakPermanen = false;
        _pesanError = null;
      });
    }

    final statusIzin = await mintaIzinKamera();
    if (!mounted) return;

    if (statusIzin == StatusIzin.ditolak) {
      setState(() {
        _sedangMemuat = false;
        _pesanError =
            'Izin kamera ditolak. Berikan izin kamera untuk menggunakan '
            'pratinjau langsung.';
      });
      return;
    }

    if (statusIzin == StatusIzin.ditolakPermanen) {
      setState(() {
        _sedangMemuat = false;
        _izinDitolakPermanen = true;
        _pesanError =
            'Izin kamera ditolak permanen. Aktifkan izin kamera melalui '
            'Pengaturan aplikasi.';
      });
      return;
    }

    try {
      final daftarKamera = await availableCameras();
      if (!mounted) return;

      if (daftarKamera.isEmpty) {
        setState(() {
          _sedangMemuat = false;
          _pesanError = 'Tidak ada kamera yang tersedia pada perangkat ini.';
        });
        return;
      }

      final kameraBelakang = daftarKamera.firstWhere(
        (kamera) => kamera.lensDirection == CameraLensDirection.back,
        orElse: () => daftarKamera.first,
      );

      final controller = CameraController(
        kameraBelakang,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _sedangMemuat = false;
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      final ditolak =
          e.code == 'CameraAccessDenied' ||
          e.code == 'CameraAccessDeniedWithoutPrompt' ||
          e.code == 'CameraAccessRestricted';
      setState(() {
        _sedangMemuat = false;
        _izinDitolakPermanen = e.code == 'CameraAccessDeniedWithoutPrompt';
        _pesanError = ditolak
            ? 'Izin kamera ditolak. Aktifkan izin kamera untuk mengambil foto.'
            : 'Gagal menginisialisasi kamera: ${e.description ?? e.code}';
      });
    }
  }

  Future<void> _ambilFoto() async {
    final controller = _controller;
    if (controller == null ||
        !controller.value.isInitialized ||
        _sedangMemotret) {
      return;
    }

    setState(() => _sedangMemotret = true);
    try {
      final hasil = await controller.takePicture();
      if (!mounted) return;
      context.read<DokumentasiProvider>().tambahFoto(
        FotoDokumentasi.dariPath(hasil.path),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto berhasil ditambahkan ke galeri.')),
      );
      Navigator.of(context).pop();
    } on CameraException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil foto: ${e.description ?? e.code}'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _sedangMemotret = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final siap = controller != null && controller.value.isInitialized;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Pratinjau Kamera'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
      ),
      body: _bangunIsi(controller, siap),
      floatingActionButton: siap
          ? FloatingActionButton(
              onPressed: _sedangMemotret ? null : _ambilFoto,
              tooltip: 'Ambil foto',
              child: _sedangMemotret
                  ? const CircularProgressIndicator()
                  : const Icon(Icons.camera_alt),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _bangunIsi(CameraController? controller, bool siap) {
    if (_sedangMemuat) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_pesanError != null || !siap || controller == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.no_photography,
                size: 56,
                color: Colors.white70,
              ),
              const SizedBox(height: 16),
              Text(
                _pesanError ?? 'Kamera belum siap.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
              const SizedBox(height: 16),
              if (_izinDitolakPermanen) ...[
                ElevatedButton(
                  onPressed: bukaPengaturanAplikasi,
                  child: const Text('Buka Pengaturan'),
                ),
                const SizedBox(height: 8),
              ],
              TextButton(
                onPressed: _inisialisasiKamera,
                child: const Text(
                  'Coba Lagi',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Center(child: CameraPreview(controller));
  }
}

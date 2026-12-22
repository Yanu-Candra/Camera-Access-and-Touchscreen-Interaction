import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';
import '../widgets/empty_state.dart';
import '../widgets/foto_card.dart';
import 'detail_foto_screen.dart';
import 'kamera_preview_screen.dart';

/// Pilihan urutan tampilan foto di galeri.
enum _UrutanFoto { terbaru, terlama, judulAZ, judulZA }

/// Layar utama: galeri foto dokumentasi lapangan.
class GaleriScreen extends StatefulWidget {
  const GaleriScreen({super.key});

  @override
  State<GaleriScreen> createState() => _GaleriScreenState();
}

class _GaleriScreenState extends State<GaleriScreen> {
  final Set<String> _idTerpilih = {};
  final TextEditingController _pencarianController = TextEditingController();
  String _kataKunci = '';
  _UrutanFoto _urutan = _UrutanFoto.terbaru;

  bool get _modeSeleksi => _idTerpilih.isNotEmpty;

  @override
  void dispose() {
    _pencarianController.dispose();
    super.dispose();
  }

  String _labelUrutan(_UrutanFoto urutan) {
    switch (urutan) {
      case _UrutanFoto.terbaru:
        return 'Terbaru';
      case _UrutanFoto.terlama:
        return 'Terlama';
      case _UrutanFoto.judulAZ:
        return 'Judul A–Z';
      case _UrutanFoto.judulZA:
        return 'Judul Z–A';
    }
  }

  List<FotoDokumentasi> _filterDanUrutkan(List<FotoDokumentasi> sumber) {
    final kataKunci = _kataKunci.trim().toLowerCase();
    final hasil = sumber
        .where(
          (foto) =>
              kataKunci.isEmpty ||
              foto.judul.toLowerCase().contains(kataKunci),
        )
        .toList();
    hasil.sort((a, b) {
      switch (_urutan) {
        case _UrutanFoto.terbaru:
          return b.waktuAmbil.compareTo(a.waktuAmbil);
        case _UrutanFoto.terlama:
          return a.waktuAmbil.compareTo(b.waktuAmbil);
        case _UrutanFoto.judulAZ:
          return a.judul.toLowerCase().compareTo(b.judul.toLowerCase());
        case _UrutanFoto.judulZA:
          return b.judul.toLowerCase().compareTo(a.judul.toLowerCase());
      }
    });
    return hasil;
  }

  void _ubahSeleksi(String id) {
    setState(() {
      if (_idTerpilih.contains(id)) {
        _idTerpilih.remove(id);
      } else {
        _idTerpilih.add(id);
      }
    });
  }

  void _batalSeleksi() {
    setState(() => _idTerpilih.clear());
  }

  void _aktifkanSeleksi(String id) {
    if (_idTerpilih.contains(id)) return;
    setState(() => _idTerpilih.add(id));
  }

  @override
  Widget build(BuildContext context) {
    final sedangMemuat = context.watch<DokumentasiProvider>().sedangMemuat;
    return Scaffold(
      appBar: _modeSeleksi
          ? AppBar(
              leading: IconButton(
                icon: const Icon(Icons.close),
                tooltip: 'Batal seleksi',
                onPressed: _batalSeleksi,
              ),
              title: Text('${_idTerpilih.length} terpilih'),
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
              actions: [
                if (_idTerpilih.length == 1)
                  IconButton(
                    icon: const Icon(Icons.edit),
                    tooltip: 'Ubah Judul',
                    onPressed: () {
                      final id = _idTerpilih.first;
                      final daftarFoto = context
                          .read<DokumentasiProvider>()
                          .daftarFoto;
                      final indeks = daftarFoto.indexWhere((f) => f.id == id);
                      if (indeks == -1) return;
                      _tampilkanDialogUbahJudul(daftarFoto[indeks]);
                    },
                  ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  tooltip: 'Hapus terpilih',
                  onPressed: _konfirmasiHapusBanyak,
                ),
              ],
            )
          : AppBar(
              title: const Text('Dokumentasi Lapangan'),
              backgroundColor: Colors.deepPurple,
              foregroundColor: Colors.white,
              actions: [
                PopupMenuButton<_UrutanFoto>(
                  initialValue: _urutan,
                  icon: const Icon(Icons.sort),
                  tooltip: 'Urutkan foto',
                  onSelected: (urutanBaru) {
                    setState(() => _urutan = urutanBaru);
                  },
                  itemBuilder: (context) => _UrutanFoto.values.map((urutan) {
                    return PopupMenuItem<_UrutanFoto>(
                      value: urutan,
                      child: Row(
                        children: [
                          Icon(
                            urutan == _urutan ? Icons.check : null,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(_labelUrutan(urutan)),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
      body: Consumer<DokumentasiProvider>(
        builder: (context, provider, child) {
          if (provider.kosong) return const EmptyState();
          final daftarTampil = _filterDanUrutkan(provider.daftarFoto);
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: TextField(
                  controller: _pencarianController,
                  decoration: InputDecoration(
                    hintText: 'Cari judul foto...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _kataKunci.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            tooltip: 'Hapus pencarian',
                            onPressed: () {
                              _pencarianController.clear();
                              setState(() => _kataKunci = '');
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    isDense: true,
                  ),
                  onChanged: (nilai) {
                    setState(() => _kataKunci = nilai);
                  },
                ),
              ),
              Expanded(
                child: daftarTampil.isEmpty
                    ? const Center(
                        child: Text('Tidak ada foto yang sesuai pencarian.'),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 12,
                              mainAxisSpacing: 12,
                              childAspectRatio: 0.85,
                            ),
                        itemCount: daftarTampil.length,
                        itemBuilder: (context, indeks) {
                          final foto = daftarTampil[indeks];
                          return _itemGaleri(context, provider, foto);
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: _modeSeleksi
          ? null
          : FloatingActionButton(
              onPressed: sedangMemuat
                  ? null
                  : () => _tampilkanPilihanSumber(context),
              tooltip: 'Tambah foto',
              child: sedangMemuat
                  ? const CircularProgressIndicator()
                  : const Icon(Icons.add_a_photo),
            ),
    );
  }

  Widget _itemGaleri(
    BuildContext context,
    DokumentasiProvider provider,
    FotoDokumentasi foto,
  ) {
    final terpilih = _idTerpilih.contains(foto.id);
    return Dismissible(
      key: ValueKey(foto.id),
      direction: _modeSeleksi
          ? DismissDirection.none
          : DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) => _konfirmasiHapus(context, foto),
      onDismissed: (_) {
        _idTerpilih.remove(foto.id);
        provider.hapusFoto(foto.id);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Foto "${foto.judul}" dihapus')));
      },
      child: FotoCard(
        foto: foto,
        terpilih: terpilih,
        onTap: () => _modeSeleksi
            ? _ubahSeleksi(foto.id)
            : _bukaDetail(context, foto),
        onLongPress: () => _aktifkanSeleksi(foto.id),
      ),
    );
  }

  void _bukaDetail(BuildContext context, FotoDokumentasi foto) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DetailFotoScreen(foto: foto, pathFoto: foto.pathFoto),
      ),
    );
  }

  void _bukaPratinjauKamera(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const KameraPreviewScreen()),
    );
  }

  Future<bool> _konfirmasiHapus(
    BuildContext context,
    FotoDokumentasi foto,
  ) async {
    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto'),
        content: Text('Hapus foto "${foto.judul}" dari galeri?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return hasil ?? false;
  }

  Future<void> _konfirmasiHapusBanyak() async {
    final jumlah = _idTerpilih.length;
    if (jumlah == 0) return;
    final yakin = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Foto'),
        content: Text('Hapus $jumlah foto yang dipilih dari galeri?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;
    final idsUntukDihapus = Set<String>.from(_idTerpilih);
    context.read<DokumentasiProvider>().hapusBanyak(idsUntukDihapus);
    setState(() => _idTerpilih.clear());
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('$jumlah foto dihapus')));
  }

  void _tampilkanPilihanSumber(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Ambil dari Kamera'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(context, dariKamera: true);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera),
              title: const Text('Pratinjau Kamera Langsung'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _bukaPratinjauKamera(context);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _tambahFoto(context, dariKamera: false);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _tambahFoto(
    BuildContext context, {
    required bool dariKamera,
  }) async {
    final status = dariKamera
        ? await mintaIzinKamera()
        : await mintaIzinGaleri();
    if (!context.mounted) return;
    if (status == StatusIzin.ditolak) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Izin ditolak. Aktifkan izin untuk melanjutkan.'),
        ),
      );
      return;
    }
    if (status == StatusIzin.ditolakPermanen) {
      await _tampilkanDialogPengaturan(context);
      return;
    }
    final provider = context.read<DokumentasiProvider>();
    if (dariKamera) {
      await provider.tambahDariKamera();
    } else {
      await provider.tambahDariGaleri();
    }
  }

  Future<void> _tampilkanDialogPengaturan(BuildContext context) async {
    final buka = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Izin Diperlukan'),
        content: const Text(
          'Izin kamera/galeri ditolak permanen. '
          'Aktifkan izin melalui Pengaturan aplikasi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Nanti'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Buka Pengaturan'),
          ),
        ],
      ),
    );
    if (buka ?? false) await bukaPengaturanAplikasi();
  }

  Future<void> _tampilkanDialogUbahJudul(FotoDokumentasi foto) async {
    final judulBaru = await showDialog<String>(
      context: context,
      builder: (_) => _DialogUbahJudul(judulAwal: foto.judul),
    );
    if (judulBaru == null || !mounted) return;
    context.read<DokumentasiProvider>().ubahJudul(foto.id, judulBaru);
    setState(() => _idTerpilih.clear());
  }
}

class _DialogUbahJudul extends StatefulWidget {
  const _DialogUbahJudul({required this.judulAwal});
  final String judulAwal;

  @override
  State<_DialogUbahJudul> createState() => _DialogUbahJudulState();
}

class _DialogUbahJudulState extends State<_DialogUbahJudul> {
  late final TextEditingController _controller;
  String? _pesanError;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.judulAwal);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _simpan() {
    final judulBaru = _controller.text.trim();
    if (judulBaru.isEmpty) {
      setState(() => _pesanError = 'Judul tidak boleh kosong');
      return;
    }
    Navigator.of(context).pop(judulBaru);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah Judul'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          labelText: 'Judul foto',
          errorText: _pesanError,
        ),
        onChanged: (_) {
          if (_pesanError != null) {
            setState(() => _pesanError = null);
          }
        },
        onSubmitted: (_) => _simpan(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        TextButton(
          onPressed: _simpan,
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

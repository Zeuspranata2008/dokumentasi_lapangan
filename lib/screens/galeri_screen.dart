import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/foto_dokumentasi.dart';
import '../providers/dokumentasi_provider.dart';
import '../utils/izin_perangkat.dart';
import '../widgets/empty_state.dart';
import '../widgets/foto_card.dart';
import 'detail_foto_screen.dart';
import 'kamera_preview_screen.dart';

/// Urutan galeri (Latihan 3).
enum Urutan { terbaru, terlama, judulAZ, judulZA }

/// Layar utama: galeri foto dokumentasi lapangan.
class GaleriScreen extends StatefulWidget {
  const GaleriScreen({super.key});

  @override
  State<GaleriScreen> createState() => _GaleriScreenState();
}

class _GaleriScreenState extends State<GaleriScreen> {
  final _cari = TextEditingController();
  final Set<String> _terpilih = {};
  Urutan _urutan = Urutan.terbaru;

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  /// Filter dan urutkan salinan daftar; data asli di provider tidak berubah.
  List<FotoDokumentasi> _saring(List<FotoDokumentasi> asli) {
    final kunci = _cari.text.trim().toLowerCase();
    final hasil =
        asli.where((f) => f.judul.toLowerCase().contains(kunci)).toList();
    hasil.sort((a, b) => switch (_urutan) {
          Urutan.terbaru => b.waktuAmbil.compareTo(a.waktuAmbil),
          Urutan.terlama => a.waktuAmbil.compareTo(b.waktuAmbil),
          Urutan.judulAZ =>
            a.judul.toLowerCase().compareTo(b.judul.toLowerCase()),
          Urutan.judulZA =>
            b.judul.toLowerCase().compareTo(a.judul.toLowerCase()),
        });
    return hasil;
  }

  void _alihPilih(String id) {
    setState(() {
      if (!_terpilih.remove(id)) _terpilih.add(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DokumentasiProvider>();
    final daftar = _saring(provider.daftarFoto);
    final seleksi = _terpilih.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        leading: seleksi
            ? IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => setState(_terpilih.clear),
              )
            : null,
        title: Text(seleksi
            ? '${_terpilih.length} dipilih'
            : 'Dokumentasi Lapangan'),
        actions: [
          if (_terpilih.length == 1)
            IconButton(
              tooltip: 'Ubah Judul',
              icon: const Icon(Icons.edit),
              onPressed: () => _ubahJudul(provider),
            ),
          if (seleksi)
            IconButton(
              tooltip: 'Hapus terpilih',
              icon: const Icon(Icons.delete),
              onPressed: () => _hapusTerpilih(provider),
            )
          else
            PopupMenuButton<Urutan>(
              icon: const Icon(Icons.sort),
              initialValue: _urutan,
              onSelected: (u) => setState(() => _urutan = u),
              itemBuilder: (_) => const [
                PopupMenuItem(value: Urutan.terbaru, child: Text('Terbaru')),
                PopupMenuItem(value: Urutan.terlama, child: Text('Terlama')),
                PopupMenuItem(value: Urutan.judulAZ, child: Text('Judul A-Z')),
                PopupMenuItem(value: Urutan.judulZA, child: Text('Judul Z-A')),
              ],
            ),
        ],
      ),
      body: provider.kosong
          ? const EmptyState()
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: TextField(
                    controller: _cari,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: 'Cari judul foto',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                Expanded(
                  child: daftar.isEmpty
                      ? const Center(child: Text('Tidak ada hasil'))
                      : GridView.builder(
                          padding: const EdgeInsets.all(16),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.85,
                          ),
                          itemCount: daftar.length,
                          itemBuilder: (context, i) =>
                              _itemGaleri(context, provider, daftar[i]),
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: provider.sedangMemuat
            ? null
            : () => _tampilkanPilihanSumber(context),
        tooltip: 'Tambah foto',
        child: provider.sedangMemuat
            ? const CircularProgressIndicator()
            : const Icon(Icons.add_a_photo),
      ),
    );
  }

  Future<void> _ubahJudul(DokumentasiProvider provider) async {
    final foto =
        provider.daftarFoto.firstWhere((f) => f.id == _terpilih.first);
    final baru = await showDialog<String>(
      context: context,
      builder: (_) => _DialogJudul(judulAwal: foto.judul),
    );
    if (!mounted || baru == null) return;
    provider.ubahJudul(foto.id, baru);
    setState(_terpilih.clear);
  }

  Future<void> _hapusTerpilih(DokumentasiProvider provider) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus Foto'),
        content: Text('Hapus ${_terpilih.length} foto terpilih?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Hapus')),
        ],
      ),
    );
    if (!mounted || yakin != true) return;
    provider.hapusBanyak(Set.of(_terpilih));
    setState(_terpilih.clear);
  }

  Widget _itemGaleri(
  BuildContext context,
  DokumentasiProvider provider,
  FotoDokumentasi foto,
) {
  return Dismissible(
    key: ValueKey(foto.id),
direction: _terpilih.isEmpty
          ? DismissDirection.endToStart
          : DismissDirection.none,
    background: Container(
      color: Colors.red,
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 16),
      child: const Icon(Icons.delete, color: Colors.white),
    ),
    confirmDismiss: (_) => _konfirmasiHapus(context, foto),
    onDismissed: (_) {
      provider.hapusFoto(foto.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Foto "${foto.judul}" dihapus')),
      );
    },
    child: FotoCard(
      foto: foto,
        terpilih: _terpilih.contains(foto.id),
        onTap: () => _terpilih.isEmpty
            ? _bukaDetail(context, foto)
            : _alihPilih(foto.id),
        onLongPress: () => _alihPilih(foto.id),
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
            leading: const Icon(Icons.photo_library),
            title: const Text('Pilih dari Galeri'),
            onTap: () {
              Navigator.of(sheetContext).pop();
                _tambahFoto(context, dariKamera: false);
              },
            ),
            ListTile(
              leading: const Icon(Icons.videocam),
              title: const Text('Pratinjau Kamera'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const KameraPreviewScreen()));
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
              content: Text(
                'Izin ditolak. Aktifkan izin untuk melanjutkan.',
              ),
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

    Future<void> _tampilkanDialogPengaturan(
      BuildContext context,
    ) async {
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
}

/// Dialog ubah judul (Latihan 1); judul tidak boleh kosong.
class _DialogJudul extends StatefulWidget {
  const _DialogJudul({required this.judulAwal});
  final String judulAwal;

  @override
  State<_DialogJudul> createState() => _DialogJudulState();
}

class _DialogJudulState extends State<_DialogJudul> {
  late final _input = TextEditingController(text: widget.judulAwal);
  String? _galat;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ubah Judul'),
      content: TextField(
        controller: _input,
        autofocus: true,
        decoration: InputDecoration(errorText: _galat),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal')),
        TextButton(
          onPressed: () {
            final teks = _input.text.trim();
            if (teks.isEmpty) {
              setState(() => _galat = 'Judul tidak boleh kosong');
            } else {
              Navigator.pop(context, teks);
            }
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}

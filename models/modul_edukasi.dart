class ModulEdukasi {
  final String id;
  final String judul;
  final String kategori;
  final String tingkat; // 'Dasar' | 'Menengah' | 'Lanjutan'
  final double rating;
  final String? gambarUrl;
  final bool terpopuler;
  final String? deskripsi;
  final int jumlahMateri;

  ModulEdukasi({
    required this.id,
    required this.judul,
    required this.kategori,
    required this.tingkat,
    required this.rating,
    required this.jumlahMateri,
    this.gambarUrl,
    this.terpopuler = false,
    this.deskripsi,
  });

  factory ModulEdukasi.fromJson(Map<String, dynamic> json) {
    return ModulEdukasi(
      id: json['id'].toString(),
      judul: json['judul']?.toString() ?? '-',
      kategori: json['kategori']?.toString() ?? '-',
      tingkat: json['tingkat']?.toString() ?? 'Dasar',
      rating: double.tryParse(json['rating'].toString()) ?? 0.0,
      gambarUrl: json['gambar_url']?.toString(),
      terpopuler: json['terpopuler'] == true,
      deskripsi: json['deskripsi']?.toString(),
      jumlahMateri: int.tryParse(json['jumlah_materi'].toString()) ?? 0,
    );
  }
}

/// Satu bagian/langkah materi di dalam sebuah modul.
class MateriModul {
  final String id;
  final int urutan;
  final String judul;
  final String konten;

  MateriModul({
    required this.id,
    required this.urutan,
    required this.judul,
    required this.konten,
  });

  factory MateriModul.fromJson(Map<String, dynamic> json) {
    return MateriModul(
      id: json['id'].toString(),
      urutan: int.tryParse(json['urutan'].toString()) ?? 0,
      judul: json['judul']?.toString() ?? '-',
      konten: json['konten']?.toString() ?? '',
    );
  }
}
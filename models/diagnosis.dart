class Gejala {
  final String id;
  final String gejala;

  Gejala({required this.id, required this.gejala});

  factory Gejala.fromJson(Map<String, dynamic> json) {
    return Gejala(
      id: json['id'].toString(),
      gejala: json['gejala']?.toString() ?? '-',
    );
  }
}

/// Data referensi hama/penyakit beserta gejala-gejala pemicunya.
/// `gejalaIds` dipakai untuk mencocokkan dengan gejala yang dicentang user.
class DiagnosisReferensi {
  final String id;
  final String namaMasalah;
  final String? deskripsi;
  final String? tindakan;
  final String tingkat; // 'berat' | 'sedang' | 'ringan'
  final List<String> gejalaIds;

  DiagnosisReferensi({
    required this.id,
    required this.namaMasalah,
    required this.tingkat,
    required this.gejalaIds,
    this.deskripsi,
    this.tindakan,
  });

  factory DiagnosisReferensi.fromJson(Map<String, dynamic> json) {
    final rawIds = json['gejala_ids'];
    final ids = rawIds is List
        ? rawIds.map((e) => e.toString()).toList()
        : <String>[];

    return DiagnosisReferensi(
      id: json['id'].toString(),
      namaMasalah: json['nama_masalah']?.toString() ?? '-',
      deskripsi: json['deskripsi']?.toString(),
      tindakan: json['tindakan']?.toString(),
      tingkat: json['tingkat']?.toString() ?? 'sedang',
      gejalaIds: ids,
    );
  }
}

/// Satu baris riwayat diagnosis milik user (hasil sudah "dibekukan" saat
/// disimpan, jadi tidak berubah walau data referensi di atas diedit nanti).
class RiwayatDiagnosis {
  final String id;
  final String tanaman;
  final String namaMasalah;
  final String? deskripsi;
  final String? tindakan;
  final String status; // 'perlu_tindakan' | 'sedang' | 'ringan' | 'sehat'
  final DateTime createdAt;

  RiwayatDiagnosis({
    required this.id,
    required this.tanaman,
    required this.namaMasalah,
    required this.status,
    required this.createdAt,
    this.deskripsi,
    this.tindakan,
  });

  factory RiwayatDiagnosis.fromJson(Map<String, dynamic> json) {
    return RiwayatDiagnosis(
      id: json['id'].toString(),
      tanaman: json['tanaman']?.toString() ?? '-',
      namaMasalah: json['nama_masalah']?.toString() ?? '-',
      deskripsi: json['deskripsi']?.toString(),
      tindakan: json['tindakan']?.toString(),
      status: json['status']?.toString() ?? 'sedang',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }
}
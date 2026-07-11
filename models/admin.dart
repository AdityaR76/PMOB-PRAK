class AdminStats {
  final int totalUsers;
  final int totalPetani;
  final int totalKonsultan;
  final int activeConsultations;
  final int totalModul;

  AdminStats({
    required this.totalUsers,
    required this.totalPetani,
    required this.totalKonsultan,
    required this.activeConsultations,
    required this.totalModul,
  });
}

class AdminActivity {
  final String judul;
  final String subjudul;
  final DateTime waktu;
  final String tipe; // 'user_baru' | 'modul_baru' | 'konsultasi_baru'

  AdminActivity({
    required this.judul,
    required this.subjudul,
    required this.waktu,
    required this.tipe,
  });
}

class AdminUserProfile {
  final String id;
  final String nama;
  final String role;
  final String? email;
  final String? noHp;
  final String? alamat;
  final String? fotoProfil;
  final DateTime? createdAt;

  AdminUserProfile({
    required this.id,
    required this.nama,
    required this.role,
    this.email,
    this.noHp,
    this.alamat,
    this.fotoProfil,
    this.createdAt,
  });

  factory AdminUserProfile.fromJson(Map<String, dynamic> json) {
    return AdminUserProfile(
      id: json['id'].toString(),
      nama: json['nama']?.toString() ?? '-',
      role: json['role']?.toString() ?? 'petani',
      email: json['email']?.toString(),
      noHp: json['no_hp']?.toString(),
      alamat: json['alamat']?.toString(),
      fotoProfil: json['foto_profil']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}

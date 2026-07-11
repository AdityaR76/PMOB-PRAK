/// Merepresentasikan satu baris di tabel `profiles`
/// yang dipakai baik untuk user maupun konsultan (dibedakan lewat `role`).
class Consultant {
  final String id;
  final String nama;
  final String? noHp;
  final String? alamat;
  final String? email;
  final String? fotoProfil;

  Consultant({
    required this.id,
    required this.nama,
    this.noHp,
    this.alamat,
    this.email,
    this.fotoProfil,
  });

  factory Consultant.fromJson(Map<String, dynamic> json) {
    return Consultant(
      id: json['id'].toString(),
      nama: json['nama']?.toString() ?? '-',
      noHp: json['no_hp']?.toString(),
      alamat: json['alamat']?.toString(),
      email: json['email']?.toString(),
      fotoProfil: json['foto_profil']?.toString(),
    );
  }
}

class ActiveConsultation {
  final String id;
  final String consultantName;
  final String? photoUrl;
  final String lastMessage;

  ActiveConsultation({
    required this.id,
    required this.consultantName,
    required this.lastMessage,
    this.photoUrl,
  });

  factory ActiveConsultation.fromJson(Map<String, dynamic> json) {
    return ActiveConsultation(
      id: json['id'].toString(),
      consultantName: json['nama']?.toString() ?? '-',
      photoUrl: json['foto_profil']?.toString(),
      lastMessage: json['last_message']?.toString() ?? '',
    );
  }
}
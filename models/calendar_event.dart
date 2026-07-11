class CalendarEvent {
  final String id;
  final DateTime tanggal;
  final String judul;
  final String jenis; // 'tanam' | 'irigasi' | 'pupuk' | 'panen'
  final String? jamMulai;
  final String? jamSelesai;
  final String? lokasi;

  CalendarEvent({
    required this.id,
    required this.tanggal,
    required this.judul,
    required this.jenis,
    this.jamMulai,
    this.jamSelesai,
    this.lokasi,
  });

  factory CalendarEvent.fromJson(Map<String, dynamic> json) {
    return CalendarEvent(
      id: json['id'].toString(),
      tanggal: DateTime.parse(json['tanggal'].toString()),
      judul: json['judul']?.toString() ?? '-',
      jenis: json['jenis']?.toString() ?? 'tanam',
      jamMulai: json['jam_mulai']?.toString(),
      jamSelesai: json['jam_selesai']?.toString(),
      lokasi: json['lokasi']?.toString(),
    );
  }
}
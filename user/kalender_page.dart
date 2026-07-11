import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/calendar_event.dart';
import '../services/calendar_service.dart';

class KalenderPage extends StatefulWidget {
  const KalenderPage({super.key});

  @override
  State<KalenderPage> createState() => _KalenderPageState();
}

class _KalenderPageState extends State<KalenderPage> {
  DateTime currentDate = DateTime(DateTime.now().year, DateTime.now().month);
  int selectedDay = DateTime.now().day;

  late Future<List<CalendarEvent>> _eventsFuture;

  static const Map<String, String> _jenisLabel = {
    'tanam': 'Tanam',
    'irigasi': 'Irigasi',
    'pupuk': 'Pupuk',
    'panen': 'Panen',
  };

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  void _loadEvents() {
    _eventsFuture = CalendarService.getEventsForMonth(
      currentDate.year,
      currentDate.month,
    );
  }

  void nextMonth() {
    setState(() {
      currentDate = DateTime(currentDate.year, currentDate.month + 1);
      selectedDay = 1;
      _loadEvents();
    });
  }

  void prevMonth() {
    setState(() {
      currentDate = DateTime(currentDate.year, currentDate.month - 1);
      selectedDay = 1;
      _loadEvents();
    });
  }

  Color getEventColor(String jenis) {
    switch (jenis) {
      case "tanam":
        return Colors.green;
      case "irigasi":
        return Colors.blue;
      case "pupuk":
        return Colors.orange;
      case "panen":
        return Colors.amber.shade700;
      default:
        return Colors.grey;
    }
  }

  bool _isToday(int day) {
    final now = DateTime.now();
    return now.year == currentDate.year &&
        now.month == currentDate.month &&
        now.day == day;
  }

  Future<void> _openAddEventSheet() async {
    final selectedDate =
    DateTime(currentDate.year, currentDate.month, selectedDay);

    final judulController = TextEditingController();
    final lokasiController = TextEditingController();
    String jenis = 'tanam';
    TimeOfDay? jamMulai;
    TimeOfDay? jamSelesai;
    bool isSaving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            Future<void> pickTime(bool isMulai) async {
              final picked = await showTimePicker(
                context: sheetContext,
                initialTime: TimeOfDay.now(),
              );
              if (picked != null) {
                setSheetState(() {
                  if (isMulai) {
                    jamMulai = picked;
                  } else {
                    jamSelesai = picked;
                  }
                });
              }
            }

            Future<void> submit() async {
              if (judulController.text.trim().isEmpty) {
                ScaffoldMessenger.of(sheetContext).showSnackBar(
                  const SnackBar(content: Text('Judul kegiatan wajib diisi')),
                );
                return;
              }

              setSheetState(() => isSaving = true);

              try {
                await CalendarService.addEvent(
                  tanggal: selectedDate,
                  judul: judulController.text.trim(),
                  jenis: jenis,
                  jamMulai: jamMulai?.format(sheetContext),
                  jamSelesai: jamSelesai?.format(sheetContext),
                  lokasi: lokasiController.text.trim().isEmpty
                      ? null
                      : lokasiController.text.trim(),
                );
                if (!sheetContext.mounted) return;
                Navigator.pop(sheetContext);
                setState(_loadEvents);
              } catch (e) {
                setSheetState(() => isSaving = false);
                if (!sheetContext.mounted) return;
                ScaffoldMessenger.of(sheetContext).showSnackBar(
                  SnackBar(content: Text('Gagal menyimpan: $e')),
                );
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 16,
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      "Tambah Kegiatan",
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      DateFormat('EEEE, d MMMM yyyy', 'id_ID')
                          .format(selectedDate),
                      style: const TextStyle(color: Colors.grey, fontSize: 13),
                    ),
                    const SizedBox(height: 18),

                    TextField(
                      controller: judulController,
                      decoration: InputDecoration(
                        labelText: "Judul Kegiatan",
                        hintText: "Contoh: Tanam Benih Padi",
                        filled: true,
                        fillColor: const Color(0xFFF5F7F2),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    const Text("Jenis Kegiatan",
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: _jenisLabel.entries.map((entry) {
                        final isSelected = jenis == entry.key;
                        final color = getEventColor(entry.key);
                        return ChoiceChip(
                          label: Text(entry.value),
                          selected: isSelected,
                          selectedColor: color,
                          backgroundColor: color.withOpacity(0.12),
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : color,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) {
                            setSheetState(() => jenis = entry.key);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => pickTime(true),
                            icon: const Icon(Icons.access_time, size: 18),
                            label: Text(
                              jamMulai == null
                                  ? "Jam Mulai"
                                  : jamMulai!.format(sheetContext),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => pickTime(false),
                            icon: const Icon(Icons.access_time, size: 18),
                            label: Text(
                              jamSelesai == null
                                  ? "Jam Selesai"
                                  : jamSelesai!.format(sheetContext),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: lokasiController,
                      decoration: InputDecoration(
                        labelText: "Lokasi (opsional)",
                        hintText: "Contoh: Sawah A1",
                        filled: true,
                        fillColor: const Color(0xFFF5F7F2),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isSaving ? null : submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: isSaving
                            ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                            : const Text(
                          "Simpan Kegiatan",
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _deleteEvent(CalendarEvent event) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Hapus Kegiatan"),
        content: Text("Yakin mau hapus \"${event.judul}\"?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Batal"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Hapus", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await CalendarService.deleteEvent(event.id);
      setState(_loadEvents);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    String bulan = DateFormat('MMMM yyyy', 'id_ID').format(currentDate);

    return Scaffold(
      backgroundColor: const Color(0xfff2f2f2),
      appBar: AppBar(
        backgroundColor: Colors.green,
        leading: const BackButton(color: Colors.white),
        title: const Text(
          "Kalender Tanam",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.green,
        onPressed: _openAddEventSheet,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: FutureBuilder<List<CalendarEvent>>(
        future: _eventsFuture,
        builder: (context, snapshot) {
          final isLoading = snapshot.connectionState == ConnectionState.waiting;
          final hasError = snapshot.hasError;
          final events = snapshot.data ?? [];

          // Map tanggal (hari) -> daftar event di hari itu
          final Map<int, List<CalendarEvent>> eventsByDay = {};
          for (final e in events) {
            eventsByDay.putIfAbsent(e.tanggal.day, () => []).add(e);
          }

          final todaysEvents = eventsByDay[selectedDay] ?? [];

          return SafeArea(
            child: Column(
              children: [
                /// HEADER BULAN — bagian ini tetap di atas, tidak ikut scroll
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            onPressed: prevMonth,
                            icon: const Icon(Icons.chevron_left),
                          ),
                          Text(
                            bulan,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          IconButton(
                            onPressed: nextMonth,
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Text("MIN", style: TextStyle(color: Colors.grey, fontSize: 12)),
                          Text("SEN", style: TextStyle(color: Colors.grey, fontSize: 12)),
                          Text("SEL", style: TextStyle(color: Colors.grey, fontSize: 12)),
                          Text("RAB", style: TextStyle(color: Colors.grey, fontSize: 12)),
                          Text("KAM", style: TextStyle(color: Colors.grey, fontSize: 12)),
                          Text("JUM", style: TextStyle(color: Colors.grey, fontSize: 12)),
                          Text("SAB", style: TextStyle(color: Colors.grey, fontSize: 12)),
                        ],
                      ),
                    ],
                  ),
                ),

                /// SISANYA (grid kalender + legend + daftar jadwal) di-scroll
                /// jadi satu, jadi kalau bulan punya 6 baris tanggal, layout
                /// nggak overflow lagi — tinggal geser ke bawah.
                Expanded(
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 24),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: isLoading
                              ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 40),
                            child: Center(
                              child: CircularProgressIndicator(
                                color: Colors.green,
                                strokeWidth: 2,
                              ),
                            ),
                          )
                              : GridView.count(
                            crossAxisCount: 7,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            children: _buildCalendarDays(eventsByDay),
                          ),
                        ),

                        const SizedBox(height: 6),

                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              legend("Tanam", Colors.green),
                              legend("Irigasi", Colors.blue),
                              legend("Pupuk", Colors.orange),
                              legend("Panen", Colors.amber.shade700),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        Container(
                          width: double.infinity,
                          constraints: const BoxConstraints(minHeight: 280),
                          padding: const EdgeInsets.all(16),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    "Jadwal ${selectedDay.toString().padLeft(2, '0')} ${DateFormat('MMMM', 'id_ID').format(currentDate)}",
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade100,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text("${todaysEvents.length} Tugas"),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),

                              if (hasError)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 20),
                                  child: Column(
                                    children: [
                                      Icon(Icons.wifi_off_rounded,
                                          color: Colors.red[300], size: 32),
                                      const SizedBox(height: 8),
                                      const Text(
                                        "Gagal memuat jadwal",
                                        style: TextStyle(color: Colors.grey),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        "${snapshot.error}",
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.grey,
                                          fontSize: 11,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      TextButton(
                                        onPressed: () => setState(_loadEvents),
                                        child: const Text(
                                          "Coba lagi",
                                          style: TextStyle(color: Colors.green),
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else if (todaysEvents.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 30),
                                  child: Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.event_available,
                                            size: 40, color: Colors.grey[400]),
                                        const SizedBox(height: 8),
                                        const Text(
                                          "Belum ada kegiatan di tanggal ini",
                                          style: TextStyle(color: Colors.grey),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              else
                                ListView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: todaysEvents.length,
                                  itemBuilder: (context, index) {
                                    final event = todaysEvents[index];
                                    return taskItem(event);
                                  },
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _buildCalendarDays(Map<int, List<CalendarEvent>> eventsByDay) {
    final firstDay = DateTime(currentDate.year, currentDate.month, 1);
    final lastDay = DateTime(currentDate.year, currentDate.month + 1, 0);

    int startWeekday = firstDay.weekday % 7; // Minggu = 0
    int totalDays = lastDay.day;

    List<Widget> days = [];

    for (int i = 0; i < startWeekday; i++) {
      days.add(const SizedBox());
    }

    for (int i = 1; i <= totalDays; i++) {
      final isSelected = i == selectedDay;
      final isToday = _isToday(i);
      final dayEvents = eventsByDay[i] ?? [];

      days.add(
        GestureDetector(
          onTap: () => setState(() => selectedDay = i),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: isSelected ? Colors.green : Colors.transparent,
                  shape: BoxShape.circle,
                  border: (!isSelected && isToday)
                      ? Border.all(color: Colors.green, width: 1.4)
                      : null,
                ),
                child: Center(
                  child: Text(
                    "$i",
                    style: TextStyle(
                      color: isSelected ? Colors.white : Colors.black87,
                      fontWeight:
                      (isSelected || isToday) ? FontWeight.bold : FontWeight.normal,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 3),
              SizedBox(
                height: 6,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: dayEvents.take(3).map((e) {
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      width: 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: getEventColor(e.jenis),
                        shape: BoxShape.circle,
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return days;
  }

  Widget legend(String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(text, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  Widget taskItem(CalendarEvent event) {
    final color = getEventColor(event.jenis);
    final waktu = [
      if (event.jamMulai != null) event.jamMulai!,
      if (event.jamSelesai != null) event.jamSelesai!,
    ].join(' - ');

    return Dismissible(
      key: ValueKey(event.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        color: Colors.red.shade400,
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        await _deleteEvent(event);
        return false; // penghapusan sudah ditangani manual di _deleteEvent
      },
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.15),
          child: Icon(Icons.eco, color: color),
        ),
        title: Text(event.judul),
        subtitle: Text(waktu.isEmpty ? _jenisLabel[event.jenis] ?? event.jenis : waktu),
        trailing: event.lokasi != null ? Text(event.lokasi!) : null,
      ),
    );
  }
}
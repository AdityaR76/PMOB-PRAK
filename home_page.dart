import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'user/modul_edukasi_page.dart';
import 'user/diagnosis_hama_page.dart';
import 'user/profil_page.dart';
import 'user/kalender_page.dart';
import 'user/konsultasi_page.dart';
import 'models/modul_edukasi.dart';
import 'services/modul_edukasi_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {

  final SupabaseClient _supabase = Supabase.instance.client;

  String _userName = "User";

  String? _userPhotoUrl;

  bool _isLoadingName = true;

  late Future<ModulEdukasi?> _modulTerbaruFuture;

  /// WEATHER STATE
  double? _temperature;

  int? _humidity;

  double? _windSpeed;

  String _weatherCondition = "";

  IconData _weatherIcon = Icons.wb_sunny;

  bool _isLoadingWeather = true;

  String? _weatherError;

  double? _latitude;

  double? _longitude;

  @override
  void initState() {
    super.initState();
    _getUserName();
    _getWeather();
    _modulTerbaruFuture = ModulEdukasiService.getModulTerbaru();
  }

  Future<void> _getWeather() async {

    setState(() {
      _isLoadingWeather = true;
      _weatherError = null;
    });

    try {

      // 1. Cek apakah layanan lokasi aktif
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        setState(() {
          _weatherError = "Aktifkan layanan lokasi (GPS)";
          _isLoadingWeather = false;
        });
        return;
      }

      // 2. Cek & minta izin lokasi
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();

        if (permission == LocationPermission.denied) {
          setState(() {
            _weatherError = "Izin lokasi ditolak";
            _isLoadingWeather = false;
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _weatherError = "Izin lokasi ditolak permanen. Aktifkan lewat pengaturan aplikasi";
          _isLoadingWeather = false;
        });
        return;
      }

      // 3. Ambil posisi GPS user
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15),
        ),
      );

      _latitude = position.latitude;
      _longitude = position.longitude;

      // 4. Fetch cuaca dari Open-Meteo berdasarkan lat/lon
      final url = Uri.parse(
        "https://api.open-meteo.com/v1/forecast"
            "?latitude=${position.latitude}"
            "&longitude=${position.longitude}"
            "&current=temperature_2m,relative_humidity_2m,wind_speed_10m,weather_code"
            "&timezone=auto",
      );

      final response = await http.get(url);

      if (response.statusCode != 200) {
        throw Exception("Gagal mengambil data cuaca");
      }

      final data = jsonDecode(response.body);
      final current = data['current'];

      final weatherCode = current['weather_code'] as int;

      if (!mounted) return;

      setState(() {
        _temperature = (current['temperature_2m'] as num).toDouble();
        _humidity = (current['relative_humidity_2m'] as num).toInt();
        _windSpeed = (current['wind_speed_10m'] as num).toDouble();
        final mapped = _mapWeatherCode(weatherCode);
        _weatherCondition = mapped.$1;
        _weatherIcon = mapped.$2;
        _isLoadingWeather = false;
      });

    } catch (e) {

      if (!mounted) return;

      setState(() {
        _weatherError = "Gagal memuat cuaca";
        _isLoadingWeather = false;
      });

    }
  }

  /// MAPPING WMO WEATHER CODE -> TEKS & ICON
  /// Referensi: https://open-meteo.com/en/docs (WMO Weather interpretation codes)

  (String, IconData) _mapWeatherCode(int code) {

    if (code == 0) {
      return ("Cerah", Icons.wb_sunny);
    } else if (code == 1 || code == 2) {
      return ("Cerah Berawan", Icons.wb_cloudy);
    } else if (code == 3) {
      return ("Berawan", Icons.cloud);
    } else if (code == 45 || code == 48) {
      return ("Berkabut", Icons.foggy);
    } else if (code >= 51 && code <= 57) {
      return ("Gerimis", Icons.grain);
    } else if (code >= 61 && code <= 67) {
      return ("Hujan", Icons.umbrella);
    } else if (code >= 71 && code <= 77) {
      return ("Salju", Icons.ac_unit);
    } else if (code >= 80 && code <= 82) {
      return ("Hujan Deras", Icons.umbrella);
    } else if (code >= 95) {
      return ("Badai Petir", Icons.thunderstorm);
    }

    return ("Tidak Diketahui", Icons.help_outline);
  }

  void _showWeatherDetail() {

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return _WeatherDetailSheet(
          latitude: _latitude!,
          longitude: _longitude!,
          mapWeatherCode: _mapWeatherCode,
        );
      },
    );
  }

  /// AMBIL NAMA & FOTO PROFIL USER DARI TABEL PROFILES

  Future<void> _getUserName() async {

    try {

      final uid = _supabase.auth.currentUser?.id;

      if (uid == null) {
        setState(() {
          _isLoadingName = false;
        });
        return;
      }

      final data = await _supabase
          .from('profiles')
          .select('nama, foto_profil')
          .eq('id', uid)
          .single();

      if (!mounted) return;

      setState(() {
        _userName = data['nama'] ?? "User";
        _userPhotoUrl = (data['foto_profil'] as String?)?.trim();
        if (_userPhotoUrl != null && _userPhotoUrl!.isEmpty) {
          _userPhotoUrl = null;
        }
        _isLoadingName = false;
      });

    } catch (e) {

      if (!mounted) return;

      setState(() {
        _isLoadingName = false;
      });

    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F2),

      /// BOTTOM NAVIGATION
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: 0,
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          if (index == 1) {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ModulEdukasiPage()));
          } else if (index == 2) {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const KonsultasiPage()));
          } else if (index == 3) {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const ProfilPage()));
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: "Beranda",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.article_outlined),
            label: "Modul",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline),
            label: "Konsultasi",
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: "Profil",
          ),
        ],
      ),

      /// BODY
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              /// HEADER
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      _buildProfileAvatar(),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Selamat Datang di Farmora",
                            style: TextStyle(fontSize: 12, color: Colors.black54),
                          ),
                          _isLoadingName
                              ? const SizedBox(
                            height: 18,
                            width: 80,
                            child: LinearProgressIndicator(),
                          )
                              : Text(
                            "Halo, $_userName!",
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Icon(Icons.notifications_none, size: 26),
                ],
              ),

              const SizedBox(height: 20),

              /// WEATHER CARD
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF43A047), Color(0xFF76C442), Color(0xFFD4E157)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "CUACA HARI INI",
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        if (!_isLoadingWeather && _weatherError == null)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text("Kelembapan: ${_humidity ?? '-'}%",
                                  style: const TextStyle(color: Colors.white, fontSize: 13)),
                              Text("Angin: ${_windSpeed?.toStringAsFixed(0) ?? '-'} km/j",
                                  style: const TextStyle(color: Colors.white, fontSize: 13)),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    if (_isLoadingWeather)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        ),
                      )
                    else if (_weatherError != null)
                      Row(
                        children: [
                          const Icon(Icons.error_outline,
                              color: Colors.white, size: 28),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _weatherError!,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 13),
                            ),
                          ),
                          IconButton(
                            onPressed: _getWeather,
                            icon: const Icon(Icons.refresh,
                                color: Colors.white),
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          Icon(_weatherIcon, color: Colors.yellow, size: 44),
                          const SizedBox(width: 10),
                          Text(
                            "${_temperature?.toStringAsFixed(0) ?? '-'}°C",
                            style: const TextStyle(
                                fontSize: 44,
                                color: Colors.white,
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),

                    const SizedBox(height: 8),

                    if (!_isLoadingWeather && _weatherError == null)
                      Text(
                        "• Kondisi $_weatherCondition",
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                      ),

                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Waktu yang tepat untuk\npemupukan hari ini.",
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        ElevatedButton(
                          onPressed: (_isLoadingWeather || _latitude == null)
                              ? null
                              : _showWeatherDetail,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white.withOpacity(0.3),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                          ),
                          child: const Text("Detail\nCuaca",
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              /// QUICK ACCESS
              const Text(
                "Akses Cepat",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),

              const SizedBox(height: 15),

              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.3,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _quickMenu(
                    context,
                    Icons.school_outlined,
                    "Modul Edukasi",
                    const Color(0xFFE8F5E9),
                    Colors.green,
                    const ModulEdukasiPage(),
                  ),
                  _quickMenu(
                    context,
                    Icons.calendar_month,
                    "Kalender Tanam",
                    const Color(0xFFE3F2FD),
                    Colors.blue,
                    const KalenderPage(),
                  ),
                  _quickMenu(
                    context,
                    Icons.settings_outlined,
                    "Diagnosis Hama",
                    const Color(0xFFFFEBEE),
                    Colors.red,
                    const DiagnosisHamaPage(),
                  ),
                  _quickMenu(
                    context,
                    Icons.chat_outlined,
                    "Konsultasi",
                    const Color(0xFFEDE7F6),
                    Colors.indigo,
                    const KonsultasiPage(),
                  ),
                ],
              ),

              const SizedBox(height: 25),

              /// TIPS HEADER
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Tips Hari Ini",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ModulEdukasiPage()),
                    ),
                    child: const Text(
                      "Lihat Semua",
                      style: TextStyle(color: Colors.green),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 15),

              /// TIPS CARD — modul edukasi paling baru dibuat
              FutureBuilder<ModulEdukasi?>(
                future: _modulTerbaruFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Container(
                      height: 170,
                      width: double.infinity,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const CircularProgressIndicator(
                        color: Colors.green,
                        strokeWidth: 2,
                      ),
                    );
                  }

                  final modul = snapshot.data;
                  if (modul == null) {
                    return Container(
                      height: 170,
                      width: double.infinity,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        "Belum ada modul edukasi tersedia.",
                        style: TextStyle(color: Colors.grey),
                      ),
                    );
                  }

                  return GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ModulEdukasiPage()),
                    ),
                    child: Container(
                      height: 170,
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        color: Colors.grey.shade800,
                        image: modul.gambarUrl != null
                            ? DecorationImage(
                          image: NetworkImage(modul.gambarUrl!),
                          fit: BoxFit.cover,
                          opacity: 0.5,
                          onError: (_, __) {},
                        )
                            : const DecorationImage(
                          image: AssetImage("assets/images/farm.jpg"),
                          fit: BoxFit.cover,
                          opacity: 0.5,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.green,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              "MODUL BARU",
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            modul.judul,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            "${modul.jumlahMateri} Materi • Tingkat ${modul.tingkat}",
                            style: const TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  /// Avatar profil: pakai foto dari Supabase (`foto_profil`) kalau ada,
  /// fallback ke ikon orang kalau belum upload foto / gagal dimuat.
  Widget _buildProfileAvatar() {
    return CircleAvatar(
      radius: 22,
      backgroundColor: Colors.grey.shade300,
      backgroundImage:
      _userPhotoUrl != null ? NetworkImage(_userPhotoUrl!) : null,
      onBackgroundImageError: _userPhotoUrl != null ? (_, __) {} : null,
      child: _userPhotoUrl == null
          ? const Icon(Icons.person, color: Colors.grey)
          : null,
    );
  }

  Widget _quickMenu(
      BuildContext context,
      IconData icon,
      String title,
      Color bgColor,
      Color iconColor,
      Widget page,
      ) {
    return GestureDetector(
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => page)),
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(15),
        ),
        padding: const EdgeInsets.all(15),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 24, color: Colors.white),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                  color: iconColor),
            ),
          ],
        ),
      ),
    );
  }
}

/// ==========================================
/// BOTTOM SHEET - DETAIL CUACA
/// ==========================================

class _WeatherDetailSheet extends StatefulWidget {

  final double latitude;

  final double longitude;

  final (String, IconData) Function(int) mapWeatherCode;

  const _WeatherDetailSheet({
  required this.latitude,
  required this.longitude,
  required this.mapWeatherCode,
  });

  @override
  State<_WeatherDetailSheet> createState() => _WeatherDetailSheetState();
}

class _WeatherDetailSheetState extends State<_WeatherDetailSheet> {

  bool _isLoading = true;

  String? _error;

  double? _feelsLike;

  double? _tempMax;

  double? _tempMin;

  int? _rainChance;

  double? _uvIndex;

  List<Map<String, dynamic>> _hourly = [];

  @override
  void initState() {
    super.initState();
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {

      final url = Uri.parse(
        "https://api.open-meteo.com/v1/forecast"
            "?latitude=${widget.latitude}"
            "&longitude=${widget.longitude}"
            "&current=temperature_2m,apparent_temperature,weather_code"
            "&hourly=temperature_2m,weather_code,precipitation_probability"
            "&daily=temperature_2m_max,temperature_2m_min,precipitation_probability_max,uv_index_max"
            "&timezone=auto"
            "&forecast_days=1",
      );

      final response = await http.get(url);

      if (response.statusCode != 200) {
        throw Exception("Gagal memuat detail cuaca");
      }

      final data = jsonDecode(response.body);

      final current = data['current'];
      final daily = data['daily'];
      final hourly = data['hourly'];

      // Ambil jam sekarang, tampilkan 8 jam ke depan
      final currentTimeStr = current['time'] as String;
      final hourlyTimes = List<String>.from(hourly['time']);

      final startIndex = hourlyTimes.indexWhere(
              (t) => t.compareTo(currentTimeStr) >= 0);

      final safeStart = startIndex == -1 ? 0 : startIndex;

      final endIndex =
      (safeStart + 8 > hourlyTimes.length) ? hourlyTimes.length : safeStart + 8;

      final List<Map<String, dynamic>> hourlyList = [];

      for (int i = safeStart; i < endIndex; i++) {

        final timeLabel = DateTime.parse(hourlyTimes[i]);

        hourlyList.add({
          'time': "${timeLabel.hour.toString().padLeft(2, '0')}:00",
          'temp': (hourly['temperature_2m'][i] as num).toDouble(),
          'code': hourly['weather_code'][i] as int,
        });

      }

      if (!mounted) return;

      setState(() {
        _feelsLike = (current['apparent_temperature'] as num).toDouble();
        _tempMax = (daily['temperature_2m_max'][0] as num).toDouble();
        _tempMin = (daily['temperature_2m_min'][0] as num).toDouble();
        _rainChance = (daily['precipitation_probability_max'][0] as num).toInt();
        _uvIndex = (daily['uv_index_max'][0] as num).toDouble();
        _hourly = hourlyList;
        _isLoading = false;
      });

    } catch (e) {

      if (!mounted) return;

      setState(() {
        _error = "Gagal memuat detail cuaca";
        _isLoading = false;
      });

    }
  }

  @override
  Widget build(BuildContext context) {

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            /// HANDLE BAR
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

            const Text(
              "Detail Cuaca",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 16),

            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 30),
                child: Column(
                  children: [
                    Text(
                      _error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: _fetchDetail,
                      child: const Text("Coba Lagi"),
                    ),
                  ],
                ),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  /// RINGKASAN HARI INI
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F7EE),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _detailStat(
                          Icons.thermostat,
                          "Terasa Seperti",
                          "${_feelsLike?.toStringAsFixed(0) ?? '-'}°C",
                        ),
                        _detailStat(
                          Icons.arrow_upward,
                          "Suhu Max",
                          "${_tempMax?.toStringAsFixed(0) ?? '-'}°C",
                        ),
                        _detailStat(
                          Icons.arrow_downward,
                          "Suhu Min",
                          "${_tempMin?.toStringAsFixed(0) ?? '-'}°C",
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF2F7EE),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _detailStat(
                          Icons.water_drop_outlined,
                          "Peluang Hujan",
                          "${_rainChance ?? '-'}%",
                        ),
                        _detailStat(
                          Icons.wb_sunny_outlined,
                          "Indeks UV",
                          _uvIndex?.toStringAsFixed(1) ?? '-',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    "Prakiraan Per Jam",
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),

                  const SizedBox(height: 12),

                  SizedBox(
                    height: 100,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _hourly.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 14),
                      itemBuilder: (context, index) {

                        final item = _hourly[index];

                        final mapped =
                        widget.mapWeatherCode(item['code'] as int);

                        return Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              item['time'] as String,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black54,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Icon(mapped.$2, color: Colors.orange, size: 22),
                            const SizedBox(height: 8),
                            Text(
                              "${(item['temp'] as double).toStringAsFixed(0)}°",
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        );

                      },
                    ),
                  ),

                ],
              ),

          ],
        ),
      ),
    );
  }

  Widget _detailStat(IconData icon, String label, String value) {

    return Column(
      children: [
        Icon(icon, color: Colors.green, size: 22),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.black54),
        ),
      ],
    );
  }
}
import 'package:bamboozle/memory%20grid/memory_grid_view.dart';
import 'package:bamboozle/pile%20line/pipe_line_view.dart';
import 'package:bamboozle/sandi%20wajah/sandi_wajah_view.dart';
import 'package:bamboozle/setting/setting_view.dart';
import 'package:bamboozle/sleep_time/sleep_time_view.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'dart:ui';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  int streakCount = 1;

  // --- AUDIO PLAYER KHUSUS DASHBOARD ---
  late AudioPlayer _dashboardBgmPlayer;
  bool _isAudioOn = true;

  final List<Map<String, dynamic>> games = const [
    {'id': 1, 'name': 'Panda Memory', 'image': 'assets/images/1.png'},
    {'id': 2, 'name': 'Jalur Bambu', 'image': 'assets/images/2.png'},
    {'id': 3, 'name': 'Sandi Wajah', 'image': 'assets/images/3.png'},
    {'id': 4, 'name': 'Waktunya Tidur', 'image': 'assets/images/4.png'},
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this); // Memantau app lifecycle
    _dashboardBgmPlayer = AudioPlayer();

    // Inisialisasi Audio dan Pengecekan Absen
    _initDashboardAudio().then((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkAttendance();
      });
    });
  }

  // Cek apakah suara diizinkan nyala
  Future<void> _initDashboardAudio() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isAudioOn = prefs.getBool('is_audio_on') ?? true;
    });

    _dashboardBgmPlayer.setReleaseMode(ReleaseMode.loop); // Looping terus

    if (_isAudioOn) {
      await _dashboardBgmPlayer.play(
        AssetSource('sounds/bgm_dashboard.mp3'),
        volume: 0.4,
      );
    }
  }

  // Fungsi dipanggil HANYA saat kembali dari halaman SETTINGS
  Future<void> _refreshAudioSettings() async {
    final prefs = await SharedPreferences.getInstance();
    bool newAudioStatus = prefs.getBool('is_audio_on') ?? true;

    if (newAudioStatus != _isAudioOn) {
      setState(() {
        _isAudioOn = newAudioStatus;
      });
      if (_isAudioOn) {
        // Jika dinyalakan ulang di settings, resume atau play ulang
        await _dashboardBgmPlayer.resume();
        if (_dashboardBgmPlayer.state != PlayerState.playing) {
          await _dashboardBgmPlayer.play(
            AssetSource('sounds/bgm_dashboard.mp3'),
            volume: 0.4,
          );
        }
      } else {
        // Jika dimatikan di settings, langsung pause
        await _dashboardBgmPlayer.pause();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _dashboardBgmPlayer.dispose();
    super.dispose();
  }

  // --- APP LIFECYCLE (Berjaga-jaga jika HP diminimize) ---
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _dashboardBgmPlayer.pause();
    } else if (state == AppLifecycleState.resumed) {
      if (_isAudioOn) {
        _dashboardBgmPlayer.resume();
      }
    }
  }

  // --- LOGIKA ABSENSI ---
  Future<void> _checkAttendance() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    String? lastLoginStr = prefs.getString('last_login_date');
    int savedStreak = prefs.getInt('streak_count') ?? 0;

    if (lastLoginStr == null) {
      streakCount = 1;
      await prefs.setString('last_login_date', today.toIso8601String());
      await prefs.setInt('streak_count', 1);
      _showAttendanceDialog(
        "Selamat Datang!",
        "Mulai petualangan otakmu hari ini. Jangan lupa balik lagi besok ya!",
      );
    } else {
      DateTime lastLogin = DateTime.parse(lastLoginStr);
      final difference = today.difference(lastLogin).inDays;

      if (difference == 1) {
        streakCount = savedStreak + 1;
        await prefs.setString('last_login_date', today.toIso8601String());
        await prefs.setInt('streak_count', streakCount);
        _showAttendanceDialog(
          "Luar Biasa!",
          "Ini hari ke-$streakCount kamu berlatih. Fokusmu semakin tajam!",
        );
      } else if (difference > 1) {
        streakCount = 1;
        await prefs.setString('last_login_date', today.toIso8601String());
        await prefs.setInt('streak_count', 1);
        _showAttendanceDialog(
          "Selamat Datang Kembali!",
          "Lama tidak terlihat! Ayo mulai lagi dari hari ke-1.",
        );
      } else {
        setState(() {
          streakCount = savedStreak;
        });
      }
    }
  }

  void _showAttendanceDialog(String title, String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF0B2B1E),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFD4AF37), width: 2),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFD4AF37).withOpacity(0.3),
                blurRadius: 15,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.stars_rounded,
                color: Color(0xFFD4AF37),
                size: 60,
              ),
              const SizedBox(height: 15),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFD4AF37),
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 25),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD4AF37),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'AYO MULAI!',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/bg.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // --- 1. LOGO & SETTINGS ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Image.asset(
                      'assets/images/logo.png',
                      height: 80,
                      fit: BoxFit.contain,
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.settings,
                        color: Colors.white,
                        size: 28,
                      ),
                      onPressed: () async {
                        // Tidak di-pause karena Settings tidak punya lagu sendiri
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const SettingsScreen(),
                          ),
                        );
                        // Saat kembali, cek apakah status audio diubah
                        _refreshAudioSettings();
                      },
                    ),
                  ],
                ),
              ),

              // --- 2. GLASSMORPHISM CARD ---
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 10.0,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                    child: Container(
                      padding: const EdgeInsets.all(20.0),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.4),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Halo, Petualang Otak!',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'Siap melatih fokus dan logikamu hari ini?',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.3),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.local_fire_department,
                                  color: Colors.orangeAccent,
                                  size: 28,
                                ),
                                Text(
                                  '$streakCount Hari',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // --- 3. GRID GAME ---
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: GridView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: games.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 16.0,
                          mainAxisSpacing: 16.0,
                          childAspectRatio: 0.9,
                        ),
                    itemBuilder: (context, index) {
                      return GestureDetector(
                        onTap: () async {
                          Widget targetPage;
                          switch (games[index]['id']) {
                            case 1:
                              targetPage = const MemoryGamePage();
                              break;
                            case 2:
                              targetPage = const BambooPathPage();
                              break;
                            case 3:
                              targetPage = const PandaCodePage();
                              break;
                            case 4:
                              targetPage = const SleepTimePage();
                              break;
                            default:
                              return;
                          }

                          // PAUSE LAGU DASHBOARD SAAT MASUK KE GAME
                          _dashboardBgmPlayer.pause();

                          // Pindah Halaman & Tunggu sampai kembali
                          await Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => targetPage),
                          );

                          // RESUME LAGU DASHBOARD SAAT KEMBALI (Jika Audio ON)
                          if (_isAudioOn) {
                            _dashboardBgmPlayer.resume();
                          }
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Image.asset(
                            games[index]['image'],
                            fit: BoxFit.contain,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

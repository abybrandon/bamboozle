import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart'; // Untuk efek tap sfx (opsional)

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool isAudioOn = true;
  Map<int, int> topLevels = {};
  
  // Opsional: Buat bunyi 'tap' pas tombol dinyala/matikan
  late AudioPlayer sfxPlayer; 

  final List<Map<String, dynamic>> games = const [
    {'id': 1, 'name': 'Panda Memory', 'image': 'assets/images/1.png'},
    {'id': 2, 'name': 'Jalur Bambu', 'image': 'assets/images/2.png'},
    {'id': 3, 'name': 'Sandi Wajah', 'image': 'assets/images/3.png'},
    {'id': 4, 'name': 'Waktunya Tidur', 'image': 'assets/images/4.png'},
  ];

  @override
  void initState() {
    super.initState();
    sfxPlayer = AudioPlayer();
    _loadSettings();
  }

  @override
  void dispose() {
    sfxPlayer.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      isAudioOn = prefs.getBool('is_audio_on') ?? true;
      for (var game in games) {
        topLevels[game['id']] = prefs.getInt('top_level_${game['id']}') ?? 1;
      }
    });
  }

  Future<void> _toggleAudio(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      isAudioOn = value;
    });
    await prefs.setBool('is_audio_on', isAudioOn);
    
    // Bunyikan tap jika audio DINYALAKAN (kalau dimatikan jangan bunyi)
    if (isAudioOn) {
      sfxPlayer.play(AssetSource('sounds/tap.mp3'));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B2B1E),
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/bg.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- HEADER ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_rounded, color: Color(0xFFD4AF37)),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Text(
                      'PENGATURAN',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFD4AF37),
                        letterSpacing: 2,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              // --- KARTU PENGATURAN AUDIO ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                  decoration: BoxDecoration(
                    color: const Color(0xFF112A20).withOpacity(0.85),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: const Color(0xFFD4AF37).withOpacity(0.5)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isAudioOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                            color: const Color(0xFFD4AF37),
                            size: 28,
                          ),
                          const SizedBox(width: 15),
                          const Text(
                            'Suara & Musik',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ],
                      ),
                      Switch(
                        value: isAudioOn,
                        onChanged: _toggleAudio,
                        activeColor: const Color(0xFFD4AF37),
                        activeTrackColor: const Color(0xFFD4AF37).withOpacity(0.4),
                        inactiveThumbColor: Colors.grey,
                        inactiveTrackColor: Colors.grey.withOpacity(0.4),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // --- HEADER PENCAPAIAN TERTINGGI ---
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 30),
                child: Text(
                  'PENCAPAIAN TERTINGGI',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white70,
                    letterSpacing: 2,
                  ),
                ),
              ),

              const SizedBox(height: 15),

              // --- LIST PENCAPAIAN ---
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    itemCount: games.length,
                    itemBuilder: (context, index) {
                      final game = games[index];
                      final topLevel = topLevels[game['id']] ?? 1;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF071A12).withOpacity(0.8),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: const Color(0xFF185A3D), width: 1.5),
                        ),
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.asset(
                                game['image'],
                                width: 50,
                                height: 50,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: 15),
                            Expanded(
                              child: Text(
                                game['name'],
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFD4AF37).withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: const Color(0xFFD4AF37)),
                              ),
                              child: Text(
                                'LVL $topLevel',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFD4AF37),
                                ),
                              ),
                            ),
                          ],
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
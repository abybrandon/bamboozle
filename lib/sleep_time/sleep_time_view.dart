import 'dart:math';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';

class SleepTimePage extends StatefulWidget {
  const SleepTimePage({super.key});

  @override
  State<SleepTimePage> createState() => _SleepTimePageState();
}

class _SleepTimePageState extends State<SleepTimePage> {
  int currentLevel = 1;
  int highestLevel = 1;
  final int maxLevel = 50;

  bool isAudioOn = true;
  late AudioPlayer bgmPlayer;
  late AudioPlayer sfxPlayer;

  // State array 1D untuk menampung status Panda (true = bangun, false = tidur)
  List<bool> grid = [];
  int gridSize = 3; // Akan berubah jadi 3x3, 4x4, 5x5, dst.
  bool isChecking = false;

  // --- TAMBAHAN VARIABEL WAKTU ---
  int timeLeft = 60;
  Timer? _levelTimer;

  @override
  void initState() {
    super.initState();
    bgmPlayer = AudioPlayer();
    sfxPlayer = AudioPlayer();

    _initDataAndAudio();
  }

  Future<void> _initDataAndAudio() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      highestLevel = prefs.getInt('top_level_4') ?? 1;
      isAudioOn = prefs.getBool('is_audio_on') ?? true;
    });

    if (isAudioOn) {
      bgmPlayer.setReleaseMode(ReleaseMode.loop);
      bgmPlayer.play(AssetSource('sounds/bgm_time_sleep.mp3'), volume: 0.3);
    }

    _generateLevel();
  }

  @override
  void dispose() {
    _levelTimer?.cancel(); // Pastikan timer mati saat keluar halaman
    bgmPlayer.dispose();
    sfxPlayer.dispose();
    super.dispose();
  }

  Future<void> _playSound(String fileName) async {
    if (isAudioOn) {
      try {
        await sfxPlayer.play(AssetSource('sounds/$fileName'));
      } catch (e) {
        debugPrint("Audio Error: $e");
      }
    }
  }

  // --- LOGIKA TINGKAT KESULITAN ---
  void _setDifficulty() {
    if (currentLevel <= 10) {
      gridSize = 3; // 3x3
    } else if (currentLevel <= 25) {
      gridSize = 4; // 4x4
    } else if (currentLevel <= 40) {
      gridSize = 5; // 5x5
    } else {
      gridSize = 6; // 6x6 (Sangat menantang!)
    }
  }

  // --- LOGIKA WAKTU (TIMER) ---
  void _startTimer() {
    _levelTimer?.cancel(); // Reset timer lama

    // Waktu dasar = 20 detik + (10 detik x ukuran grid)
    // Contoh: Grid 3x3 = 50 detik. Grid 6x6 = 80 detik.
    int baseTime = 20 + (gridSize * 10); 
    
    // Kurangi waktu berdasarkan level agar makin sulit, tapi batas minimal 15 detik
    timeLeft = max(15, baseTime - currentLevel);

    _levelTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || isChecking) return;

      setState(() {
        if (timeLeft > 0) {
          timeLeft--;
          
          // Peringatan 10 detik terakhir
          if (timeLeft <= 10 && timeLeft > 0) {
            _playSound('countdown.mp3'); // Bunyi tick-tock tegang!
          }
        } else {
          // Waktu Habis
          timer.cancel();
          _triggerGameOver();
        }
      });
    });
  }

  // --- GENERATOR LEVEL REVERSE-SCRAMBLE ---
  void _generateLevel() {
    _setDifficulty();
    final random = Random();

    grid = List.filled(gridSize * gridSize, false);

    int scrambleMoves = currentLevel + 3;

    for (int i = 0; i < scrambleMoves; i++) {
      int rx = random.nextInt(gridSize);
      int ry = random.nextInt(gridSize);
      _tapPanda(rx, ry, isScrambling: true);
    }

    if (!grid.contains(true)) {
      _tapPanda(
        random.nextInt(gridSize),
        random.nextInt(gridSize),
        isScrambling: true,
      );
    }

    // Mulai Timer setelah grid selesai disiapkan
    _startTimer();

    setState(() {}); // Render UI
  }

  void _toggle(int x, int y) {
    if (x >= 0 && x < gridSize && y >= 0 && y < gridSize) {
      int index = y * gridSize + x;
      grid[index] = !grid[index];
    }
  }

  void _tapPanda(int x, int y, {bool isScrambling = false}) {
    // Cegah tap kalau waktu habis / sedang proses menang
    if (!isScrambling && (isChecking || timeLeft <= 0)) return;

    if (!isScrambling) _playSound('tap.mp3');

    if (!isScrambling) {
      setState(() {
        _toggle(x, y);
        _toggle(x - 1, y); // Kiri
        _toggle(x + 1, y); // Kanan
        _toggle(x, y - 1); // Atas
        _toggle(x, y + 1); // Bawah
      });
      _checkWin();
    } else {
      _toggle(x, y);
      _toggle(x - 1, y);
      _toggle(x + 1, y);
      _toggle(x, y - 1);
      _toggle(x, y + 1);
    }
  }

  void _checkWin() {
    if (grid.contains(true)) return;

    if (!isChecking) {
      isChecking = true;
      _triggerWin();
    }
  }

  // --- FUNGSI GAME OVER (WAKTU HABIS) ---
  void _triggerGameOver() {
    isChecking = true;
    _playSound('gameover.mp3'); 
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF112A20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Colors.redAccent, width: 2),
        ),
        title: const Text(
          'Waktu Habis! ⏰',
          style: TextStyle(
            color: Colors.redAccent,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text(
          'Panda keburu ngantuk berat dan tidur sembarangan. Ayo lebih cepat!',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              _playSound('tap.mp3');
              Navigator.pop(context);
              setState(() {
                isChecking = false;
                _generateLevel(); // Mengulang level yang sama
              });
            },
            child: const Text('Coba Lagi', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _triggerWin() async {
    _levelTimer?.cancel(); // Langsung matikan timer saat menang
    _playSound('correct.mp3');
    
    if (currentLevel > highestLevel) {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        highestLevel = currentLevel;
      });
      await prefs.setInt('top_level_4', highestLevel);
    }

    Future.delayed(const Duration(milliseconds: 600), () {
      if (currentLevel >= maxLevel) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => Dialog(
            backgroundColor: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: const Color(0xFF0B2B1E),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: const Color(0xFFD4AF37), width: 3),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFD4AF37).withOpacity(0.5),
                    blurRadius: 20,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.nights_stay_rounded,
                    color: Color(0xFFD4AF37),
                    size: 80,
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'PANDA MASTER! 🏆',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFFD4AF37),
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                  const SizedBox(height: 15),
                  const Text(
                    'Ssst...\nKamu telah menidurkan semua panda di 50 level.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFD4AF37),
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        elevation: 5,
                      ),
                      onPressed: () {
                        _playSound('tap.mp3');
                        Navigator.pop(context); 
                        Navigator.pop(context); 
                      },
                      child: const Text(
                        'KEMBALI KE MENU UTAMA',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      } else {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            backgroundColor: const Color(0xFF112A20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: Color(0xFFD4AF37)),
            ),
            title: const Text(
              'Mimpi Indah! 💤',
              style: TextStyle(
                color: Color(0xFFD4AF37),
                fontWeight: FontWeight.bold,
              ),
            ),
            content: const Text(
              'Semua panda sudah tertidur pulas.',
              style: TextStyle(color: Colors.white70),
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD4AF37),
                  foregroundColor: Colors.black,
                ),
                onPressed: () {
                  _playSound('tap.mp3');
                  Navigator.pop(context);
                  setState(() {
                    currentLevel++;
                    isChecking = false;
                    _generateLevel();
                  });
                },
                child: const Text('Lanjut'),
              ),
            ],
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Penentuan warna indikator waktu (Merah kalau sisa <= 10 detik)
    Color timerColor = timeLeft <= 10 ? Colors.redAccent : const Color(0xFFD4AF37);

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
            children: [
              // --- HEADER ---
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.arrow_back_ios_rounded,
                            color: Color(0xFFD4AF37),
                          ),
                          onPressed: () {
                            _playSound('tap.mp3');
                            Navigator.pop(context);
                          },
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF112A20).withOpacity(0.85),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFD4AF37).withOpacity(0.5),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'LEVEL $currentLevel / $maxLevel',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFD4AF37),
                                ),
                              ),
                              Text(
                                'TOP: $highestLevel',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    // --- INDIKATOR TIMER UI ---
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: timerColor.withOpacity(0.5), width: 2),
                        boxShadow: timeLeft <= 10 
                          ? [BoxShadow(color: Colors.redAccent.withOpacity(0.4), blurRadius: 8, spreadRadius: 2)]
                          : [],
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.timer_outlined,
                            color: timerColor,
                            size: 20,
                          ),
                          const SizedBox(width: 6),
                          SizedBox(
                            width: 35, // Lebar tetap agar teks tidak goyang-goyang saat angka mengecil
                            child: Text(
                              '${timeLeft}s',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: timerColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // --- INSTRUKSI ---
              Container(
                margin: const EdgeInsets.symmetric(vertical: 15),
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.55),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.symmetric(
                    horizontal: BorderSide(
                      color: const Color(0xFFD4AF37).withOpacity(0.4),
                      width: 2,
                    ),
                  ),
                ),
                child: const Column(
                  children: [
                    Text(
                      "BUAT SEMUA PANDA TIDUR",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
              ),

              // --- GRID GAME ---
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: grid.isEmpty
                        ? const CircularProgressIndicator(
                            color: Color(0xFFD4AF37),
                          )
                        : Container(
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: const Color(0xFF071A12).withOpacity(0.85),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFF185A3D),
                                width: 2,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black54,
                                  blurRadius: 15,
                                  spreadRadius: 5,
                                ),
                              ],
                            ),
                            child: GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: gridSize,
                                    crossAxisSpacing: 5, 
                                    mainAxisSpacing: 5, 
                                    childAspectRatio: 1.0,
                                  ),
                              itemCount: gridSize * gridSize,
                              itemBuilder: (context, index) {
                                int x = index % gridSize;
                                int y = index ~/ gridSize;
                                bool isAwake = grid[index];

                                return GestureDetector(
                                  onTap: () => _tapPanda(x, y),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeInOut,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: isAwake
                                            ? [
                                                const Color(0xFF1E3C2F),
                                                const Color(0xFF112A20),
                                              ] 
                                            : [
                                                const Color(0xFF07150E),
                                                const Color(0xFF030B07),
                                              ], 
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      borderRadius: BorderRadius.circular(15),
                                      border: Border.all(
                                        color: isAwake
                                            ? const Color(0xFFD4AF37)
                                            : const Color(0xFF0D3B27),
                                        width: isAwake ? 2 : 1.5,
                                      ),
                                      boxShadow: isAwake
                                          ? [
                                              BoxShadow(
                                                color: const Color(
                                                  0xFFD4AF37,
                                                ).withOpacity(0.4),
                                                blurRadius: 10,
                                              ),
                                            ]
                                          : [],
                                    ),
                                    child: AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 400,
                                      ),
                                      transitionBuilder:
                                          (
                                            Widget child,
                                            Animation<double> animation,
                                          ) {
                                            return FadeTransition(
                                              opacity: animation,
                                              child: ScaleTransition(
                                                scale: animation,
                                                child: child,
                                              ),
                                            );
                                          },
                                      child: isAwake
                                          ? _buildPandaFace(
                                              isAwake: true,
                                              key: ValueKey('awake_$index'),
                                            )
                                          : _buildPandaFace(
                                              isAwake: false,
                                              key: ValueKey('sleep_$index'),
                                            ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPandaFace({required bool isAwake, required Key key}) {
    String imagePath = isAwake
        ? 'assets/images/sleep_time/panda_wake.png'
        : 'assets/images/sleep_time/panda_sleep.png';
    IconData fallbackIcon = isAwake
        ? Icons.face_rounded
        : Icons.nights_stay_rounded;
    Color fallbackColor = isAwake ? const Color(0xFFD4AF37) : Colors.white30;

    return Container(
      key: key,
      padding: const EdgeInsets.all(8.0), 
      child: Image.asset(
        imagePath,
        fit: BoxFit.contain, 
        errorBuilder: (context, error, stackTrace) {
          return Icon(fallbackIcon, size: 40, color: fallbackColor);
        },
      ),
    );
  }
}
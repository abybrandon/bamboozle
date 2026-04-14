import 'dart:math';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';

enum GamePhase { preparing, memorizing, playing }

class MemoryGamePage extends StatefulWidget {
  const MemoryGamePage({super.key});

  @override
  State<MemoryGamePage> createState() => _MemoryGamePageState();
}

class _MemoryGamePageState extends State<MemoryGamePage> {
  int currentLevel = 1;
  int highestLevel = 1;
  // --- MAX LEVEL DIUBAH MENJADI 50 ---
  final int maxLevel = 50;
  int lives = 3;
  int countdown = 0;
  Timer? _timer;

  // --- TAMBAHAN VARIABEL AUDIO ---
  bool isAudioOn = true;
  late AudioPlayer bgmPlayer;
  late AudioPlayer sfxPlayer;

  final List<String> availableImages = [
    'assets/images/memory_grid/batu.png',
    'assets/images/memory_grid/daun_bambu.png',
    'assets/images/memory_grid/jejak_kaki.png',
    'assets/images/memory_grid/koin.png',
    'assets/images/memory_grid/lampion.png',
    'assets/images/memory_grid/rebung.png',
    'assets/images/memory_grid/teko.png',
    'assets/images/memory_grid/teratai.png',
  ];

  List<String> targetPattern = [];
  List<String?> playerPattern = [];

  GamePhase currentPhase = GamePhase.preparing;

  @override
  void initState() {
    super.initState();
    bgmPlayer = AudioPlayer();
    sfxPlayer = AudioPlayer();
    _initDataAndAudio();
  }

  // --- LOGIKA MENGECEK SETTING AUDIO DAN TOP LEVEL ---
  Future<void> _initDataAndAudio() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      highestLevel = prefs.getInt('top_level_1') ?? 1;
      isAudioOn = prefs.getBool('is_audio_on') ?? true;
    });

    if (isAudioOn) {
      bgmPlayer.setReleaseMode(ReleaseMode.loop);
      bgmPlayer.play(AssetSource('sounds/bgm.mp3'), volume: 0.3);
    }

    _startLevel();
  }

  @override
  void dispose() {
    _timer?.cancel();
    bgmPlayer.dispose();
    sfxPlayer.dispose();
    super.dispose();
  }

  Future<void> _playSound(String fileName) async {
    if (isAudioOn) {
      try {
        await sfxPlayer.play(AssetSource('sounds/$fileName'));
      } catch (e) {
        debugPrint("Error playing sound: $e");
      }
    }
  }

  // --- SKALA TINGKAT KESULITAN UNTUK 50 LEVEL ---
  int _getGridCount() {
    if (currentLevel <= 5) return 4; // Level 1-5: 4 kotak
    if (currentLevel <= 10) return 6; // Level 6-10: 6 kotak
    if (currentLevel <= 20) return 9; // Level 11-20: 9 kotak
    if (currentLevel <= 30) return 12; // Level 21-30: 12 kotak
    if (currentLevel <= 40) return 16; // Level 31-40: 16 kotak
    if (currentLevel <= 45) return 20; // Level 41-45: 20 kotak
    return 24; // Level 46-50: 24 kotak (Maximal)
  }

  int _getCrossAxisCount() {
    int count = _getGridCount();
    if (count == 4) return 2;
    if (count == 6) return 3;
    if (count == 9) return 3;
    if (count == 12) return 4;
    if (count == 16) return 4;
    if (count == 20) return 4;
    return 4; // Untuk 24 kotak, 4 kolom x 6 baris
  }

  void _startLevel() {
    _timer?.cancel();

    int count = _getGridCount();

    if (targetPattern.length != count) {
      targetPattern.clear();
      for (int i = 0; i < count; i++) {
        targetPattern.add(
          availableImages[Random().nextInt(availableImages.length)],
        );
      }
    }

    playerPattern = List.filled(count, null);

    setState(() {
      currentPhase = GamePhase.preparing;
      countdown = 0;
    });

    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;

      setState(() {
        currentPhase = GamePhase.memorizing;
        // Waktu dihitung berdasarkan jumlah kotak agar fair (Makin banyak kotak, makin lama hafalinnya)
        countdown = max(3, (count ~/ 2));
      });

      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        setState(() {
          if (countdown > 1) {
            countdown--;
          } else {
            countdown = 0;
            currentPhase = GamePhase.playing;
            timer.cancel();
          }
        });
      });
    });
  }

  Future<void> _saveHighestLevel() async {
    if (currentLevel > highestLevel) {
      final prefs = await SharedPreferences.getInstance();
      setState(() {
        highestLevel = currentLevel;
      });
      await prefs.setInt('top_level_1', highestLevel);
    }
  }

  void _checkWinCondition() {
    if (playerPattern.contains(null)) return;

    bool isWin = true;
    for (int i = 0; i < targetPattern.length; i++) {
      if (targetPattern[i] != playerPattern[i]) {
        isWin = false;
        break;
      }
    }

    Future.delayed(const Duration(milliseconds: 400), () {
      if (isWin) {
        _playSound('correct.mp3');
        _saveHighestLevel();

        if (currentLevel < maxLevel) {
          _showDialog(
            "Luar Biasa! ✨",
            "Urutan berhasil dipecahkan!",
            isWin: true,
          );
        } else {
          // --- PESAN KEMENANGAN LEVEL 50 ---
          _showDialog(
            "Master Panda! 🏆",
            "Selamat! Level 50 berhasil ditaklukkan!",
            isWin: true,
          );
        }
      } else {
        setState(() {
          lives--;
        });

        if (lives > 0) {
          _playSound('wrong.mp3');
          _showDialog(
            "Urutan Keliru",
            "Sisa energi: $lives\nFokus dan coba ingat kembali.",
            isWin: false,
            isGameOver: false,
          );
        } else {
          _playSound('gameover.mp3');
          _showDialog(
            "Permainan Selesai",
            "Energi habis. Memulai ulang dari Level 1.",
            isWin: false,
            isGameOver: true,
          );
        }
      }
    });
  }

  void _showDialog(
    String title,
    String content, {
    required bool isWin,
    bool isGameOver = false,
  }) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF112A20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFD4AF37), width: 1.5),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isWin ? const Color(0xFFD4AF37) : Colors.redAccent,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
          ),
        ),
        content: Text(
          content,
          style: const TextStyle(fontSize: 16, color: Colors.white70),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: isWin
                  ? const Color(0xFFD4AF37)
                  : Colors.redAccent,
              foregroundColor: Colors.black87,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 5,
            ),
            onPressed: () {
              _playSound('tap.mp3');
              Navigator.pop(context);
              if (isWin) {
                if (currentLevel < maxLevel) {
                  setState(() {
                    currentLevel++;
                    lives = 3;
                    targetPattern.clear();
                  });
                } else {
                  // Tamat level 50, bisa direset atau biarkan saja
                  setState(() {
                    currentLevel = 1;
                    lives = 3;
                    targetPattern.clear();
                  });
                }
                _startLevel();
              } else {
                if (isGameOver) {
                  setState(() {
                    currentLevel = 1;
                    lives = 3;
                    targetPattern.clear();
                  });
                  _startLevel();
                } else {
                  setState(() {
                    playerPattern = List.filled(_getGridCount(), null);
                  });
                  _startLevel();
                }
              }
            },
            child: Text(
              isWin ? "Lanjut" : (isGameOver ? "Coba Lagi" : "Susun Ulang"),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  String get _headerText {
    switch (currentPhase) {
      case GamePhase.preparing:
        return "MENGINISIASI...";
      case GamePhase.memorizing:
        return "HAFALKAN URUTAN";
      case GamePhase.playing:
        return "SUSUN KEMBALI";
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
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 15,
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
                              // --- TAMPILAN LEVEL X / 50 ---
                              Text(
                                'LEVEL $currentLevel / $maxLevel',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFD4AF37),
                                  letterSpacing: 1.5,
                                ),
                              ),
                              Text(
                                'TOP: $highestLevel',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.white70,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: List.generate(3, (index) {
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 300),
                            child: Icon(
                              index < lives
                                  ? Icons.diamond_rounded
                                  : Icons.diamond_outlined,
                              key: ValueKey(index < lives),
                              color: index < lives
                                  ? Colors.cyanAccent
                                  : Colors.grey.withOpacity(0.8),
                              size: 24,
                            ),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 10),

              Container(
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
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    _headerText,
                    key: ValueKey(_headerText),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ),

              SizedBox(
                height: 70,
                child: Center(
                  child: currentPhase == GamePhase.memorizing
                      ? AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          transitionBuilder: (child, animation) =>
                              ScaleTransition(scale: animation, child: child),
                          child: Text(
                            '$countdown',
                            key: ValueKey<int>(countdown),
                            style: const TextStyle(
                              fontSize: 50,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFD4AF37),
                              shadows: [
                                Shadow(
                                  color: Colors.black87,
                                  blurRadius: 15,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),

              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Center(
                    child: Container(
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
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: _getCrossAxisCount(),
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: _getGridCount(),
                        itemBuilder: (context, index) {
                          return AnimatedSwitcher(
                            duration: const Duration(milliseconds: 400),
                            transitionBuilder: (child, animation) =>
                                RotationTransition(
                                  turns: Tween<double>(
                                    begin: 0.5,
                                    end: 1.0,
                                  ).animate(animation),
                                  child: ScaleTransition(
                                    scale: animation,
                                    child: child,
                                  ),
                                ),
                            child: _buildGridContent(index),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),

              if (currentPhase == GamePhase.playing) ...[
                Container(
                  padding: const EdgeInsets.only(
                    top: 25,
                    bottom: 35,
                    left: 20,
                    right: 20,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A2217).withOpacity(0.1),
                    border: Border(
                      top: BorderSide(
                        color: const Color(0xFFD4AF37).withOpacity(0.2),
                        width: 2,
                      ),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        "DRAG & DROP UNTUK MENYUSUN",
                        style: TextStyle(
                          color: Color(0xFFD4AF37),
                          fontWeight: FontWeight.w600,
                          letterSpacing: 2,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 15,
                        runSpacing: 15,
                        alignment: WrapAlignment.center,
                        children: availableImages.map((imagePath) {
                          return Draggable<String>(
                            data: imagePath,
                            onDragStarted: () => _playSound('tap.mp3'),
                            feedback: Material(
                              color: Colors.transparent,
                              child: _buildPremiumCard(
                                imagePath,
                                isGlowing: true,
                                size: 65,
                              ),
                            ),
                            childWhenDragging: Opacity(
                              opacity: 0.2,
                              child: _buildPremiumCard(imagePath, size: 60),
                            ),
                            child: _buildPremiumCard(imagePath, size: 60),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                const SizedBox(height: 200),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGridContent(int index) {
    if (currentPhase == GamePhase.preparing) {
      return _buildPremiumCard(
        '',
        isFacedown: true,
        key: ValueKey('prep_$index'),
      );
    } else if (currentPhase == GamePhase.memorizing) {
      return _buildPremiumCard(
        targetPattern[index],
        isGlowing: true,
        key: ValueKey('mem_$index'),
      );
    } else {
      return DragTarget<String>(
        key: ValueKey('play_$index'),
        onAccept: (data) {
          _playSound('drop_new.m4a');
          setState(() {
            playerPattern[index] = data;
            _checkWinCondition();
          });
        },
        builder: (context, candidateData, rejectedData) {
          return GestureDetector(
            onTap: () {
              if (playerPattern[index] != null) {
                _playSound('tap.mp3');
                setState(() => playerPattern[index] = null);
              }
            },
            child: playerPattern[index] != null
                ? _buildPremiumCard(playerPattern[index]!, isGlowing: true)
                : Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF185A3D),
                        width: 2,
                        style: BorderStyle.solid,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.add,
                        color: Colors.white.withOpacity(0.1),
                      ),
                    ),
                  ),
          );
        },
      );
    }
  }

  Widget _buildPremiumCard(
    String imagePath, {
    bool isGlowing = false,
    bool isFacedown = false,
    double size = double.infinity,
    Key? key,
  }) {
    return Container(
      key: key,
      width: size == double.infinity ? null : size,
      height: size == double.infinity ? null : size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isFacedown
              ? [const Color(0xFF112A20), const Color(0xFF0B1B15)]
              : [const Color(0xFF1E3C2F), const Color(0xFF112A20)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isFacedown
              ? const Color(0xFF185A3D)
              : const Color(0xFFD4AF37).withOpacity(0.8),
          width: isFacedown ? 1.5 : 2,
        ),
        boxShadow: isGlowing
            ? [
                BoxShadow(
                  color: const Color(0xFFD4AF37).withOpacity(0.3),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ]
            : const [
                BoxShadow(
                  color: Colors.black54,
                  blurRadius: 4,
                  offset: Offset(2, 4),
                ),
              ],
      ),
      child: Center(
        child: isFacedown
            ? const Icon(
                Icons.fingerprint_rounded,
                size: 32,
                color: Color(0xFF185A3D),
              )
            : Padding(
                padding: const EdgeInsets.all(6.0),
                child: Image.asset(imagePath, fit: BoxFit.contain),
              ),
      ),
    );
  }
}

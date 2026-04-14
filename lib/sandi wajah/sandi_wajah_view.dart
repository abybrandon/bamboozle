import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';

// --- MODEL DATA ---
class GuessRecord {
  final List<String> faces;
  final int exactMatches; // Posisi Benar & Wajah Benar (Pin Emas)
  final int partialMatches; // Wajah Benar tapi Posisi Salah (Pin Putih)

  GuessRecord({
    required this.faces,
    required this.exactMatches,
    required this.partialMatches,
  });
}

class PandaCodePage extends StatefulWidget {
  const PandaCodePage({super.key});

  @override
  State<PandaCodePage> createState() => _PandaCodePageState();
}

class _PandaCodePageState extends State<PandaCodePage> {
  // --- KONFIGURASI LEVEL ---
  int currentLevel = 1;
  int highestLevel = 1;
  // --- UBAH MAX LEVEL JADI 50 ---
  final int maxLevel = 50;

  // --- AUDIO ---
  bool isAudioOn = true;
  late AudioPlayer bgmPlayer;
  late AudioPlayer sfxPlayer;

  // --- STATE GAME ---
  List<String> allFaces = ['happy', 'sad', 'sleep', 'shock', 'angry', 'cool', 'love'];
  List<String> activeFaces = []; 
  List<String> secretCode = [];
  
  List<GuessRecord> guessHistory = [];
  List<String> currentGuess = [];
  
  int codeLength = 4;
  int maxAttempts = 8;
  bool isGameOver = false;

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
      highestLevel = prefs.getInt('top_level_3') ?? 1; // Key ID 3 untuk Sandi Wajah
      isAudioOn = prefs.getBool('is_audio_on') ?? true;
    });

    if (isAudioOn) {
      bgmPlayer.setReleaseMode(ReleaseMode.loop);
      bgmPlayer.play(AssetSource('sounds/bgm_sandi_wajah.mp3'), volume: 0.3);
    }
    _generateLevel();
  }

  @override
  void dispose() {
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

  // --- SISTEM SCALING DIFFICULTY LEVEL 1 - 50 ---
  void _setDifficulty() {
    if (currentLevel <= 10) {
      codeLength = 4;
      activeFaces = allFaces.sublist(0, 5); // 5 Wajah
      maxAttempts = 8;
    } else if (currentLevel <= 20) {
      codeLength = 4;
      activeFaces = allFaces.sublist(0, 6); // 6 Wajah
      maxAttempts = 8;
    } else if (currentLevel <= 30) {
      codeLength = 4;
      activeFaces = allFaces;               // 7 Wajah Full
      maxAttempts = 8;                      
    } else if (currentLevel <= 40) {
      codeLength = 5;                       // 5 Slot Wajah!
      activeFaces = allFaces.sublist(0, 6); // 6 Wajah
      maxAttempts = 9;                      // Diberi extra 1 tebakan karena slot nambah
    } else {
      codeLength = 5;                       // 5 Slot Wajah!
      activeFaces = allFaces;               // 7 Wajah Full (Tingkat Dewa)
      maxAttempts = 9;                    
    }
  }

  void _generateLevel() {
    _setDifficulty();
    final random = Random();
    secretCode.clear();
    guessHistory.clear();
    currentGuess.clear();
    isGameOver = false;

    // Generate kode rahasia (Boleh ada wajah yang sama/duplikat)
    for (int i = 0; i < codeLength; i++) {
      secretCode.add(activeFaces[random.nextInt(activeFaces.length)]);
    }

    setState(() {});
  }

  // --- INTERAKSI INPUT ---
  void _addFaceToGuess(String face) {
    if (isGameOver || currentGuess.length >= codeLength) return;
    _playSound('tap.mp3');
    setState(() {
      currentGuess.add(face);
    });
  }

  void _removeFaceFromGuess(int index) {
    if (isGameOver) return;
    _playSound('tap.mp3');
    setState(() {
      currentGuess.removeAt(index);
    });
  }

  void _removeLastFace() {
    if (isGameOver || currentGuess.isEmpty) return;
    _playSound('tap.mp3');
    setState(() {
      currentGuess.removeLast();
    });
  }

  // --- ALGORITMA DEDUKSI MASTERMIND ---
  void _submitGuess() {
    if (currentGuess.length < codeLength || isGameOver) return;

    int exact = 0;
    int partial = 0;

    List<bool> secretUsed = List.filled(codeLength, false);
    List<bool> guessUsed = List.filled(codeLength, false);

    for (int i = 0; i < codeLength; i++) {
      if (currentGuess[i] == secretCode[i]) {
        exact++;
        secretUsed[i] = true;
        guessUsed[i] = true;
      }
    }

    for (int i = 0; i < codeLength; i++) {
      if (!guessUsed[i]) {
        for (int j = 0; j < codeLength; j++) {
          if (!secretUsed[j] && currentGuess[i] == secretCode[j]) {
            partial++;
            secretUsed[j] = true;
            break; 
          }
        }
      }
    }

    setState(() {
      guessHistory.add(
        GuessRecord(
          faces: List.from(currentGuess),
          exactMatches: exact,
          partialMatches: partial,
        ),
      );
      currentGuess.clear();
    });

    if (exact == codeLength) {
      _handleWin();
    } else if (guessHistory.length >= maxAttempts) {
      _handleLose();
    } else {
      _playSound('wrong.mp3'); 
    }
  }

  Future<void> _handleWin() async {
    isGameOver = true;
    _playSound('correct.mp3');
    
    if (currentLevel > highestLevel) {
      final prefs = await SharedPreferences.getInstance();
      highestLevel = currentLevel;
      await prefs.setInt('top_level_3', highestLevel);
    }

    if (currentLevel >= maxLevel) {
      _showLevel50Popup();
    } else {
      _showResultDialog(
        title: 'Kode Terpecahkan! 🕵️‍♂️',
        message: 'Kamu berhasil menebak sandi wajah Panda!',
        isWin: true,
      );
    }
  }

  void _handleLose() {
    isGameOver = true;
    _playSound('wrong.mp3'); 
    _showResultDialog(
      title: 'Akses Ditolak! ❌',
      message: 'Kesempatan habis. Panda menolak membuka pintunya.',
      isWin: false,
    );
  }

  // --- CUSTOM POPUP LEVEL 50 ---
  void _showLevel50Popup() {
    Future.delayed(const Duration(milliseconds: 500), () {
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
                  Icons.vpn_key_rounded,
                  color: Color(0xFFD4AF37),
                  size: 80,
                ),
                const SizedBox(height: 20),
                const Text(
                  'MASTER SANDI! 🏆',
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
                  'Luar Biasa!\nKamu telah memecahkan semua kode rahasia hingga 50 level.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 16, height: 1.5),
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
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  void _showResultDialog({required String title, required String message, required bool isWin}) {
    Future.delayed(const Duration(milliseconds: 500), () {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          backgroundColor: const Color(0xFF112A20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: isWin ? const Color(0xFFD4AF37) : Colors.redAccent),
          ),
          title: Text(
            title,
            style: TextStyle(
              color: isWin ? const Color(0xFFD4AF37) : Colors.redAccent,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(message, style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 15),
              if (!isWin) ...[
                const Text('Jawaban yang benar:', style: TextStyle(color: Colors.white, fontSize: 12)),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: secretCode.map((f) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: SizedBox(width: 30, height: 30, child: _buildFaceImage(f)),
                  )).toList(),
                ),
              ]
            ],
          ),
          actions: [
            if (!isWin)
              TextButton(
                onPressed: () {
                  _playSound('tap.mp3');
                  Navigator.pop(context);
                  _generateLevel(); 
                },
                child: const Text('Coba Lagi', style: TextStyle(color: Colors.white70)),
              ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isWin ? const Color(0xFFD4AF37) : Colors.redAccent,
                foregroundColor: Colors.black,
              ),
              onPressed: () {
                _playSound('tap.mp3');
                Navigator.pop(context);
                setState(() {
                  if (isWin && currentLevel < maxLevel) currentLevel++;
                  _generateLevel();
                });
              },
              child: Text(isWin ? 'Lanjut Level' : 'Mulai Baru'),
            ),
          ],
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B2B1E),
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(image: AssetImage('assets/images/bg.png'), fit: BoxFit.cover),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // --- HEADER ---
              _buildHeader(),

              // --- HISTORY TEBAKAN (Papan Utama) ---
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF071A12).withOpacity(0.85),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF185A3D), width: 2),
                    boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 10)],
                  ),
                  child: ListView.builder(
                    itemCount: maxAttempts,
                    itemBuilder: (context, index) {
                      int reverseIndex = maxAttempts - 1 - index;
                      bool hasGuessed = reverseIndex < guessHistory.length;
                      bool isCurrentTurn = reverseIndex == guessHistory.length && !isGameOver;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                        decoration: BoxDecoration(
                          color: isCurrentTurn ? const Color(0xFF185A3D).withOpacity(0.4) : const Color(0xFF112A20),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isCurrentTurn ? const Color(0xFFD4AF37) : const Color(0xFF185A3D).withOpacity(0.5),
                          ),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 25,
                              child: Text(
                                '${reverseIndex + 1}',
                                style: const TextStyle(color: Colors.white54, fontWeight: FontWeight.bold),
                              ),
                            ),
                            Expanded(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                children: List.generate(codeLength, (slotIndex) {
                                  if (hasGuessed) {
                                    return SizedBox(
                                      width: 35, height: 35,
                                      child: _buildFaceImage(guessHistory[reverseIndex].faces[slotIndex]),
                                    );
                                  } else {
                                    return Container(
                                      width: 35, height: 35,
                                      decoration: BoxDecoration(
                                        color: Colors.black38,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: Colors.white24),
                                      ),
                                    );
                                  }
                                }),
                              ),
                            ),
                            const SizedBox(width: 10),
                            _buildFeedbackPegs(hasGuessed ? guessHistory[reverseIndex] : null),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),

              // --- AREA INPUT (TEBAKAN SAAT INI) ---
              Container(
                padding: const EdgeInsets.fromLTRB(20, 15, 20, 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF071A12),
                  border: Border(top: BorderSide(color: const Color(0xFFD4AF37).withOpacity(0.5), width: 2)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 60,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF112A20),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: const Color(0xFFD4AF37)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: List.generate(codeLength, (index) {
                                bool hasFace = index < currentGuess.length;
                                return GestureDetector(
                                  onTap: () => _removeFaceFromGuess(index),
                                  child: hasFace
                                      ? SizedBox(width: 40, height: 40, child: _buildFaceImage(currentGuess[index]))
                                      : Container(
                                          width: 40, height: 40,
                                          decoration: BoxDecoration(
                                            color: Colors.black45,
                                            shape: BoxShape.circle,
                                            border: Border.all(color: Colors.white24, style: BorderStyle.solid),
                                          ),
                                          child: const Icon(Icons.add, color: Colors.white24, size: 20),
                                        ),
                                );
                              }),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          children: [
                            GestureDetector(
                              onTap: _removeLastFace,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(color: Colors.red.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                                child: const Icon(Icons.backspace_rounded, color: Colors.redAccent, size: 18),
                              ),
                            ),
                            const SizedBox(height: 6),
                            GestureDetector(
                              onTap: currentGuess.length == codeLength ? _submitGuess : null,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: currentGuess.length == codeLength ? const Color(0xFFD4AF37) : Colors.grey.withOpacity(0.3),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.check_rounded, color: Colors.black, size: 24),
                              ),
                            ),
                          ],
                        )
                      ],
                    ),
                    const SizedBox(height: 15),
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: activeFaces.map((face) => GestureDetector(
                        onTap: () => _addFaceToGuess(face),
                        child: Container(
                          width: 55, height: 55,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF185A3D),
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFFD4AF37).withOpacity(0.6), width: 2),
                            boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 4, offset: Offset(0, 2))],
                          ),
                          child: _buildFaceImage(face),
                        ),
                      )).toList(),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- WIDGET HELPER ---
  
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_rounded, color: Color(0xFFD4AF37)),
            onPressed: () {
              _playSound('tap.mp3');
              Navigator.pop(context);
            },
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFF112A20).withOpacity(0.85),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFD4AF37).withOpacity(0.5)),
            ),
            child: Row(
              children: [
                const Icon(Icons.lock_outline, color: Color(0xFFD4AF37), size: 18),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('LEVEL $currentLevel / $maxLevel', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFFD4AF37))),
                    Text('TOP: $highestLevel', style: const TextStyle(fontSize: 10, color: Colors.white70)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackPegs(GuessRecord? record) {
    return SizedBox(
      width: 40,
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        alignment: WrapAlignment.center,
        children: List.generate(codeLength, (index) {
          Color pegColor = Colors.black26; 
          if (record != null) {
            if (index < record.exactMatches) {
              pegColor = const Color(0xFFD4AF37); 
            } else if (index < record.exactMatches + record.partialMatches) {
              pegColor = Colors.white; 
            }
          }
          return Container(
            width: 12, height: 12,
            decoration: BoxDecoration(
              color: pegColor,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white24, width: 1),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildFaceImage(String faceType) {
    String emoji;
    switch (faceType) {
      case 'happy': emoji = '😆'; break;
      case 'sad': emoji = '😢'; break;
      case 'sleep': emoji = '😴'; break;
      case 'shock': emoji = '😲'; break;
      case 'angry': emoji = '😡'; break;
      case 'cool': emoji = '😎'; break;
      case 'love': emoji = '😍'; break;
      default: emoji = '🐼';
    }

    return Image.asset(
      'assets/images/faces/$faceType.png',
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return Center(
          child: Text(emoji, style: const TextStyle(fontSize: 24)),
        );
      },
    );
  }
}
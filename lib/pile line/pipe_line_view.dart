import 'dart:math';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';

// --- MODEL DATA UNTUK PIPA ---
class PipeTile {
  final int x, y;
  String type;
  int rotation;
  bool isConnected;

  PipeTile({
    required this.x,
    required this.y,
    required this.type,
    this.rotation = 0,
    this.isConnected = false,
  });

  List<bool> get ports {
    List<bool> p = [false, false, false, false];
    if (type == 'cross') return [true, true, true, true];
    if (type == 'empty') return [false, false, false, false];

    if (type == 'straight') p = [true, false, true, false];
    if (type == 'corner') p = [false, true, true, false];
    if (type == 'start') p = [false, true, false, false];
    if (type == 'end') p = [false, false, false, true];

    List<bool> rotated = List.filled(4, false);
    for (int i = 0; i < 4; i++) {
      rotated[(i + rotation) % 4] = p[i];
    }
    return rotated;
  }
}

class BambooPathPage extends StatefulWidget {
  const BambooPathPage({super.key});

  @override
  State<BambooPathPage> createState() => _BambooPathPageState();
}

class _BambooPathPageState extends State<BambooPathPage> {
  int currentLevel = 1;
  int highestLevel = 1;
  final int maxLevel = 50;

  bool isAudioOn = true;
  late AudioPlayer bgmPlayer;
  late AudioPlayer sfxPlayer;

  List<List<PipeTile>> grid = [];
  int cols = 4;
  int rows = 4;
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
      highestLevel = prefs.getInt('top_level_2') ?? 1;
      isAudioOn = prefs.getBool('is_audio_on') ?? true;
    });

    if (isAudioOn) {
      bgmPlayer.setReleaseMode(ReleaseMode.loop);
      bgmPlayer.play(AssetSource('sounds/bgm_jalur.mp3'), volume: 0.3);
    }

    _generateLevel();
  }

  @override
  void dispose() {
    _levelTimer?.cancel(); // Pastikan timer dimatikan saat keluar halaman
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

  void _setDifficulty() {
    if (currentLevel <= 5) {
      cols = 4;
      rows = 5;
    } else if (currentLevel <= 10) {
      cols = 4;
      rows = 6;
    } else if (currentLevel <= 20) {
      cols = 5;
      rows = 7;
    } else if (currentLevel <= 30) {
      cols = 5;
      rows = 8;
    } else if (currentLevel <= 40) {
      cols = 6;
      rows = 9;
    } else {
      cols = 6;
      rows = 10;
    }
  }

  // --- LOGIKA WAKTU (TIMER) ---
  void _startTimer() {
    _levelTimer?.cancel(); // Reset timer lama

    // Hitung waktu: Waktu dasar dari jumlah kotak dikurangi level agar makin sulit
    // Tapi diberi batas minimal (max) agar tidak pernah di bawah 15 detik
    int baseTime = 30 + (cols * rows); // Grid gede waktunya nambah dikit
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

  void _generateLevel() {
    _setDifficulty();
    final random = Random();

    grid = List.generate(
      rows,
      (y) => List.generate(cols, (x) => PipeTile(x: x, y: y, type: 'empty')),
    );

    int startY = random.nextInt(rows);
    int endY = random.nextInt(rows);

    grid[startY][0] = PipeTile(x: 0, y: startY, type: 'start', rotation: 0);
    grid[endY][cols - 1] = PipeTile(
      x: cols - 1,
      y: endY,
      type: 'end',
      rotation: 0,
    );

    List<List<int>> pathSequence = [];
    pathSequence.add([0, startY]);
    pathSequence.add([1, startY]);

    int cx = 1, cy = startY;

    while (cx != cols - 2 || cy != endY) {
      List<List<int>> possibleMoves = [];
      if (cx < cols - 2) possibleMoves.add([cx + 1, cy]);
      if (cy < endY) possibleMoves.add([cx, cy + 1]);
      if (cy > endY) possibleMoves.add([cx, cy - 1]);

      if (possibleMoves.isEmpty) break;

      var move = possibleMoves[random.nextInt(possibleMoves.length)];
      cx = move[0];
      cy = move[1];
      pathSequence.add([cx, cy]);
    }

    pathSequence.add([cols - 1, endY]);

    for (int i = 1; i < pathSequence.length - 1; i++) {
      int prevX = pathSequence[i - 1][0];
      int prevY = pathSequence[i - 1][1];
      int currX = pathSequence[i][0];
      int currY = pathSequence[i][1];
      int nextX = pathSequence[i + 1][0];
      int nextY = pathSequence[i + 1][1];

      bool isStraightX = (prevX == currX && currX == nextX);
      bool isStraightY = (prevY == currY && currY == nextY);

      if (isStraightX || isStraightY) {
        grid[currY][currX].type = 'straight';
      } else {
        grid[currY][currX].type = 'corner';
      }
    }

    for (int y = 0; y < rows; y++) {
      for (int x = 0; x < cols; x++) {
        if (grid[y][x].type == 'empty') {
          int rand = random.nextInt(100);
          if (rand < 45) {
            grid[y][x].type = 'straight';
          } else if (rand < 90) {
            grid[y][x].type = 'corner';
          } else if (rand < 95) {
            grid[y][x].type = 'empty';
          } else {
            grid[y][x].type = 'cross';
          }
        }

        if (grid[y][x].type != 'start' && grid[y][x].type != 'end') {
          grid[y][x].rotation = random.nextInt(4);
        }
      }
    }

    // Mulai Timer saat level selesai di generate
    _startTimer();

    if (mounted) {
      setState(() {
        _evaluateConnections();
      });
    } else {
      _evaluateConnections();
    }
  }

  void _rotatePipe(int x, int y) {
    if (grid[y][x].type == 'start' ||
        grid[y][x].type == 'end' ||
        grid[y][x].type == 'empty' ||
        isChecking) // Cegah tap kalau waktu habis/sedang cek
      return;

    _playSound('tap.mp3');
    setState(() {
      grid[y][x].rotation = (grid[y][x].rotation + 1) % 4;
      _evaluateConnections();
    });
  }

  void _evaluateConnections() {
    for (var row in grid) {
      for (var tile in row) {
        tile.isConnected = false;
      }
    }

    PipeTile? startTile;
    for (int y = 0; y < rows; y++) {
      if (grid[y][0].type == 'start') {
        startTile = grid[y][0];
        break;
      }
    }

    if (startTile == null) return;

    Set<String> visited = {};
    List<PipeTile> stack = [startTile];
    bool hasWon = false;

    while (stack.isNotEmpty) {
      PipeTile current = stack.removeLast();
      current.isConnected = true;
      visited.add('${current.x},${current.y}');

      if (current.type == 'end') {
        hasWon = true;
        break;
      }

      List<int> dx = [0, 1, 0, -1];
      List<int> dy = [-1, 0, 1, 0];
      List<int> oppositePort = [2, 3, 0, 1];

      for (int i = 0; i < 4; i++) {
        if (current.ports[i]) {
          int nx = current.x + dx[i];
          int ny = current.y + dy[i];

          if (nx >= 0 && nx < cols && ny >= 0 && ny < rows) {
            PipeTile neighbor = grid[ny][nx];

            if (!visited.contains('$nx,$ny') &&
                neighbor.ports[oppositePort[i]]) {
              stack.add(neighbor);
            }
          }
        }
      }
    }

    if (hasWon && !isChecking) {
      isChecking = true;
      _triggerWin();
    }
  }

  // --- FUNGSI GAME OVER (WAKTU HABIS) ---
  void _triggerGameOver() {
    _playSound('gameover.mp3'); // Pastikan kamu punya file gameover.mp3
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
          'Panda keburu kelaparan. Fokus dan jadilah lebih cepat!',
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
                _generateLevel();
              });
            },
            child: const Text(
              'Coba Lagi',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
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
      await prefs.setInt('top_level_2', highestLevel);
    }

    Future.delayed(const Duration(milliseconds: 500), () {
      if (currentLevel >= maxLevel) {
        // --- CUSTOM POP-UP FOR LEVEL 50 COMPLETION ---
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
                    Icons.emoji_events_rounded,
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
                    'Luar Biasa!\nKamu telah menaklukkan seluruh 50 level Jalur Bambu.',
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
                          letterSpacing: 1,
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
        // --- STANDARD LEVEL COMPLETION POP-UP ---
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
              'Jalur Terhubung! ✨',
              style: TextStyle(
                color: Color(0xFFD4AF37),
                fontWeight: FontWeight.bold,
              ),
            ),
            content: const Text(
              'Panda berhasil menemukan makanannya!',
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
    // Penentuan warna indikator waktu
    Color timerColor = timeLeft <= 10
        ? Colors.redAccent
        : const Color(0xFFD4AF37);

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
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: timerColor.withOpacity(0.5),
                          width: 2,
                        ),
                        boxShadow: timeLeft <= 10
                            ? [
                                BoxShadow(
                                  color: Colors.redAccent.withOpacity(0.4),
                                  blurRadius: 8,
                                  spreadRadius: 2,
                                ),
                              ]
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
                            width:
                                35, // Biar lebarnya tetap dan teks nggak goyang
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
                  vertical: 10,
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
                child: const Text(
                  "SAMBUNGKAN PIPA BAMBU",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 2,
                  ),
                ),
              ),

              // --- GRID GAME ---
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: grid.isEmpty
                        ? const CircularProgressIndicator(
                            color: Color(0xFFD4AF37),
                          )
                        : Container(
                            padding: const EdgeInsets.all(10),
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
                                    crossAxisCount: cols,
                                    crossAxisSpacing: 2,
                                    mainAxisSpacing: 2,
                                  ),
                              itemCount: cols * rows,
                              itemBuilder: (context, index) {
                                int x = index % cols;
                                int y = index ~/ cols;
                                PipeTile tile = grid[y][x];

                                return GestureDetector(
                                  onTap: () => _rotatePipe(x, y),
                                  child: AnimatedRotation(
                                    turns: tile.rotation / 4.0,
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeOutBack,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: tile.type == 'empty'
                                            ? Colors.transparent
                                            : const Color(0xFF112A20),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: tile.isConnected
                                              ? const Color(0xFFD4AF37)
                                              : const Color(0xFF185A3D),
                                          width: tile.isConnected ? 2 : 1,
                                        ),
                                        boxShadow: tile.isConnected
                                            ? [
                                                BoxShadow(
                                                  color: const Color(
                                                    0xFFD4AF37,
                                                  ).withOpacity(0.4),
                                                  blurRadius: 8,
                                                ),
                                              ]
                                            : null,
                                      ),
                                      child: _buildPipeImage(
                                        tile.type,
                                        tile.isConnected,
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
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPipeImage(String type, bool isConnected) {
    if (type == 'empty') return const SizedBox.shrink();

    Color? colorFilter = isConnected ? const Color(0xFFD4AF37) : null;
    BlendMode? blendMode = isConnected ? BlendMode.modulate : null;

    String imagePath;
    switch (type) {
      case 'start':
        imagePath = 'assets/images/bamboo_pipe/start.png';
        break;
      case 'end':
        imagePath = 'assets/images/bamboo_pipe/end.png';
        break;
      case 'straight':
        imagePath = 'assets/images/bamboo_pipe/straight.png';
        break;
      case 'corner':
        imagePath = 'assets/images/bamboo_pipe/corner.png';
        break;
      case 'cross':
        imagePath = 'assets/images/bamboo_pipe/cross.png';
        break;
      default:
        return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.all(2.0),
      child: Image.asset(
        imagePath,
        color: colorFilter,
        colorBlendMode: blendMode,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return Center(
            child: Text(
              type.substring(0, 1).toUpperCase(),
              style: TextStyle(
                color: isConnected ? const Color(0xFFD4AF37) : Colors.white54,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        },
      ),
    );
  }
}

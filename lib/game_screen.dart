import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import 'constants.dart';
import 'game_map.dart';
import 'game_painter.dart';
import 'score_display.dart';
import 'win_dialog.dart';
import 'ghost.dart';
import 'position.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  // ── Estado lógico ──────────────────────────────────────────────────────────
  Position pacmanPos   = const Position(1, 1);
  Position _prevPacman = const Position(1, 1);
  int score = 0;
  String direction     = 'right';
  String nextDirection = 'right';
  bool gameRunning     = false;
  List<Ghost> ghosts   = [];

  // ── Loop 60fps ─────────────────────────────────────────────────────────────
  late Ticker _ticker;
  Duration _lastPacmanTime = Duration.zero;
  Duration _lastGhostTime  = Duration.zero;
  double _interpT = 0.0;

  static const int _pacmanTickMs = 180;
  static const int _ghostTickMs  = _pacmanTickMs * kGhostMoveEvery;

  bool _dialogShown = false;

  // Para detección de swipe
  Offset? _swipeStart;

  @override
  void initState() {
    super.initState();
    _initGame();
    _ticker = createTicker(_onTick);
  }

  void _initGame() {
    GameMap.resetMap();
    _initGhosts();
  }

  void _initGhosts() {
    ghosts = [
      Ghost(x: kGhostSpawnX - 1, y: kGhostSpawnY, color: kGhostRed,    name: 'Blinky'),
      Ghost(x: kGhostSpawnX,     y: kGhostSpawnY, color: kGhostPink,   name: 'Pinky'),
      Ghost(x: kGhostSpawnX + 1, y: kGhostSpawnY, color: kGhostCyan,   name: 'Inky'),
      Ghost(x: kGhostSpawnX,     y: kGhostSpawnY, color: kGhostOrange, name: 'Clyde'),
    ];
  }

  // ── Ticker 60fps ───────────────────────────────────────────────────────────
  void _onTick(Duration elapsed) {
    if (!gameRunning || !mounted) return;

    bool didPacman = false;

    // Tick lógico Pac-Man
    if ((elapsed - _lastPacmanTime).inMilliseconds >= _pacmanTickMs) {
      _lastPacmanTime = elapsed;
      _prevPacman = pacmanPos;
      _runPacmanTick();
      didPacman = true;
    }

    // Tick lógico fantasmas (más lento)
    if ((elapsed - _lastGhostTime).inMilliseconds >= _ghostTickMs) {
      _lastGhostTime = elapsed;
      _moveGhosts();
    }

    // Colisiones siempre, tanto en tick de pacman como de fantasmas
    if (didPacman || (elapsed - _lastGhostTime).inMilliseconds < 16) {
      _checkCollisions();
    }

    // Interpolación suave
    final msSince = (elapsed - _lastPacmanTime).inMilliseconds;
    _interpT = (msSince / _pacmanTickMs).clamp(0.0, 1.0);

    setState(() {});
  }

  // ── Lógica Pac-Man ─────────────────────────────────────────────────────────
  void _runPacmanTick() {
    // Intentar dirección deseada primero
    final want = pacmanPos.move(nextDirection);
    if (_canPacmanMoveTo(want)) {
      direction = nextDirection;
      pacmanPos = want;
    } else {
      // Continuar dirección actual
      final curr = pacmanPos.move(direction);
      if (_canPacmanMoveTo(curr)) {
        pacmanPos = curr;
      }
    }

    // Comer puntos
    final cell = GameMap.layout[pacmanPos.y][pacmanPos.x];
    if (cell == 2) {
      GameMap.layout[pacmanPos.y][pacmanPos.x] = 0;
      score += kNormalDotPoints;
    } else if (cell == 3) {
      GameMap.layout[pacmanPos.y][pacmanPos.x] = 0;
      score += kPowerDotPoints;
      for (final g in ghosts) g.setFrightened();
    }

    // Victoria
    bool allEaten = true;
    outer:
    for (int y = 0; y < kMapHeight; y++) {
      for (int x = 0; x < kMapWidth; x++) {
        final c = GameMap.layout[y][x];
        if (c == 2 || c == 3) { allEaten = false; break outer; }
      }
    }
    if (allEaten && !_dialogShown) {
      _dialogShown = true;
      pauseGame();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showWinDialog(context, score, resetGame);
      });
    }
  }

  void _moveGhosts() {
    for (final g in ghosts) {
      g.moveOneStep();
      g.updateFrightenedTimer();
    }
  }

  // ── Colisiones: posición exacta + cruce entre ticks ───────────────────────
  void _checkCollisions() {
    if (_dialogShown) return;
    for (final ghost in ghosts) {
      // 1. Misma celda
      final sameCell = pacmanPos == ghost.position;

      // 2. Cruce: Pac-Man fue a donde estaba el fantasma Y el fantasma vino
      //    de donde estaba Pac-Man (se cruzaron entre ticks)
      final swapped = pacmanPos == ghost.prevPosition &&
                      _prevPacman == ghost.position;

      if (sameCell || swapped) {
        if (ghost.state == GhostState.frightened) {
          ghost.reset();
          score += 200;
        } else {
          _dialogShown = true;
          pauseGame();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _showGameOverDialog();
          });
          return;
        }
      }
    }
  }

  // ── Control ────────────────────────────────────────────────────────────────
  void startGame() {
    if (gameRunning) return;
    _dialogShown     = false;
    _lastPacmanTime  = Duration.zero;
    _lastGhostTime   = Duration.zero;
    _ticker.stop();
    _ticker.start();
    setState(() => gameRunning = true);
  }

  void pauseGame() {
    _ticker.stop();
    if (mounted) setState(() => gameRunning = false);
  }

  void resetGame() {
    _ticker.stop();
    if (!mounted) return;
    setState(() {
      pacmanPos     = const Position(1, 1);
      _prevPacman   = const Position(1, 1);
      score         = 0;
      direction     = 'right';
      nextDirection = 'right';
      _interpT      = 0.0;
      _dialogShown  = false;
      GameMap.resetMap();
      _initGhosts();
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  bool _canPacmanMoveTo(Position pos) {
    if (pos.y < 0 || pos.y >= kMapHeight) return false;
    if (pos.x < 0 || pos.x >= kMapWidth)  return false;
    final cell = GameMap.layout[pos.y][pos.x];
    return cell != 1 && cell != 5;
  }

  void _showGameOverDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Game Over', style: TextStyle(color: Colors.red, fontSize: 24)),
        content: Text('Puntuación: $score', style: const TextStyle(color: Colors.white)),
        backgroundColor: Colors.blue[900],
        actions: [
          TextButton(
            onPressed: () { Navigator.of(context).pop(); resetGame(); },
            child: const Text('Reintentar', style: TextStyle(color: Colors.yellow)),
          ),
        ],
      ),
    );
  }

  void changeDirection(String d) {
    nextDirection = d;
    if (!gameRunning) startGame();
  }

  // ── UI ─────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      autofocus: true,
      focusNode: FocusNode()..requestFocus(),
      onKeyEvent: (KeyEvent event) {
        if (event is! KeyDownEvent) return;
        switch (event.logicalKey) {
          case LogicalKeyboardKey.arrowRight: changeDirection('right'); break;
          case LogicalKeyboardKey.arrowLeft:  changeDirection('left');  break;
          case LogicalKeyboardKey.arrowUp:    changeDirection('up');    break;
          case LogicalKeyboardKey.arrowDown:  changeDirection('down');  break;
          case LogicalKeyboardKey.space:      if (!gameRunning) startGame(); break;
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Column(
            children: [
              // ── Score bar ────────────────────────────────────────────────
              ScoreDisplay(score: score, onReset: resetGame),

              // ── Tablero: ocupa todo el espacio restante ──────────────────
              Expanded(
                child: GestureDetector(
                  // Swipe con punto de inicio fijo (más preciso que onPanUpdate)
                  onPanStart: (d) => _swipeStart = d.localPosition,
                  onPanEnd: (d) {
                    if (_swipeStart == null) return;
                    final delta = d.velocity.pixelsPerSecond;
                    if (delta.dx.abs() > delta.dy.abs()) {
                      changeDirection(delta.dx > 0 ? 'right' : 'left');
                    } else {
                      changeDirection(delta.dy > 0 ? 'down' : 'up');
                    }
                    _swipeStart = null;
                  },
                  child: Center(
                    child: LayoutBuilder(
                      builder: (ctx, constraints) {
                        final aspect = kMapWidth / kMapHeight;
                        final maxW = constraints.maxWidth;
                        final maxH = constraints.maxHeight;
                        double w, h;
                        if (maxW / maxH > aspect) {
                          h = maxH; w = h * aspect;
                        } else {
                          w = maxW; h = w / aspect;
                        }
                        return Container(
                          width: w, height: h,
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xFF1E88E5), width: 2),
                          ),
                          child: CustomPaint(
                            painter: GamePainter(
                              pacmanPos:     pacmanPos,
                              prevPacmanPos: _prevPacman,
                              direction:     direction,
                              ghosts:        ghosts,
                              interpT:       _interpT,
                            ),
                            child: const SizedBox.expand(),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),

              // ── Mensaje inferior ─────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: gameRunning
                    ? const Text(
                        '🎮  Desliza para cambiar dirección',
                        style: TextStyle(color: Colors.white38, fontSize: 12),
                      )
                    : ElevatedButton(
                        onPressed: startGame,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green[700],
                          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 10),
                        ),
                        child: const Text('▶  INICIAR',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
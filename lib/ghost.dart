import 'dart:math';
import 'package:flutter/material.dart';
import 'constants.dart';
import 'game_map.dart';
import 'position.dart';

enum GhostState { normal, frightened }

class Ghost {
  Position position;
  Position prevPosition;        // ← para detectar cruces con Pac-Man
  final Position startPosition;
  String direction;
  GhostState state;
  int frightenedTimer = 0;
  final Color color;
  final String name;

  Ghost({
    required int x,
    required int y,
    required this.color,
    required this.name,
  })  : position     = Position(x, y),
        prevPosition = Position(x, y),
        startPosition= Position(x, y),
        direction    = _randomDir(),
        state        = GhostState.normal;

  void reset() {
    prevPosition = startPosition.copy();
    position     = startPosition.copy();
    direction    = _randomDir();
    state        = GhostState.normal;
    frightenedTimer = 0;
  }

  void setFrightened() {
    state = GhostState.frightened;
    frightenedTimer = 30;
  }

  void updateFrightenedTimer() {
    if (frightenedTimer > 0) {
      frightenedTimer--;
      if (frightenedTimer == 0) state = GhostState.normal;
    }
  }

  static String _randomDir() {
    const dirs = ['right', 'left', 'up', 'down'];
    return dirs[Random().nextInt(4)];
  }

  bool _canMove(Position pos) {
    if (pos.y < 0 || pos.y >= kMapHeight) return false;
    if (pos.x < 0 || pos.x >= kMapWidth)  return false;
    return GameMap.layout[pos.y][pos.x] != 1;
  }

  void moveOneStep() {
    final candidates = <String, Position>{
      'right': position.right,
      'left':  position.left,
      'up':    position.up,
      'down':  position.down,
    };

    final possible = candidates.entries
        .where((e) => _canMove(e.value))
        .map((e) => e.key)
        .toList();

    if (possible.isEmpty) { direction = _randomDir(); return; }

    const opp = {'right':'left','left':'right','up':'down','down':'up'};
    final noRev = possible.where((d) => d != opp[direction]).toList();
    final opts   = noRev.isNotEmpty ? noRev : possible;

    direction = opts[Random().nextInt(opts.length)];

    prevPosition = position; // guardar antes de mover
    switch (direction) {
      case 'right': position = position.right; break;
      case 'left':  position = position.left;  break;
      case 'up':    position = position.up;    break;
      case 'down':  position = position.down;  break;
    }
  }
}
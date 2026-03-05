import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'constants.dart';
import 'game_map.dart';
import 'ghost.dart';
import 'position.dart';

class GamePainter extends CustomPainter {
  final Position pacmanPos;
  final Position prevPacmanPos;
  final String direction;
  final List<Ghost> ghosts;
  final double interpT; // 0.0 → 1.0 interpolación suave entre ticks

  const GamePainter({
    required this.pacmanPos,
    required this.prevPacmanPos,
    required this.direction,
    required this.ghosts,
    required this.interpT,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cw = size.width / kMapWidth;
    final ch = size.height / kMapHeight;

    // ── Fondo ──────────────────────────────────────────────────────────────
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height),
        Paint()..color = Colors.black);

    // ── Mapa ───────────────────────────────────────────────────────────────
    for (int y = 0; y < kMapHeight; y++) {
      for (int x = 0; x < kMapWidth; x++) {
        final cell = GameMap.layout[y][x];
        final rect = Rect.fromLTWH(x * cw, y * ch, cw, ch);

        switch (cell) {
          case 1:
            _drawWall(canvas, rect);
            break;
          case 2:
            canvas.drawCircle(rect.center, cw * 0.1,
                Paint()..color = kDotColor);
            break;
          case 3:
            _drawPowerPellet(canvas, rect, cw);
            break;
          case 4:
            _drawPortal(canvas, rect, x);
            break;
          case 5:
            // Casa fantasmas: fondo morado oscuro
            canvas.drawRect(rect, Paint()..color = const Color(0xFF1A0033));
            break;
        }
      }
    }

    // ── Fantasmas ──────────────────────────────────────────────────────────
    for (final ghost in ghosts) {
      _drawGhost(canvas, ghost, cw, ch);
    }

    // ── Pac-Man (posición interpolada) ─────────────────────────────────────
    _drawPacman(canvas, cw, ch);
  }

  // ── Pared ──────────────────────────────────────────────────────────────────
  void _drawWall(Canvas canvas, Rect rect) {
    canvas.drawRect(rect, Paint()..color = kWallColor);
    // Borde superior
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top, rect.width, 2),
      Paint()..color = kWallBorderColor,
    );
    // Borde izquierdo
    canvas.drawRect(
      Rect.fromLTWH(rect.left, rect.top, 2, rect.height),
      Paint()..color = kWallBorderColor,
    );
  }

  // ── Power pellet pulsante ──────────────────────────────────────────────────
  void _drawPowerPellet(Canvas canvas, Rect rect, double cw) {
    final pulse = 0.18 + sin(DateTime.now().millisecondsSinceEpoch / 250.0) * 0.04;
    canvas.drawCircle(rect.center, cw * pulse * 1.2,
        Paint()
          ..color = kPowerDotColor.withAlpha(60)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
    canvas.drawCircle(rect.center, cw * pulse, Paint()..color = kPowerDotColor);
  }

  // ── Portal ─────────────────────────────────────────────────────────────────
  void _drawPortal(Canvas canvas, Rect rect, int x) {
    canvas.drawRect(rect, Paint()..color = const Color(0xFF050510));

    final isLeft = x == kPortalLeftX;
    final color = isLeft ? const Color(0xFF00CFFF) : const Color(0xFFCF00FF);

    // Glow
    canvas.drawRect(
      rect,
      Paint()
        ..color = color.withAlpha(45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // Borde
    canvas.drawRect(
      rect.deflate(1),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Flecha
    final path = Path();
    final cx = rect.center.dx;
    final cy = rect.center.dy;
    final aw = rect.width * 0.28;
    final ah = rect.height * 0.28;
    if (isLeft) {
      path.moveTo(cx + aw, cy - ah);
      path.lineTo(cx - aw, cy);
      path.lineTo(cx + aw, cy + ah);
    } else {
      path.moveTo(cx - aw, cy - ah);
      path.lineTo(cx + aw, cy);
      path.lineTo(cx - aw, cy + ah);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  // ── Fantasma ───────────────────────────────────────────────────────────────
  void _drawGhost(Canvas canvas, Ghost ghost, double cw, double ch) {
    final gx = ghost.position.x * cw;
    final gy = ghost.position.y * ch;
    final rect = Rect.fromLTWH(gx, gy, cw, ch);

    Color c;
    if (ghost.state == GhostState.frightened) {
      c = (ghost.frightenedTimer < 10 && ghost.frightenedTimer % 2 == 0)
          ? kGhostFrightenedWhite
          : kGhostFrightened;
    } else {
      c = ghost.color;
    }

    // Cuerpo
    final body = Path();
    body.addArc(
      Rect.fromLTWH(rect.left, rect.top, rect.width, rect.height * 0.85),
      pi, pi,
    );
    final baseY = rect.bottom - rect.height * 0.12;
    body.lineTo(rect.right, baseY);
    // 3 ondas en la parte inferior
    for (int i = 0; i < 3; i++) {
      final x1 = rect.right - (rect.width / 3) * i;
      final x2 = rect.right - (rect.width / 3) * (i + 1);
      body.quadraticBezierTo(x1 - rect.width / 6, baseY + rect.height * 0.14, x2, baseY);
    }
    body.close();
    canvas.drawPath(body, Paint()..color = c);

    // Ojos
    final eyeR = cw * 0.1;
    final pupR = cw * 0.055;
    final lEye = Offset(rect.left + rect.width * 0.33, rect.top + rect.height * 0.37);
    final rEye = Offset(rect.left + rect.width * 0.67, rect.top + rect.height * 0.37);

    canvas.drawCircle(lEye, eyeR, Paint()..color = Colors.white);
    canvas.drawCircle(rEye, eyeR, Paint()..color = Colors.white);

    Offset pupilOff = Offset.zero;
    if (ghost.state != GhostState.frightened) {
      switch (ghost.direction) {
        case 'right': pupilOff = Offset(cw * 0.04, 0); break;
        case 'left':  pupilOff = Offset(-cw * 0.04, 0); break;
        case 'up':    pupilOff = Offset(0, -ch * 0.04); break;
        case 'down':  pupilOff = Offset(0, ch * 0.04); break;
      }
    }
    canvas.drawCircle(lEye + pupilOff, pupR, Paint()..color = Colors.blue[900]!);
    canvas.drawCircle(rEye + pupilOff, pupR, Paint()..color = Colors.blue[900]!);
  }

  // ── Pac-Man interpolado ────────────────────────────────────────────────────
  void _drawPacman(Canvas canvas, double cw, double ch) {
    // Interpolación lineal entre prevPacmanPos y pacmanPos
    // Manejo especial del wrap de portales: si la diferencia es >1 celda, no interpolar
    double px, py;

    final dx = pacmanPos.x - prevPacmanPos.x;
    final dy = pacmanPos.y - prevPacmanPos.y;

    // Si el salto es de portal (dx > 1 o < -1), mostrar destino sin interpolar
    if (dx.abs() > 1 || dy.abs() > 1) {
      px = pacmanPos.x.toDouble();
      py = pacmanPos.y.toDouble();
    } else {
      // Ease-in-out suavizado
      final t = _easeInOut(interpT);
      px = prevPacmanPos.x + dx * t;
      py = prevPacmanPos.y + dy * t;
    }

    final rect = Rect.fromLTWH(px * cw, py * ch, cw, ch);

    // Animación de boca: oscila con el tiempo
    final time = DateTime.now().millisecondsSinceEpoch / 130.0;
    final mouth = 0.15 + sin(time).abs() * 0.18;

    double startAngle;
    switch (direction) {
      case 'right': startAngle = mouth;           break;
      case 'left':  startAngle = pi + mouth;      break;
      case 'up':    startAngle = -pi/2 + mouth;   break;
      case 'down':  startAngle = pi/2 + mouth;    break;
      default:      startAngle = mouth;
    }
    final sweep = 2 * pi - mouth * 2;

    canvas.drawArc(rect, startAngle, sweep, true, Paint()..color = kPacmanColor);

    // Ojo de Pac-Man
    Offset eye;
    switch (direction) {
      case 'right': eye = Offset(rect.center.dx + cw * 0.13, rect.center.dy - ch * 0.2); break;
      case 'left':  eye = Offset(rect.center.dx - cw * 0.13, rect.center.dy - ch * 0.2); break;
      case 'up':    eye = Offset(rect.center.dx + cw * 0.12, rect.center.dy - ch * 0.25); break;
      case 'down':  eye = Offset(rect.center.dx + cw * 0.12, rect.center.dy + ch * 0.05); break;
      default:      eye = Offset(rect.center.dx + cw * 0.13, rect.center.dy - ch * 0.2);
    }
    canvas.drawCircle(eye, cw * 0.08, Paint()..color = Colors.black);
  }

  double _easeInOut(double t) {
    return t < 0.5 ? 2 * t * t : -1 + (4 - 2 * t) * t;
  }

  @override
  bool shouldRepaint(covariant GamePainter old) => true;
  // Siempre repintar porque el Ticker lo llama exactamente a 60fps
}
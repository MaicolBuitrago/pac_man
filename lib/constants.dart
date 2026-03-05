import 'package:flutter/material.dart';

const int kMapWidth = 15;
const int kMapHeight = 9;

const Color kWallColor = Color(0xFF1565C0);
const Color kWallBorderColor = Color(0xFF42A5F5);
const Color kDotColor = Colors.yellow;
const Color kPowerDotColor = Colors.orange;
const Color kPacmanColor = Colors.yellow;
const Color kEyeColor = Colors.black;

// Colores para fantasmas
const Color kGhostRed = Color(0xFFFF0000);
const Color kGhostPink = Color(0xFFFFB6C1);
const Color kGhostCyan = Color(0xFF00FFFF);
const Color kGhostOrange = Color(0xFFFFA500);
const Color kGhostFrightened = Color(0xFF2121FF);
const Color kGhostFrightenedWhite = Colors.white;

// Velocidad del juego
const int kGameSpeedMs = 180;      // Pac-Man: ~180ms por tick
const int kGhostMoveEvery = 2;     // Fantasmas se mueven 1 vez cada 2 ticks (más lentos)
const int kNormalDotPoints = 10;
const int kPowerDotPoints = 50;

// Portales (túneles laterales)
const int kPortalY = 4;            // Fila central donde están los portales
const int kPortalLeftX = 0;        // Extremo izquierdo
const int kPortalRightX = 14;      // Extremo derecho

// Spawn de fantasmas (casa central)
const int kGhostSpawnX = 7;
const int kGhostSpawnY = 4;
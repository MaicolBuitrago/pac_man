import 'constants.dart';

class GameMap {
  // Leyenda:
  // 0 = vacío ya comido
  // 1 = pared
  // 2 = punto normal
  // 3 = power pellet
  // 4 = túnel/portal (pasillo lateral)
  // 5 = casa de fantasmas (zona libre, sin puntos)
  static const List<List<int>> originalLayout = [
    [1,1,1,1,1,1,1,1,1,1,1,1,1,1,1], // y=0
    [1,2,2,2,2,2,2,1,2,2,2,2,2,2,1], // y=1
    [1,2,1,1,2,1,2,1,2,1,2,1,1,2,1], // y=2
    [1,3,1,2,2,2,2,2,2,2,2,2,1,3,1], // y=3
    [4,2,1,1,2,1,5,5,5,1,2,1,1,2,4], // y=4  portales en x=0 y x=14, casa en x=6,7,8
    [1,2,2,2,2,2,2,1,2,2,2,2,2,2,1], // y=5
    [1,2,1,1,2,1,2,1,2,1,2,1,1,2,1], // y=6
    [1,2,2,2,2,2,2,2,2,2,2,2,2,2,1], // y=7
    [1,1,1,1,1,1,1,1,1,1,1,1,1,1,1], // y=8
  ];

  static late List<List<int>> layout;

  static void resetMap() {
    layout = originalLayout.map((row) => List<int>.from(row)).toList();
  }

  static bool isWall(int x, int y) {
    if (y < 0 || y >= kMapHeight) return true;
    // Los portales en x<0 o x>=kMapWidth NO son pared (son el túnel)
    if (x < 0 || x >= kMapWidth) return false;
    final cell = layout[y][x];
    return cell == 1;
  }

  static bool isPortal(int x, int y) {
    return y == kPortalY && (x < 0 || x >= kMapWidth || x == kPortalLeftX || x == kPortalRightX);
  }

  /// Devuelve la posición destino del portal opuesto.
  /// Si sale por la izquierda (x<0) aparece en la derecha (x=kMapWidth-2)
  /// Si sale por la derecha (x>=kMapWidth) aparece en la izquierda (x=1)
  static int wrapX(int x) {
    if (x < 0) return kMapWidth - 2;
    if (x >= kMapWidth) return 1;
    return x;
  }
}
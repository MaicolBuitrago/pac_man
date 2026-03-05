import 'constants.dart';

class Position {
  final int x;
  final int y;

  const Position(this.x, this.y);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Position && other.x == x && other.y == y;
  }

  @override
  int get hashCode => x.hashCode ^ y.hashCode;

  Position copy() => Position(x, y);

  Position get up => Position(x, y - 1);
  Position get down => Position(x, y + 1);

  // left/right con wrap de portales en fila kPortalY
  Position get left {
    final nx = x - 1;
    if (y == kPortalY && nx < 0) return Position(kMapWidth - 2, y);
    return Position(nx, y);
  }

  Position get right {
    final nx = x + 1;
    if (y == kPortalY && nx >= kMapWidth) return Position(1, y);
    return Position(nx, y);
  }

  Position move(String direction) {
    switch (direction) {
      case 'up': return up;
      case 'down': return down;
      case 'left': return left;
      case 'right': return right;
      default: return this;
    }
  }

  @override
  String toString() => '($x, $y)';
}
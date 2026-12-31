part of 'investigation_art.dart';

// A compact, hand-drawn atlas for the console. The terrain and every overlay
// share a fixed grid across all three trails and languages.
typedef _Point = (int, int);

const _tower = (68, 25), _lake = (109, 11), _isles = (35, 61);
const _forest = (58, 69),
    _cave = (89, 69),
    _pass = (125, 58),
    _peak = (153, 37);
const _rows = 88;
const _edge = Color(0xff373d5c);
const _paper = Color(0xfffff7e5);
const _sea = Color(0xff489ad1);
const _shallows = Color(0xff77cddd);
const _foam = Color(0xffb9eee8);
const _shoreline = Color(0xff528986);

// The roads stay put when the player switches between the three trails.
class JohtoTerrain extends CustomPainter {
  const JohtoTerrain();

  @override
  void paint(Canvas canvas, Size size) {
    final g = _Grid(canvas, size, rows: _rows);
    _land(g);
    _roads(g);
    _landmarks(g);
    _towns(g);
  }

  @override
  bool shouldRepaint(JohtoTerrain oldDelegate) => false;

  // Broad contour bands leave room for roads and the travel cursor.
  void _land(_Grid g) {
    g.rect(0, 0, 171, _rows, _sea);
    const low = Color(0xff8ed399);
    const meadow = Color(0xffb4df97);
    const high = Color(0xff70bd94);
    const ridge = Color(0xffca9578);
    const hill = Color(0xffeaba8b);
    const foothills = [(7, Color(0xff92bd85)), (3, Color(0xffb68c70))];

    void contour(
      List<_Point> corners,
      Color fill, {
      List<(int, Color)> rim = const [],
    }) {
      final path = Path();
      for (final (i, (x, y)) in corners.indexed) {
        if (i == 0) {
          path.moveTo(x.toDouble(), y.toDouble());
        } else {
          path.lineTo(x.toDouble(), y.toDouble());
        }
      }
      path.close();
      final pen = Paint()
        ..isAntiAlias = false
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round;
      for (final (width, color) in rim) {
        g.c.drawPath(
          path,
          pen
            ..strokeWidth = width.toDouble()
            ..color = color,
        );
      }
      g.c.drawPath(
        path,
        pen
          ..style = PaintingStyle.fill
          ..color = fill,
      );
    }

    // dart format off
    const shore=[
      (15,Color(0xff5eb6da)),(9,_shallows),(5,_foam),
      (3,_shoreline),(1,Color(0xfff0e9af)),
    ];
    contour(const [
      (15,-12),(180,-12),(180,65),(161,65),(156,60),(150,60),
      (147,65),(136,66),(131,63),(115,63),(111,66),(103,65),
      (101,60),(96,59),(95,64),(98,69),(96,74),(88,74),
      (82,79),(69,78),(65,75),(58,77),(52,74),(52,67),
      (48,63),(49,57),(46,54),(48,46),(43,43),(36,46),(29,43),
      (29,34),(24,30),(27,23),(22,18),(22,13),(17,11),
    ],low,rim:shore);
    contour(const [
      (-8,38),(3,38),(7,35),(16,36),(20,42),(19,50),(15,54),
      (21,60),(20,68),(15,70),(8,68),(6,63),(-6,62),
    ],low,rim:shore);
    contour(const [
      (19,-4),(176,-4),(173,54),(158,51),(151,56),(139,51),(135,57),
      (117,55),(112,50),(102,51),(93,47),(88,54),(90,61),(78,65),
      (64,54),(63,44),(54,34),(43,33),(36,38),(31,29),(32,21),(24,16),
    ],high);
    contour(const [
      (50,46),(57,42),(62,31),(72,30),(75,36),(88,33),(96,37),(105,36),
      (117,41),(118,54),(136,53),(142,47),(156,53),(145,62),(132,60),
      (110,63),(100,57),(92,57),(88,67),(73,74),(62,71),(58,62),(50,56),
    ],meadow);
    contour(const [
      (16,-3),(97,-3),(92,6),(78,7),(73,12),(62,11),(57,15),(48,15),
      (42,23),(31,24),(29,16),(21,11),
    ],ridge,rim:foothills);
    contour(const [(12,-5),(92,-5),(77,3),(56,7),(48,5),(38,15),(30,13),(23,5)],hill);
    contour(const [
      (120,-6),(182,-6),(182,55),(163,52),(155,47),(147,48),(139,40),
      (137,33),(143,24),(137,19),(132,20),(126,16),(121,10)
    ],ridge,rim:foothills);
    contour(const [(129,-4),(179,-4),(177,47),(164,46),(150,41),(144,34),(147,23),(143,15),(133,12)],hill);
    contour(const [(149,2),(169,-5),(178,0),(177,32),(167,24),(163,17),(150,14)],const Color(0xfff8d6a3));
    contour(const [(74,53),(77,48),(85,44),(98,45),(101,51),(94,54),(92,63),(84,65),(83,58)],ridge);
    contour(const [(78,52),(86,46),(95,47),(88,52),(85,57)],hill);
    contour(const [(99,9),(103,5),(114,5),(119,8),(117,16),(110,19),(101,16)],_shallows,
      rim:const [(4,low),(2,_shoreline)]);
    contour(const [(101,9),(107,7),(114,7),(116,11),(114,15),(107,16),(102,14)],_sea);
    for(final (x,y) in [(29,57),(40,56),(31,66),(40,65),(147,75)]){
      g.dot(x,y,4,_shallows);
      g.dot(x,y,3,_foam);
      g.dot(x,y,2,_shoreline);
      g.rect(x-1,y-2,3,3,meadow);
    }
    for(final (x,y) in [(4,24),(18,32),(23,49),(26,74),(44,81),(110,78),(128,72),(156,81),(116,11),(9,77),(161,70)]){
      g.rect(x,y,4,1,_foam);
      g.rect(x+4,y-1,3,1,_shallows);
    }
    // Small canopies in the south, autumn trees around the northern ridge.
    for(final (x,y,count) in [(48,17,4),(43,20,5),(37,24,3),(77,14,3),(119,20,2),
      (6,44,2),(50,34,3),(74,31,3),(115,34,3),(96,52,2),(58,60,4),(54,64,4),(57,68,4),(61,72,3),(139,47,2)]){
      final autumn=y<=24 && x<90;
      for(int i=0;i<count;i++){
        final cx=x+i*5,cy=y+i%2;
        g.rect(cx-2,cy-2,5,3,autumn?const Color(0xffaa624f):const Color(0xff388274));
        g.rect(cx-2,cy-3,4,3,autumn?const Color(0xffe58a56):const Color(0xff4cab78));
        g.rect(cx-1,cy-4,3,2,autumn?const Color(0xffffcb7b):const Color(0xff92d87a));
      }
    }
    // dart format on
  }

  void _roads(_Grid g) {
    const roads = [
      [
        (35, 39),
        (35, 31),
        (48, 31),
        (48, 25),
        _tower,
        (132, 25),
        (132, 46),
        (125, 46),
        _pass,
      ],
      [(109, 25), _lake],
      [_tower, (68, 40), (108, 40), (108, 58), (141, 58)],
      [(68, 40), (58, 40), _forest, _cave, (89, 40)],
      [(141, 58), (166, 58), (166, 37), _peak],
      [(14, 64), (14, 48), (8, 48), (8, 40)],
    ];
    const ferry = [(14, 64), (24, 64), (24, 61), _isles, (35, 39)];
    for (final (width, tint) in [(5, _edge), (3, _paper)]) {
      for (final road in roads) {
        _path(g, road, width, tint);
      }
      _path(g, ferry, width, width == 5 ? _edge : _foam);
    }
  }

  void _towns(_Grid g) {
    // An odd side length centres each town on its road's middle pixel.
    const towns = [
      (35, 39),
      (14, 64),
      (58, 51),
      (75, 69),
      (89, 40),
      _tower,
      (109, 25),
      (132, 25),
      (108, 58),
      (141, 58),
    ];
    for (final (x, y) in towns) {
      g.rect(x - 3, y - 3, 7, 7, _edge);
      g.rect(x - 2, y - 2, 5, 5, const Color(0xffba495c));
      g.rect(x - 2, y - 2, 4, 4, const Color(0xffff696d));
      g.rect(x - 2, y - 2, 4, 1, const Color(0xffffaca0));
      g.rect(x - 2, y - 2, 1, 1, _paper);
    }
    for (final (x, y) in [
      (8, 40),
      (58, 40),
      (125, 25),
      _cave,
      _forest,
      _peak,
      _isles,
    ]) {
      g.dot(x, y, 3, _edge);
      g.dot(x, y, 2, const Color(0xff68c7ad));
      g.rect(x - 1, y - 1, 2, 1, _foam);
    }
  }

  void _landmarks(_Grid g) {
    // Scorched tower and the snowy eastern pass.
    for (int i = 0; i < 3; i++) {
      final y = 13 + i * 3;
      g.rect(65, y, 7, 4, const Color(0xff86413b));
      g.rect(67, y, 2, 4, const Color(0xffffcf67));
      g.rect(64 - i, y, 9 + 2 * i, 1, _edge);
      g.rect(66 - i, y - 1, 5 + 2 * i, 1, const Color(0xff69424c));
      g.rect(67 - i, y - 1, 3 + i, 1, const Color(0xffffa050));
    }
    g.rect(68, 9, 1, 3, _edge);
    for (final (x, y) in [(150, 32), (162, 29), (156, 25)]) {
      for (int i = 0; i < 7; i++) {
        g.rect(
          x - i,
          y + i,
          2 * i + 1,
          1,
          i < 3 ? const Color(0xffc1e2e6) : const Color(0xffa47762),
        );
        g.rect(
          x - i,
          y + i,
          i + 1,
          1,
          i < 4 ? Colors.white : const Color(0xfffaded1),
        );
      }
    }
  }
}

// Rectilinear roads sit on pixel centres. The bends overlap at the corners.
void _path(_Grid g, List<_Point> points, int width, Color color) {
  for (int i = 1; i < points.length; i++) {
    final (x, y) = points[i - 1];
    final (a, b) = points[i];
    assert(x == a || y == b);
    g.rect(
      math.min(x, a) - width ~/ 2,
      math.min(y, b) - width ~/ 2,
      (x - a).abs() + width,
      (y - b).abs() + width,
      color,
    );
  }
}

class JohtoPaths extends CustomPainter {
  const JohtoPaths({
    required this.index,
    required this.destination,
    required this.time,
    required this.finished,
  });
  final int index;
  final int destination;
  final double time;
  final bool finished;

  // Use the same Johto area as the travel button. Progress stays below the map.
  static const _locations = {
    0: _pass,
    1: _forest,
    2: _cave,
    4: _isles,
    5: _tower,
    6: _lake,
    8: _peak,
  };

  @override
  void paint(Canvas canvas, Size size) {
    final g = _Grid(canvas, size, rows: _rows);
    final (x, y) = _locations[destination]!;
    final color = routeColors[index];
    if (!finished) {
      // The open centre leaves the town or landmark visible.
      for (final dx in [-1, 1]) {
        for (final dy in [-1, 1]) {
          final a = x + dx * 7, b = y + dy * 7;
          for (final (width, c) in [(4, _edge), (2, color)]) {
            _path(g, [(a - dx * 3, b), (a, b), (a, b - dy * 3)], width, c);
          }
        }
      }
      return;
    }

    g.glow(x, y, 17, color.withAlpha(100));
    switch (index) {
      case 0:
        for (final (i, (a, b)) in const [_pass, _forest, _lake].indexed) {
          if (time * 3 < i + .9) continue;
          for (final (width, c) in [(3, _edge), (1, const Color(0xfffff472))]) {
            g.line(a + 2, b - 5, a - 2, b, c, width: width);
            g.line(a - 2, b, a + 2, b, c, width: width);
            g.line(a + 2, b, a - 2, b + 5, c, width: width);
          }
          g.star(a + 6, b - 4, Colors.white);
        }
      case 1:
        final rng = math.Random(244);
        // A charred paw print on the summit sheds flakes of ash.
        g.dot(x, y, 8, const Color(0xff251e2b));
        g.dot(x, y + 2, 3, color);
        for (final (dx, dy) in [(-5, -1), (-2, -4), (2, -4), (5, -1)]) {
          g.dot(x + dx, y + dy, 1, color);
        }
        for (int i = 0; i < 26; i++) {
          final dx = rng.nextInt(33) - 16;
          final dy = (rng.nextInt(19) + time * 15).round() - 9;
          if (dx.abs() > 8 || dy > 8) {
            g.rect(
              x + dx,
              y + dy,
              1 + (i % 2),
              1,
              i % 3 == 0 ? color : const Color(0xffc9c2bd),
            );
          }
        }
      case 2:
        // A glint and its broken reflection ripple across the lake.
        g.dot(x, y, 7, const Color(0xff266ba6));
        g.star(x, y - 3, Colors.white);
        for (int j = 0; j < 3; j++) {
          final w = 3 + j * 3 + (time * 4).round();
          g.rect(
            x - w,
            y + 1 + j * 3,
            w * 2 + 1,
            1,
            color.withAlpha(240 - j * 50),
          );
          g.rect(x - 1 + j % 2, y + 2 + j * 3, 2, 1, Colors.white);
        }
    }
  }

  @override
  bool shouldRepaint(JohtoPaths old) =>
      old.index != index ||
      old.destination != destination ||
      old.time != time ||
      old.finished != finished;
}

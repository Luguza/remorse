import 'dart:ui';

const _drawingWidth = 120.0;
const _drawingScale = 46 / _drawingWidth;

/// The kinds of ships; positions are those in the SVG drawing.
enum ShipType {
  steamer(
    asset: 'assets/scene/steamer.png',
    drawingHeight: 80,
    waterline: 60,
    mastTop: Offset(33, 12),
    funnelTop: Offset(69, 18),
  ),
  sailingShip(
    asset: 'assets/scene/sailing_ship.png',
    drawingHeight: 120,
    waterline: 100,
    mastTop: Offset(61, 7),
  ),
  fishingBoat(
    asset: 'assets/scene/fishing_boat.png',
    drawingHeight: 80,
    waterline: 60,
    mastTop: Offset(84, 10),
    funnelTop: Offset(62.5, 18),
  ),
  cargoShip(
    asset: 'assets/scene/cargo_ship.png',
    drawingHeight: 80,
    waterline: 60,
    mastTop: Offset(91, 6),
    funnelTop: Offset(105, 14),
  );

  const ShipType({
    required this.asset,
    required this._drawingHeight,
    required this._waterline,
    required this._mastTop,
    this._funnelTop,
  });

  final String asset;
  final double _drawingHeight;
  final double _waterline;
  final Offset _mastTop;
  final Offset? _funnelTop;

  Size get size => Size(_drawingWidth, _drawingHeight) * _drawingScale;

  /// The point of the image that lies on the water, in the middle of the hull.
  Offset get anchor => Offset(_drawingWidth / 2, _waterline) * _drawingScale;

  Offset get signalLamp => _mastTop * _drawingScale - anchor;

  /// Where the smoke starts, or null for a ship without an engine.
  Offset? get funnel {
    final funnelTop = _funnelTop;
    return funnelTop == null ? null : funnelTop * _drawingScale - anchor;
  }

  /// The type of the ship with this running number.
  static ShipType inTurn(int number) => values[number % values.length];
}

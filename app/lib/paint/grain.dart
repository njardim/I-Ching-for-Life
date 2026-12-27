/// The look of ink, paper and bronze: small irregularities that always come out
/// the same for the same [seed].
///
/// It is a plain formula and not a source of chance. It decides how things
/// look, never what the coins say.
final class Grain {
  /// Irregularities number [seed].
  Grain(int seed) : _state = (seed * 0x9E3779B1 + 0x7F4A7C15) & _mask;

  static const int _mask = 0xFFFFFFFF;

  int _state;

  /// The next irregularity, from 0 to 1.
  double next() {
    _state = (_state + 0x6D2B79F5) & _mask;
    return _mix(_state) / _mask;
  }

  static int _mix(int value) {
    var x = value & _mask;
    x = ((x ^ (x >> 15)) * (x | 1)) & _mask;
    x ^= (x + (((x ^ (x >> 7)) * (x | 61)) & _mask)) & _mask;
    return (x ^ (x >> 14)) & _mask;
  }

  /// A smooth line of irregularities along [x], from 0 to 1.
  static double along(int seed, double x) {
    final whole = x.floor();
    final part = x - whole;
    final ease = part * part * (3 - 2 * part);
    double at(int i) => _mix(i * 374761393 + seed * 668265263) / _mask;
    return at(whole) * (1 - ease) + at(whole + 1) * ease;
  }

  /// The same with finer detail on top.
  static double rough(int seed, double x) =>
      along(seed, x) * .55 +
      along(seed + 7, x * 2.3) * .28 +
      along(seed + 13, x * 5.1) * .17;
}

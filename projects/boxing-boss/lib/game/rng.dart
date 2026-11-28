/// 種から決まる乱数（xorshift32）。状態を保存して続きから同じ並びを出せる。
/// Web（JS の数）でも同じ値になるよう、毎回 32 ビットに丸める。
class Rng {
  int _s;
  Rng(int seed) : _s = (seed == 0 ? 0x9E3779B9 : seed).toUnsigned(32);

  int get state => _s;
  set state(int v) => _s = (v == 0 ? 0x9E3779B9 : v).toUnsigned(32);

  /// 0 以上 1 未満
  double next() {
    var x = _s;
    x = (x ^ (x << 13)).toUnsigned(32);
    x = (x ^ (x >> 17)).toUnsigned(32);
    x = (x ^ (x << 5)).toUnsigned(32);
    _s = x == 0 ? 0x9E3779B9 : x;
    return _s / 4294967296.0;
  }

  /// a 以上 b 以下の整数
  int range(int a, int b) => a + (next() * (b - a + 1)).floor().clamp(0, b - a);

  double between(double a, double b) => a + (b - a) * next();

  bool chance(double p) => next() < p;

  T pick<T>(List<T> list) => list[range(0, list.length - 1)];

  /// だいたい正規分布（平均0・標準偏差1）
  double gauss() {
    var s = 0.0;
    for (var i = 0; i < 6; i++) {
      s += next();
    }
    return (s - 3.0) / 0.7071;
  }
}

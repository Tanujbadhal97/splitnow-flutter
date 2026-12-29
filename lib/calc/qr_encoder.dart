import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

class _QrVersion {
  final int size;
  final int dataBytes;
  final int ecBytes;
  final int blocks;
  final List<int> align;
  const _QrVersion(this.size, this.dataBytes, this.ecBytes, this.align, [this.blocks = 1]);
}

const List<_QrVersion?> _kQrVersions = [
  null,
  _QrVersion(21, 19, 7, []),
  _QrVersion(25, 34, 10, [6, 18]),
  _QrVersion(29, 55, 15, [6, 22]),
  _QrVersion(33, 80, 20, [6, 26]),
  _QrVersion(37, 108, 26, [6, 30]),
  _QrVersion(41, 136, 18, [6, 34], 2),
];

final Uint8List _qrExp = Uint8List(512);
final Uint8List _qrLog = Uint8List(256);
bool _gfInitialized = false;

void _initGf() {
  if (_gfInitialized) return;
  var v = 1;
  for (var i = 0; i < 255; i++) {
    _qrExp[i] = v;
    _qrExp[i + 255] = v;
    _qrLog[v] = i;
    v <<= 1;
    if ((v & 256) != 0) v ^= 0x11d;
  }
  _gfInitialized = true;
}

int _gfMul(int a, int b) => (a == 0 || b == 0) ? 0 : _qrExp[_qrLog[a] + _qrLog[b]];

Uint8List _polyMul(Uint8List p, Uint8List q) {
  final r = Uint8List(p.length + q.length - 1);
  for (var i = 0; i < p.length; i++) {
    for (var j = 0; j < q.length; j++) {
      r[i + j] ^= _gfMul(p[i], q[j]);
    }
  }
  return r;
}

Uint8List _rsEncode(Uint8List data, int ecLen) {
  var gen = Uint8List.fromList([1]);
  for (var i = 0; i < ecLen; i++) {
    gen = _polyMul(gen, Uint8List.fromList([1, _qrExp[i]]));
  }
  final buf = Uint8List(data.length + ecLen);
  buf.setRange(0, data.length, data);
  for (var i = 0; i < data.length; i++) {
    final c = buf[i];
    if (c != 0) {
      for (var j = 0; j < gen.length; j++) {
        buf[i + j] ^= _gfMul(gen[j], c);
      }
    }
  }
  return Uint8List.sublistView(buf, data.length);
}

int _formatBits(int mask) {
  final data = (1 << 3) | mask; // ECC L = 01
  var rem = data << 10;
  for (var i = 14; i >= 10; i--) {
    if (((rem >> i) & 1) != 0) rem ^= (0x537 << (i - 10));
  }
  return ((data << 10) | rem) ^ 0x5412;
}

List<List<int>> buildQrMatrix(String text) {
  _initGf();
  final bytes = utf8.encode(text);
  var verIdx = 1;
  while (verIdx < _kQrVersions.length && bytes.length + 2 > _kQrVersions[verIdx]!.dataBytes) {
    verIdx++;
  }
  if (verIdx >= _kQrVersions.length) verIdx = _kQrVersions.length - 1;
  final ver = _kQrVersions[verIdx]!;

  final bits = <int>[];
  void pushBits(int val, int len) {
    for (var i = len - 1; i >= 0; i--) {
      bits.add((val >> i) & 1);
    }
  }

  pushBits(4, 4); // Byte mode
  final maxBytes = ver.dataBytes - 2;
  final clipped = bytes.length > maxBytes ? bytes.sublist(0, maxBytes) : bytes;
  pushBits(clipped.length, 8);
  for (final b in clipped) {
    pushBits(b, 8);
  }
  final maxBits = ver.dataBytes * 8;
  final remZeros = (maxBits - bits.length).clamp(0, 4);
  pushBits(0, remZeros);
  while (bits.length % 8 != 0) {
    bits.add(0);
  }

  final data = Uint8List(ver.dataBytes);
  for (var i = 0; i < bits.length ~/ 8; i++) {
    var b = 0;
    for (var j = 0; j < 8; j++) {
      b = (b << 1) | bits[i * 8 + j];
    }
    data[i] = b;
  }
  const pads = [0xec, 0x11];
  for (var i = bits.length ~/ 8, p = 0; i < ver.dataBytes; i++, p++) {
    data[i] = pads[p % 2];
  }

  final allBits = <int>[];
  void pushByte(int byte) {
    for (var j = 7; j >= 0; j--) {
      allBits.add((byte >> j) & 1);
    }
  }

  if (ver.blocks == 2) {
    final half = ver.dataBytes ~/ 2;
    final d1 = Uint8List.sublistView(data, 0, half);
    final d2 = Uint8List.sublistView(data, half);
    final e1 = _rsEncode(d1, ver.ecBytes);
    final e2 = _rsEncode(d2, ver.ecBytes);
    for (var i = 0; i < half; i++) {
      pushByte(d1[i]);
      pushByte(d2[i]);
    }
    for (var i = 0; i < ver.ecBytes; i++) {
      pushByte(e1[i]);
      pushByte(e2[i]);
    }
  } else {
    final ec = _rsEncode(data, ver.ecBytes);
    for (final b in data) {
      pushByte(b);
    }
    for (final b in ec) {
      pushByte(b);
    }
  }

  final n = ver.size;
  final mat = List.generate(n, (_) => List<int>.filled(n, -1));
  final reserved = List.generate(n, (_) => List<int>.filled(n, 0));

  void setFn(int r, int c, int v) {
    if (r >= 0 && r < n && c >= 0 && c < n) {
      mat[r][c] = v;
      reserved[r][c] = 1;
    }
  }

  void placeFinder(int tr, int tc) {
    for (var r = -1; r <= 7; r++) {
      for (var c = -1; c <= 7; c++) {
        final inB = r >= 0 && r <= 6 && c >= 0 && c <= 6;
        final dark = inB &&
            (r == 0 || r == 6 || c == 0 || c == 6 || (r >= 2 && r <= 4 && c >= 2 && c <= 4));
        setFn(tr + r, tc + c, dark ? 1 : 0);
      }
    }
  }

  placeFinder(0, 0);
  placeFinder(0, n - 7);
  placeFinder(n - 7, 0);

  if (ver.align.isNotEmpty) {
    for (final ar in ver.align) {
      for (final ac in ver.align) {
        if ((ar == 6 && ac == 6) ||
            (ar == 6 && ac == n - 7) ||
            (ar == n - 7 && ac == 6)) {
          continue;
        }
        for (var r = -2; r <= 2; r++) {
          for (var c = -2; c <= 2; c++) {
            final d = (r.abs() > c.abs() ? r.abs() : c.abs());
            setFn(ar + r, ac + c, (d == 2 || (r == 0 && c == 0)) ? 1 : 0);
          }
        }
      }
    }
  }

  for (var i = 8; i < n - 8; i++) {
    setFn(6, i, i % 2 == 0 ? 1 : 0);
    setFn(i, 6, i % 2 == 0 ? 1 : 0);
  }
  setFn(n - 8, 8, 1);
  for (var i = 0; i <= 8; i++) {
    if (reserved[8][i] == 0) setFn(8, i, 0);
    if (reserved[i][8] == 0) setFn(i, 8, 0);
  }
  for (var i = 0; i < 8; i++) {
    setFn(8, n - 1 - i, 0);
  }
  for (var i = 0; i < 7; i++) {
    setFn(n - 1 - i, 8, 0);
  }

  var bitIdx = 0;
  var dirUp = true;
  for (var col = n - 1; col >= 1; col -= 2) {
    if (col == 6) col--;
    for (var step = 0; step < n; step++) {
      final row = dirUp ? (n - 1 - step) : step;
      for (var dx = 0; dx < 2; dx++) {
        final cc = col - dx;
        if (reserved[row][cc] == 0) {
          mat[row][cc] = bitIdx < allBits.length ? allBits[bitIdx++] : 0;
        }
      }
    }
    dirUp = !dirUp;
  }

  bool maskBit(int m, int r, int c) {
    switch (m) {
      case 0:
        return (r + c) % 2 == 0;
      case 1:
        return r % 2 == 0;
      case 2:
        return c % 3 == 0;
      case 3:
        return (r + c) % 3 == 0;
      case 4:
        return ((r ~/ 2) + (c ~/ 3)) % 2 == 0;
      case 5:
        return ((r * c) % 2 + (r * c) % 3) == 0;
      case 6:
        return (((r * c) % 2 + (r * c) % 3) % 2) == 0;
      default:
        return (((r + c) % 2 + (r * c) % 3) % 2) == 0;
    }
  }

  List<List<int>> applyMask(int m) {
    final g = mat.map((row) => List<int>.from(row)).toList();
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        if (reserved[r][c] == 0 && maskBit(m, r, c)) g[r][c] ^= 1;
      }
    }
    final fb = _formatBits(m);
    int bit(int i) => (fb >> i) & 1;
    for (var i = 0; i < 6; i++) {
      g[8][i] = bit(14 - i);
    }
    g[8][7] = bit(8);
    g[8][8] = bit(7);
    g[7][8] = bit(6);
    for (var i = 0; i < 6; i++) {
      g[5 - i][8] = bit(5 - i);
    }
    for (var i = 0; i < 8; i++) {
      g[8][n - 1 - i] = bit(i);
    }
    for (var i = 0; i < 7; i++) {
      g[n - 7 + i][8] = bit(14 - i);
    }
    return g;
  }

  int score(List<List<int>> g) {
    var pen = 0;
    for (var r = 0; r < n; r++) {
      var run = 1;
      for (var c = 1; c < n; c++) {
        if (g[r][c] == g[r][c - 1]) {
          run++;
        } else {
          if (run >= 5) pen += run - 2;
          run = 1;
        }
      }
      if (run >= 5) pen += run - 2;
    }
    for (var c = 0; c < n; c++) {
      var run = 1;
      for (var r = 1; r < n; r++) {
        if (g[r][c] == g[r - 1][c]) {
          run++;
        } else {
          if (run >= 5) pen += run - 2;
          run = 1;
        }
      }
      if (run >= 5) pen += run - 2;
    }
    for (var r = 0; r < n - 1; r++) {
      for (var c = 0; c < n - 1; c++) {
        final v = g[r][c];
        if (v == g[r][c + 1] && v == g[r + 1][c] && v == g[r + 1][c + 1]) pen += 3;
      }
    }
    return pen;
  }

  var best = applyMask(0);
  var bestScore = score(best);
  for (var m = 1; m < 8; m++) {
    final g = applyMask(m);
    final sc = score(g);
    if (sc < bestScore) {
      bestScore = sc;
      best = g;
    }
  }
  return best;
}

class QrCodeWidget extends StatelessWidget {
  final String data;
  final double size;
  const QrCodeWidget({super.key, required this.data, this.size = 164});

  @override
  Widget build(BuildContext context) {
    final matrix = buildQrMatrix(data);
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: CustomPaint(painter: _QrPainter(matrix)),
    );
  }
}

class _QrPainter extends CustomPainter {
  final List<List<int>> matrix;
  _QrPainter(this.matrix);

  @override
  void paint(Canvas canvas, Size size) {
    final n = matrix.length;
    final cell = size.width / n;
    final paint = Paint()..color = const Color(0xFF0F172A);
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        if (matrix[r][c] == 1) {
          canvas.drawRect(
            Rect.fromLTWH(c * cell, r * cell, cell + 0.35, cell + 0.35),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) => oldDelegate.matrix != matrix;
}

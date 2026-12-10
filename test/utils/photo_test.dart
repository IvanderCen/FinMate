import 'dart:convert';

import 'package:finmate/utils/photo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('null atau kosong -> null', () {
    expect(decodePhoto(null), isNull);
    expect(decodePhoto(''), isNull);
  });

  test('base64 valid diubah menjadi byte', () {
    expect(decodePhoto(base64Encode([1, 2, 3])), [1, 2, 3]);
  });

  test('base64 rusak -> null, tidak melempar', () {
    expect(decodePhoto('%%bukan-base64%%'), isNull);
  });
}

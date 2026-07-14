import 'dart:typed_data';

class ProtoDecoder {
  final Uint8List _bytes;
  int _pos = 0;

  ProtoDecoder(this._bytes);

  bool get hasMore => _pos < _bytes.length;

  int readVarint() {
    int result = 0;
    int shift = 0;
    while (_pos < _bytes.length && shift < 64) {
      final b = _bytes[_pos++];
      if (shift < 63) {
        result |= (b & 0x7F) << shift;
      }
      if (b & 0x80 == 0) break;
      shift += 7;
    }
    return result;
  }

  (int fieldNum, int wireType) readTag() {
    final tag = readVarint();
    return (tag >> 3, tag & 0x07);
  }

  Uint8List readBytes() {
    final len = readVarint();
    if (len < 0 || _pos + len > _bytes.length) {
      _pos = _bytes.length;
      return Uint8List(0);
    }
    final result = Uint8List.sublistView(_bytes, _pos, _pos + len);
    _pos += len;
    return result;
  }

  String readString() => String.fromCharCodes(readBytes());

  void skip(int wireType) {
    switch (wireType) {
      case 0:
        readVarint();
      case 1:
        _pos += 8;
      case 2:
        final len = readVarint();
        _pos += len;
      case 5:
        _pos += 4;
    }
  }
}

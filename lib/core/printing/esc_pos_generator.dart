import 'dart:convert';
import 'dart:typed_data';

/// ESC/POS command generator for thermal printers
class EscPosGenerator {
  final List<int> _buffer = [];

  // Paper width in characters (80mm paper = ~48 chars, 58mm = ~32 chars)
  final int paperWidth;

  EscPosGenerator({this.paperWidth = 48});

  /// Initialize printer
  EscPosGenerator initialize() {
    _buffer.addAll([0x1B, 0x40]); // ESC @
    return this;
  }

  /// Reset printer
  EscPosGenerator reset() {
    _buffer.addAll([0x1B, 0x40]); // ESC @
    return this;
  }

  /// Set text alignment
  EscPosGenerator align(TextAlign align) {
    int value;
    switch (align) {
      case TextAlign.left:
        value = 0;
        break;
      case TextAlign.center:
        value = 1;
        break;
      case TextAlign.right:
        value = 2;
        break;
    }
    _buffer.addAll([0x1B, 0x61, value]); // ESC a n
    return this;
  }

  /// Set text bold
  EscPosGenerator bold(bool enable) {
    _buffer.addAll([0x1B, 0x45, enable ? 1 : 0]); // ESC E n
    return this;
  }

  /// Set text underline
  EscPosGenerator underline(bool enable) {
    _buffer.addAll([0x1B, 0x2D, enable ? 1 : 0]); // ESC - n
    return this;
  }

  /// Set font size
  EscPosGenerator fontSize(FontSize size) {
    int value;
    switch (size) {
      case FontSize.normal:
        value = 0x00;
        break;
      case FontSize.double:
        value = 0x11;
        break;
      case FontSize.doubleWidth:
        value = 0x10;
        break;
      case FontSize.doubleHeight:
        value = 0x01;
        break;
    }
    _buffer.addAll([0x1D, 0x21, value]); // GS ! n
    return this;
  }

  /// Print text
  EscPosGenerator text(String text) {
    _buffer.addAll(utf8.encode(text));
    return this;
  }

  /// Print text with newline
  EscPosGenerator textLn(String text) {
    _buffer.addAll(utf8.encode(text));
    _buffer.add(0x0A); // Line feed
    return this;
  }

  /// Print empty line
  EscPosGenerator emptyLine([int count = 1]) {
    for (var i = 0; i < count; i++) {
      _buffer.add(0x0A);
    }
    return this;
  }

  /// Print horizontal line
  EscPosGenerator hr({String char = '-'}) {
    final line = char * paperWidth;
    return textLn(line);
  }

  /// Print two columns (left and right aligned)
  EscPosGenerator row(String left, String right) {
    final totalLen = paperWidth;
    final leftLen = left.length;
    final rightLen = right.length;
    final spaceLen = totalLen - leftLen - rightLen;

    if (spaceLen <= 0) {
      // Text too long, print on separate lines
      textLn(left);
      align(TextAlign.right);
      textLn(right);
      align(TextAlign.left);
    } else {
      final spaces = ' ' * spaceLen;
      textLn('$left$spaces$right');
    }
    return this;
  }

  /// Print three columns
  EscPosGenerator row3(String left, String center, String right) {
    final totalLen = paperWidth;
    final leftLen = left.length;
    final centerLen = center.length;
    final rightLen = right.length;
    final totalContent = leftLen + centerLen + rightLen;

    if (totalContent >= totalLen - 2) {
      // Too long, print simplified
      row(left, right);
    } else {
      final remainingSpace = totalLen - totalContent;
      final leftSpace = remainingSpace ~/ 2;
      final rightSpace = remainingSpace - leftSpace;
      textLn('$left${' ' * leftSpace}$center${' ' * rightSpace}$right');
    }
    return this;
  }

  /// Print key-value pair
  EscPosGenerator keyValue(String key, String value, {String separator = ':'}) {
    return row('$key$separator', value);
  }

  /// Cut paper (full cut)
  EscPosGenerator cut() {
    _buffer.addAll([0x1D, 0x56, 0x00]); // GS V 0
    return this;
  }

  /// Cut paper (partial cut)
  EscPosGenerator partialCut() {
    _buffer.addAll([0x1D, 0x56, 0x01]); // GS V 1
    return this;
  }

  /// Feed paper (n lines)
  EscPosGenerator feed(int lines) {
    _buffer.addAll([0x1B, 0x64, lines]); // ESC d n
    return this;
  }

  /// Beep
  EscPosGenerator beep({int times = 1, int duration = 2}) {
    _buffer.addAll([0x1B, 0x42, times, duration]); // ESC B n t
    return this;
  }

  /// Print header (centered, bold, large)
  EscPosGenerator header(String text) {
    return align(TextAlign.center)
        .bold(true)
        .fontSize(FontSize.double)
        .textLn(text)
        .fontSize(FontSize.normal)
        .bold(false)
        .align(TextAlign.left);
  }

  /// Print subheader (centered, bold)
  EscPosGenerator subheader(String text) {
    return align(TextAlign.center).bold(true).textLn(text).bold(false).align(TextAlign.left);
  }

  /// Print footer
  EscPosGenerator footer(String text) {
    return align(TextAlign.center).textLn(text).align(TextAlign.left);
  }

  /// Print amount (right aligned, bold)
  EscPosGenerator amount(String label, String amount) {
    return bold(true).row(label, amount).bold(false);
  }

  /// Get bytes and clear buffer
  List<int> build() {
    final bytes = List<int>.from(_buffer);
    _buffer.clear();
    return bytes;
  }

  /// Get bytes as Uint8List
  Uint8List buildBytes() {
    return Uint8List.fromList(build());
  }
}

/// Text alignment
enum TextAlign {
  left,
  center,
  right,
}

/// Font size
enum FontSize {
  normal,
  double,
  doubleWidth,
  doubleHeight,
}

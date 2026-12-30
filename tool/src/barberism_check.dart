part of '../lint_invariants.dart';

void _checkBarberism(Directory root, List<String> out) {
  for (final dirName in const ['contracts', 'packages', 'tool']) {
    _scanDartFiles(Directory('${root.path}/$dirName'), (file, content) {
      final rel = _rel(root, file).replaceAll('\\', '/');
      if (rel.contains('/test/')) return;
      _auditSingleFileBarberism(rel, content, out);
    });
  }
}

void _auditSingleFileBarberism(String rel, String content, List<String> out) {
  final lines = content.split('\n');
  final codeLines = lines
      .where((l) => l.trim().isNotEmpty && !l.trimLeft().startsWith('//'))
      .length;
  if (codeLines > 400) {
    out.add('INV-08 ($rel): $codeLines code lines exceeds limit 400.');
  }
  final imports = RegExp(
    r'^import\s+',
    multiLine: true,
  ).allMatches(content).length;
  if (imports > 15) {
    out.add('INV-08 ($rel): $imports imports exceeds limit 15.');
  }
  _checkCommentNoise(rel, lines, out);
  _checkFunctionShapes(rel, lines, out);
}

void _checkCommentNoise(String rel, List<String> lines, List<String> out) {
  final banner = RegExp(r'={8,}|-{8,}|#{8,}|~{8,}|\*{8,}');
  final marker = RegExp(
    r'\b(TO'
    'DO|FIX'
    'ME)\b',
  );
  for (var i = 0; i < lines.length; i++) {
    final trimmed = lines[i].trimLeft();
    if (!trimmed.startsWith('//') && !trimmed.startsWith('*')) continue;
    if (banner.hasMatch(trimmed)) {
      out.add('INV-08 ($rel:${i + 1}): remove decorative comment banner.');
    }
    if (marker.hasMatch(trimmed)) {
      out.add('INV-08 ($rel:${i + 1}): resolve marker before merge.');
    }
  }
}

void _checkFunctionShapes(String rel, List<String> lines, List<String> out) {
  final fnHeader = RegExp(
    r'^(?:\s{0,2})(?:[A-Z][A-Za-z0-9_<>,\?\s\(\):]+\s+|void\s+|bool\s+|'
    r'int\s+|double\s+|String\??\s+|Uri\s+|Future<[^>]+>\s+|static\s+)+'
    r'([_a-z][A-Za-z0-9_]*)\s*(?:<[^>]+>)?\s*\(',
  );
  final skip = RegExp(
    r'^(if|for|while|switch|return|throw|class|enum|final|sealed)\b',
  );
  for (var i = 0; i < lines.length; i++) {
    final trimmed = lines[i].trimLeft();
    if (trimmed.startsWith('//') || skip.hasMatch(trimmed)) continue;
    final match = fnHeader.firstMatch(lines[i]);
    if (match == null) continue;
    final shape = _measureCallable(lines, i);
    final name = match.group(1)!;
    if (shape.lines > 60) {
      out.add(
        'INV-08 ($rel:${i + 1}): "$name" is ${shape.lines} lines (max 60).',
      );
    }
    if (shape.maxNesting > 4) {
      out.add(
        'INV-08 ($rel:${i + 1}): "$name" nesting ${shape.maxNesting} exceeds 4.',
      );
    }
  }
}

({int lines, int maxNesting}) _measureCallable(List<String> lines, int start) {
  var paren = 0;
  var bracket = 0;
  var brace = 0;
  var maxBrace = 0;
  for (var j = start; j < lines.length; j++) {
    final clean = _stripLiteralsAndComments(lines[j]);
    paren += _delta(clean, '(', ')');
    bracket += _delta(clean, '[', ']');
    brace += _delta(clean, '{', '}');
    if (brace > maxBrace) maxBrace = brace;
    final balanced = paren <= 0 && bracket <= 0 && brace <= 0;
    final right = clean.trimRight();
    final ends = right.endsWith(';') || right.endsWith('}');
    if (balanced &&
        ends &&
        (j > start || (brace == 0 && right.endsWith(';')))) {
      final nesting = maxBrace > 1 ? maxBrace - 1 : 0;
      return (lines: j - start + 1, maxNesting: nesting);
    }
  }
  final nesting = maxBrace > 1 ? maxBrace - 1 : 0;
  return (lines: lines.length - start, maxNesting: nesting);
}

String _stripLiteralsAndComments(String line) {
  final out = StringBuffer();
  var quote = '';
  var raw = false;
  for (var i = 0; i < line.length; i++) {
    final ch = line[i];
    if (quote.isEmpty) {
      if (ch == '/' && i + 1 < line.length && line[i + 1] == '/') break;
      if (ch == "'" || ch == '"') {
        quote = ch;
        raw = i > 0 && line[i - 1] == 'r';
      } else {
        out.write(ch);
      }
    } else if (!raw && ch == r'\') {
      i++;
    } else if (ch == quote) {
      quote = '';
    }
  }
  return out.toString();
}

int _delta(String line, String open, String close) {
  var count = 0;
  for (var i = 0; i < line.length; i++) {
    if (line[i] == open) count++;
    if (line[i] == close) count--;
  }
  return count;
}

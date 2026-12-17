/// A minimal unified diff (LCS based) for comparing a local file with the
/// registry's version. Files are small; quadratic time is fine.
String unifiedDiff(String a, String b, {String fromLabel = 'a', String toLabel = 'b', int context = 3}) {
  final x = a.split('\n');
  final y = b.split('\n');
  final n = x.length, m = y.length;
  final lcs = List.generate(n + 1, (_) => List<int>.filled(m + 1, 0));
  for (var i = n - 1; i >= 0; i--) {
    for (var j = m - 1; j >= 0; j--) {
      lcs[i][j] = x[i] == y[j] ? lcs[i + 1][j + 1] + 1 : (lcs[i + 1][j] >= lcs[i][j + 1] ? lcs[i + 1][j] : lcs[i][j + 1]);
    }
  }
  // Edit script: (' ' | '-' | '+', line, oldIndex, newIndex).
  final ops = <(String, String, int, int)>[];
  var i = 0, j = 0;
  while (i < n && j < m) {
    if (x[i] == y[j]) {
      ops.add((' ', x[i], i++, j++));
    } else if (lcs[i + 1][j] >= lcs[i][j + 1]) {
      ops.add(('-', x[i], i++, j));
    } else {
      ops.add(('+', y[j], i, j++));
    }
  }
  while (i < n) {
    ops.add(('-', x[i], i++, j));
  }
  while (j < m) {
    ops.add(('+', y[j], i, j++));
  }
  if (ops.every((o) => o.$1 == ' ')) return '';

  final out = StringBuffer('--- $fromLabel\n+++ $toLabel\n');
  var k = 0;
  while (k < ops.length) {
    if (ops[k].$1 == ' ') {
      k++;
      continue;
    }
    // A hunk: changes plus `context` lines around, merging nearby changes.
    var start = k - context < 0 ? 0 : k - context;
    var end = k;
    while (end < ops.length) {
      if (ops[end].$1 != ' ') {
        end++;
        continue;
      }
      var run = end;
      while (run < ops.length && ops[run].$1 == ' ') {
        run++;
      }
      if (run < ops.length && run - end <= context * 2) {
        end = run;
      } else {
        end = (end + context) > ops.length ? ops.length : end + context;
        break;
      }
    }
    final hunk = ops.sublist(start, end);
    final oldLen = hunk.where((o) => o.$1 != '+').length;
    final newLen = hunk.where((o) => o.$1 != '-').length;
    out.writeln('@@ -${hunk.first.$3 + 1},$oldLen +${hunk.first.$4 + 1},$newLen @@');
    for (final o in hunk) {
      out.writeln('${o.$1}${o.$2}');
    }
    k = end;
    start = end;
  }
  return out.toString();
}

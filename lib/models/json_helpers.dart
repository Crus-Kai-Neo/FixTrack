/// Small helpers so the app can read the backend's JSON safely.
/// They try several possible key names and never crash on missing values.

Object? pick(Map<String, dynamic> j, List<String> keys) {
  for (final k in keys) {
    final v = j[k];
    if (v != null) return v;
  }
  return null;
}

String str(Map<String, dynamic> j, List<String> keys, [String fallback = '']) {
  final v = pick(j, keys);
  return v == null ? fallback : v.toString();
}

String? strOrNull(Map<String, dynamic> j, List<String> keys) {
  final v = pick(j, keys);
  if (v == null) return null;
  final s = v.toString();
  return s.isEmpty ? null : s;
}

int? intOrNull(Map<String, dynamic> j, List<String> keys) {
  final v = pick(j, keys);
  if (v == null) return null;
  if (v is num) return v.round();
  final n = num.tryParse(v.toString());
  return n?.round();
}

DateTime? dateOrNull(Map<String, dynamic> j, List<String> keys) {
  final v = pick(j, keys);
  if (v == null) return null;
  return DateTime.tryParse(v.toString())?.toLocal();
}

bool boolValue(Map<String, dynamic> j, List<String> keys) {
  final v = pick(j, keys);
  if (v is bool) return v;
  if (v is num) return v != 0;
  if (v is String) return v.toLowerCase() == 'true' || v == '1';
  return false;
}

/// Sends numeric ids as numbers and anything else as text.
Object idValue(String id) => int.tryParse(id) ?? id;

List<Map<String, dynamic>> asMapList(Object? data) {
  if (data is! List) return [];
  final out = <Map<String, dynamic>>[];
  for (final e in data) {
    if (e is Map) out.add(Map<String, dynamic>.from(e));
  }
  return out;
}

/// If the backend sends a date for the estimated time, show it as yyyy-mm-dd.
/// Plain text such as "2 days" is kept as it is.
String prettyTime(String s) {
  final looksLikeDate = s.length >= 10 && s[4] == '-' && s[7] == '-';
  final d = looksLikeDate ? DateTime.tryParse(s) : null;
  if (d == null) return s;
  final l = d.toLocal();
  final mm = l.month.toString().padLeft(2, '0');
  final dd = l.day.toString().padLeft(2, '0');
  return '${l.year}-$mm-$dd';
}

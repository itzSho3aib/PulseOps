/// Turns an account identifier into a name a person would expect to see.
///
/// Demo and fallback sessions often carry the email local part as the name
/// ("patient.sara"), or an identifier with dots/underscores. Showing that in
/// the profile and the account sheet reads like a bug, so:
///  - the demo patient account keeps its proper demo name,
///  - role prefixes (patient./doctor./nurse. ...) are dropped,
///  - separators become spaces and each word is capitalised.
String displayNameFor(String rawName, String email) {
  final raw = rawName.trim();
  final local = email.trim().toLowerCase().split('@').first;

  final looksLikeIdentifier = raw.isEmpty ||
      raw.toLowerCase() == local ||
      (!raw.contains(' ') && (raw.contains('.') || raw.contains('_')));

  if (!looksLikeIdentifier) return raw;

  // The seeded demo patient is سارة أحمد everywhere else in the demo data.
  if (local == 'patient.sara' || local == 'sara') return 'سارة أحمد';

  var s = raw.isEmpty ? local : raw;
  s = s.replaceAll(RegExp(r'[._\-]+'), ' ').trim();
  s = s.replaceFirst(
    RegExp(r'^(patient|doctor|dr|nurse|admin|reception|receptionist|manager|sysadmin)\s+',
        caseSensitive: false),
    '',
  );
  if (s.trim().isEmpty) s = local;
  return s
      .split(' ')
      .where((w) => w.isNotEmpty)
      .map((w) => w[0].toUpperCase() + w.substring(1))
      .join(' ');
}

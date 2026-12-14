/// "Budi Santoso, S.Pd." -> "Budi Santoso"
String displayNameOf(String name) => name.split(',').first.trim();

/// "Budi Santoso, S.Pd." -> "BS"
String initialsOf(String name) {
  final parts = displayNameOf(name)
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  final second = parts.length > 1 ? parts[1][0] : '';
  return (parts.first[0] + second).toUpperCase();
}
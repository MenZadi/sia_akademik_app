class MasterClass {
  const MasterClass({required this.id, required this.name});

  /// Kosong = data baru.
  final String id;
  final String name;

  factory MasterClass.fromJson(Map<String, dynamic> j) =>
      MasterClass(id: j['id'].toString(), name: j['name'] as String);
  Map<String, dynamic> toJson() => {'name': name};
}

class MasterSubject {
  const MasterSubject({required this.id, required this.name});
  final String id;
  final String name;

  factory MasterSubject.fromJson(Map<String, dynamic> j) =>
      MasterSubject(id: j['id'].toString(), name: j['name'] as String);
  Map<String, dynamic> toJson() => {'name': name};
}

class MasterStudent {
  const MasterStudent({
    required this.id,
    required this.nis,
    required this.name,
    required this.classId,
    required this.parentName,
    required this.parentPhone,
  });

  final String id;
  final String nis;
  final String name;
  final String classId;
  final String parentName;
  final String parentPhone;

  factory MasterStudent.fromJson(Map<String, dynamic> j) => MasterStudent(
    id: j['id'].toString(),
    nis: j['nis'].toString(),
    name: j['name'] as String,
    classId: j['classId'].toString(),
    parentName: j['parentName'] as String? ?? '',
    parentPhone: j['parentPhone'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'nis': nis,
    'name': name,
    'classId': classId,
    'parentName': parentName,
    'parentPhone': parentPhone,
  };
}

/// Pesan aman ditampilkan langsung ke admin (misalnya NIS ganda).
class MasterException implements Exception {
  const MasterException(this.message);
  final String message;
}
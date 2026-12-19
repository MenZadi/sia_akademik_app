import '../domain/master_models.dart';
import 'master_repository.dart';
import 'mock_schedule_admin_repository.dart';

class MockMasterRepository implements MasterRepository {
  static const _names = [
    'Ahmad Fauzi', 'Aisyah Putri', 'Bagas Pratama', 'Citra Lestari',
    'Dimas Saputra', 'Eka Wulandari', 'Farhan Maulana', 'Gita Permata',
    'Hendra Kusuma', 'Indah Safitri', 'Joko Susilo', 'Kirana Dewi',
    'Lutfi Hakim', 'Maya Anggraini',
  ];

  /// static agar perubahan bertahan selama aplikasi berjalan.
  static final List<MasterClass> _classes = [
    const MasterClass(id: 'c1', name: 'X IPA 1'),
    const MasterClass(id: 'c2', name: 'X IPA 2'),
    const MasterClass(id: 'c3', name: 'XI IPS 2'),
    const MasterClass(id: 'c4', name: 'XII IPA 3'),
  ];

  static final List<MasterSubject> _subjects = [
    const MasterSubject(id: 'm1', name: 'Matematika'),
    const MasterSubject(id: 'm2', name: 'Ekonomi'),
    const MasterSubject(id: 'm3', name: 'Matematika Lanjut'),
    const MasterSubject(id: 'm4', name: 'Bahasa Indonesia'),
    const MasterSubject(id: 'm5', name: 'Fisika'),
  ];

  static final List<MasterStudent> _students = _seedStudents();
  static int _seq = 100;

  static List<MasterStudent> _seedStudents() {
    final out = <MasterStudent>[];
    for (var ci = 0; ci < _classes.length; ci++) {
      for (var i = 0; i < _names.length; i++) {
        final name = _names[(i + ci * 3) % _names.length];
        out.add(MasterStudent(
          // Kelas pertama memakai id st0..st13 agar cocok dengan data riwayat.
          id: ci == 0 ? 'st$i' : 'st${ci}_$i',
          nis: '2024${1001 + ci * 100 + i}',
          name: name,
          classId: _classes[ci].id,
          parentName: 'Orang tua ${name.split(' ').first}',
          parentPhone: '08123${400000 + ci * 100 + i}',
        ));
      }
    }
    return out;
  }

  // ---- Dibaca langsung oleh mock lain (Jadwal, Absensi, Kelas guru) ----
  static List<MasterClass> classes() => List.of(_classes);
  static List<MasterSubject> subjects() => List.of(_subjects);
  static List<MasterStudent> studentsOf(String classId) =>
      _students.where((s) => s.classId == classId).toList()
        ..sort((a, b) => a.name.compareTo(b.name));

  // ---- Repository ----
  @override
  Future<List<MasterClass>> getClasses() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return classes();
  }

  @override
  Future<List<MasterSubject>> getSubjects() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return subjects();
  }

  @override
  Future<List<MasterStudent>> getStudents() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return List.of(_students);
  }

  @override
  Future<void> saveClass(MasterClass c) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final name = c.name.trim();
    if (_classes.any(
            (e) => e.id != c.id && e.name.toLowerCase() == name.toLowerCase())) {
      throw const MasterException('Nama kelas sudah ada.');
    }
    final i = _classes.indexWhere((e) => e.id == c.id);
    if (i >= 0) {
      _classes[i] = MasterClass(id: c.id, name: name);
    } else {
      _classes.add(MasterClass(id: 'c${_seq++}', name: name));
    }
  }

  @override
  Future<void> deleteClass(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (_students.any((s) => s.classId == id)) {
      throw const MasterException(
          'Kelas masih memiliki siswa. Pindahkan atau hapus siswanya dulu.');
    }
    if (MockScheduleAdminRepository.allSlots()
        .any((s) => s.classItem.id == id)) {
      throw const MasterException(
          'Kelas masih dipakai di Jadwal Mengajar. Hapus jadwalnya dulu.');
    }
    _classes.removeWhere((e) => e.id == id);
  }

  @override
  Future<void> saveSubject(MasterSubject s) async {
    await Future.delayed(const Duration(milliseconds: 300));
    final name = s.name.trim();
    if (_subjects.any(
            (e) => e.id != s.id && e.name.toLowerCase() == name.toLowerCase())) {
      throw const MasterException('Nama mata pelajaran sudah ada.');
    }
    final i = _subjects.indexWhere((e) => e.id == s.id);
    if (i >= 0) {
      _subjects[i] = MasterSubject(id: s.id, name: name);
    } else {
      _subjects.add(MasterSubject(id: 'm${_seq++}', name: name));
    }
  }

  @override
  Future<void> deleteSubject(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (MockScheduleAdminRepository.allSlots()
        .any((s) => s.subject.id == id)) {
      throw const MasterException(
          'Mata pelajaran masih dipakai di Jadwal Mengajar. Hapus jadwalnya dulu.');
    }
    _subjects.removeWhere((e) => e.id == id);
  }

  @override
  Future<void> saveStudent(MasterStudent s) async {
    await Future.delayed(const Duration(milliseconds: 400));
    if (_students.any((e) => e.id != s.id && e.nis == s.nis)) {
      throw const MasterException('NIS sudah dipakai siswa lain.');
    }
    final i = _students.indexWhere((e) => e.id == s.id);
    if (i >= 0) {
      _students[i] = s;
    } else {
      _students.add(MasterStudent(
        id: 'st${_seq++}',
        nis: s.nis,
        name: s.name,
        classId: s.classId,
        parentName: s.parentName,
        parentPhone: s.parentPhone,
      ));
    }
  }

  @override
  Future<void> deleteStudent(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _students.removeWhere((e) => e.id == id);
  }
}
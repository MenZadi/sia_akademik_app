import '../domain/schedule_models.dart';
import 'schedule_admin_repository.dart';

class MockScheduleAdminRepository implements ScheduleAdminRepository {
  static const _teachers = [
    RefItem('u1', 'Budi Santoso, S.Pd.'),
    RefItem('u5', 'Siti Aminah, S.E.'),
    RefItem('u6', 'Dedi Kurniawan, M.Pd.'),
    RefItem('u7', 'Rina Marlina, S.Si.'),
  ];
  static const _classes = [
    RefItem('c1', 'X IPA 1'),
    RefItem('c2', 'X IPA 2'),
    RefItem('c3', 'XI IPS 2'),
    RefItem('c4', 'XII IPA 3'),
  ];
  static const _subjects = [
    RefItem('m1', 'Matematika'),
    RefItem('m2', 'Ekonomi'),
    RefItem('m3', 'Matematika Lanjut'),
    RefItem('m4', 'Bahasa Indonesia'),
    RefItem('m5', 'Fisika'),
  ];

  /// static agar perubahan tetap ada selama aplikasi berjalan.
  static final List<ScheduleSlot> _slots = [
    const ScheduleSlot(
        id: 'k1', teacher: RefItem('u1', 'Budi Santoso, S.Pd.'),
        classItem: RefItem('c1', 'X IPA 1'), subject: RefItem('m1', 'Matematika'),
        day: 1, startMin: 7 * 60, endMin: 7 * 60 + 45, room: 'R. 101'),
    const ScheduleSlot(
        id: 'k2', teacher: RefItem('u5', 'Siti Aminah, S.E.'),
        classItem: RefItem('c3', 'XI IPS 2'), subject: RefItem('m2', 'Ekonomi'),
        day: 1, startMin: 7 * 60, endMin: 7 * 60 + 45, room: 'R. 204'),
    const ScheduleSlot(
        id: 'k3', teacher: RefItem('u1', 'Budi Santoso, S.Pd.'),
        classItem: RefItem('c4', 'XII IPA 3'), subject: RefItem('m3', 'Matematika Lanjut'),
        day: 1, startMin: 8 * 60, endMin: 8 * 60 + 45, room: 'Lab. Komputer'),
    const ScheduleSlot(
        id: 'k4', teacher: RefItem('u6', 'Dedi Kurniawan, M.Pd.'),
        classItem: RefItem('c1', 'X IPA 1'), subject: RefItem('m4', 'Bahasa Indonesia'),
        day: 2, startMin: 7 * 60 + 45, endMin: 8 * 60 + 30, room: 'R. 101'),
    const ScheduleSlot(
        id: 'k5', teacher: RefItem('u7', 'Rina Marlina, S.Si.'),
        classItem: RefItem('c2', 'X IPA 2'), subject: RefItem('m5', 'Fisika'),
        day: 3, startMin: 9 * 60, endMin: 9 * 60 + 45, room: 'Lab. Fisika'),
  ];
  static int _seq = 100;

  @override
  Future<ScheduleOptions> getOptions() async => const ScheduleOptions(
    teachers: _teachers,
    classes: _classes,
    subjects: _subjects,
  );

  @override
  Future<List<ScheduleSlot>> getSlots() async {
    await Future.delayed(const Duration(milliseconds: 400));
    return List.of(_slots);
  }

  @override
  Future<void> save(ScheduleSlot slot) async {
    await Future.delayed(const Duration(milliseconds: 500));

    for (final o in _slots) {
      if (o.id == slot.id || o.day != slot.day) continue;
      final overlap = o.startMin < slot.endMin && slot.startMin < o.endMin;
      if (!overlap) continue;
      final time = '${fmtMin(o.startMin)}–${fmtMin(o.endMin)}';
      if (o.teacher.id == slot.teacher.id) {
        throw ScheduleConflictException(
            '${o.teacher.name} sudah mengajar ${o.subject.name} di '
                '${o.classItem.name} pada $time.');
      }
      if (o.classItem.id == slot.classItem.id) {
        throw ScheduleConflictException(
            'Kelas ${o.classItem.name} sudah punya jadwal ${o.subject.name} '
                '(${o.teacher.name}) pada $time.');
      }
    }

    final i = _slots.indexWhere((e) => e.id == slot.id);
    if (i >= 0) {
      _slots[i] = slot;
    } else {
      _slots.add(slot.withId('k${_seq++}'));
    }
  }

  @override
  Future<void> delete(String id) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _slots.removeWhere((e) => e.id == id);
  }
}
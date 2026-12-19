import 'package:sia_akademik/features/auth/data/mock_auth_repository.dart';
import 'package:sia_akademik/shared/models/enums.dart';
import '../domain/schedule_models.dart';
import 'schedule_admin_repository.dart';
import 'mock_master_repository.dart';

class MockScheduleAdminRepository implements ScheduleAdminRepository {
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

  static const _budi = RefItem('u1', 'Budi Santoso, S.Pd.');
  static const _fajar = RefItem('u10', 'Fajar Nugroho, S.Pd.');

  /// static agar perubahan tetap ada selama aplikasi berjalan.
  static final List<ScheduleSlot> _slots = _seed();
  static int _seq = 100;

  static List<ScheduleSlot> _seed() {
    final list = <ScheduleSlot>[
      const ScheduleSlot(
          id: 'k1', teacher: _budi, classItem: RefItem('c1', 'X IPA 1'),
          subject: RefItem('m1', 'Matematika'),
          day: 1, startMin: 420, endMin: 465, room: 'R. 101'),
      const ScheduleSlot(
          id: 'k2', teacher: _fajar, classItem: RefItem('c3', 'XI IPS 2'),
          subject: RefItem('m2', 'Ekonomi'),
          day: 1, startMin: 420, endMin: 465, room: 'R. 204'),
      const ScheduleSlot(
          id: 'k3', teacher: _budi, classItem: RefItem('c4', 'XII IPA 3'),
          subject: RefItem('m3', 'Matematika Lanjut'),
          day: 1, startMin: 480, endMin: 525, room: 'Lab. Komputer'),
      const ScheduleSlot(
          id: 'k4', teacher: _fajar, classItem: RefItem('c1', 'X IPA 1'),
          subject: RefItem('m4', 'Bahasa Indonesia'),
          day: 2, startMin: 465, endMin: 510, room: 'R. 101'),
      const ScheduleSlot(
          id: 'k5', teacher: _fajar, classItem: RefItem('c2', 'X IPA 2'),
          subject: RefItem('m5', 'Fisika'),
          day: 3, startMin: 540, endMin: 585, room: 'Lab. Fisika'),
    ];

    // Data demo: jadwal Budi hari ini relatif terhadap jam sekarang,
    // agar status dan alert 15 menit bisa dites kapan saja. Hanya mock.
    final now = DateTime.now();
    if (now.weekday <= 6) {
      final base = now.hour * 60 + now.minute;
      void demo(String id, int cls, int subj, String room, int from, int to) {
        final start = base + from;
        final end = base + to;
        if (start < 0 || end > 24 * 60 - 1) return; // lewat tengah malam
        list.add(ScheduleSlot(
          id: id,
          teacher: _budi,
          classItem: _classes[cls],
          subject: _subjects[subj],
          day: now.weekday,
          startMin: start,
          endMin: end,
          room: room,
        ));
      }

      demo('d1', 0, 0, 'R. 101', -135, -90);
      demo('d2', 2, 1, 'R. 204', -45, 10);
      demo('d3', 3, 2, 'Lab. Komputer', 16, 61);
      demo('d4', 1, 0, 'R. 102', 130, 175);
    }
    return list;
  }

  /// Dipakai mock lain (Beranda guru dan Absensi).
  static List<ScheduleSlot> allSlots() => List.of(_slots);

  @override
  Future<ScheduleOptions> getOptions() async {
    // Hanya guru yang sudah disetujui yang boleh dipilih.
    final teachers = [
      for (final a in MockAuthRepository.accounts())
        if (!a.user.isAdmin && a.user.status == AccountStatus.approved)
          RefItem(a.user.id, a.user.name),
    ];
    return ScheduleOptions(
      teachers: teachers,
      classes: [
        for (final c in MockMasterRepository.classes()) RefItem(c.id, c.name)
      ],
      subjects: [
        for (final s in MockMasterRepository.subjects()) RefItem(s.id, s.name)
      ],
    );
  }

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
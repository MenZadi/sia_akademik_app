import 'package:sia_akademik/features/admin/data/mock_master_repository.dart';
import 'package:sia_akademik/features/admin/data/mock_schedule_admin_repository.dart';
import 'package:sia_akademik/shared/models/enums.dart';
import '../domain/attendance_models.dart';
import '../domain/submitted_attendance.dart';
import 'attendance_repository.dart';

class MockAttendanceRepository implements AttendanceRepository {
  /// Sesi yang sudah diabsen hari ini (agar Beranda ikut berubah).
  /// 'd1' = sesi demo pertama, sudah diabsen sejak awal.
  static final Set<String> submittedIds = {'d1'};

  static const _names = [
    'Ahmad Fauzi', 'Aisyah Putri', 'Bagas Pratama', 'Citra Lestari',
    'Dimas Saputra', 'Eka Wulandari', 'Farhan Maulana', 'Gita Permata',
    'Hendra Kusuma', 'Indah Safitri', 'Joko Susilo', 'Kirana Dewi',
    'Lutfi Hakim', 'Maya Anggraini',
  ];

  /// Siswa sebuah kelas, dibaca dari Data Master.
  static List<Student> _studentsOf(String classId) => [
    for (final s in MockMasterRepository.studentsOf(classId))
      Student(id: s.id, nis: s.nis, name: s.name),
  ];

  /// Hanya untuk seed riwayat awal.
  static final List<Student> _students = [
    for (var i = 0; i < _names.length; i++)
      Student(id: 'st$i', nis: '2024${1001 + i}', name: _names[i]),
  ];

  static int _seq = 100;

  /// Riwayat absensi (static agar bertahan selama aplikasi berjalan).
  static final List<SubmittedAttendance> history = _seed();

  /// Permintaan perubahan dari guru, menunggu diproses admin.
  static final List<ChangeRequest> changeRequests = [
    ChangeRequest(
      id: 'r0',
      attendanceId: 'h3',
      reason: 'Indah Safitri seharusnya Sakit (surat dokter sudah diterima), '
          'bukan Alfa.',
      createdAt: DateTime.now().subtract(const Duration(hours: 3)),
    ),
  ];

  static List<SubmittedAttendance> _seed() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    List<AttendanceRecord> records(Map<int, (AttendanceStatus, String)> ex) {
      final out = <AttendanceRecord>[];
      for (var i = 0; i < _students.length; i++) {
        final e = ex[i];
        out.add(e == null
            ? AttendanceRecord(studentId: _students[i].id)
            : AttendanceRecord(
            studentId: _students[i].id, status: e.$1, note: e.$2));
      }
      return out;
    }

    SubmittedAttendance entry(
        String id,
        String sessionId,
        int daysAgo,
        String cls,
        String subject,
        int start,
        int end,
        Map<int, (AttendanceStatus, String)> ex,
        ) =>
        SubmittedAttendance(
          id: id,
          sessionId: sessionId,
          teacherId: 'u1',
          date: today.subtract(Duration(days: daysAgo)),
          className: cls,
          subjectName: subject,
          startMin: start,
          endMin: end,
          students: _students,
          records: records(ex),
        );

    final list = <SubmittedAttendance>[
      entry('h1', 'k1', 1, 'X IPA 1', 'Matematika', 420, 465, const {
        3: (AttendanceStatus.sick, 'Demam, surat dokter menyusul'),
        6: (AttendanceStatus.late, 'Macet di jalan'),
      }),
      entry('h2', 'k3', 2, 'XII IPA 3', 'Matematika Lanjut', 480, 525,
          const {}),
      entry('h3', 'k1', 5, 'X IPA 1', 'Matematika', 420, 465, const {
        9: (AttendanceStatus.absent, 'Tidak ada kabar dari orang tua'),
      }),
    ];

    // Sesi demo 'd1' sudah diabsen hari ini.
    final d1 =
    MockScheduleAdminRepository.allSlots().where((s) => s.id == 'd1');
    if (d1.isNotEmpty) {
      final s = d1.first;
      list.add(entry('h0', 'd1', 0, s.classItem.name, s.subject.name,
          s.startMin, s.endMin, const {
            5: (AttendanceStatus.permit, 'Acara keluarga'),
          }));
    }
    return list;
  }

  @override
  Future<AttendanceSheet> getSheet(String sessionId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final matches = MockScheduleAdminRepository.allSlots()
        .where((s) => s.id == sessionId);
    if (matches.isEmpty) throw Exception('Sesi tidak ditemukan');
    final slot = matches.first;

    final now = DateTime.now();
    final saved = history
        .where((h) => h.sessionId == sessionId && isSameDay(h.date, now));

    return AttendanceSheet(
      sessionId: sessionId,
      className: slot.classItem.name,
      subjectName: slot.subject.name,
      students: _studentsOf(slot.classItem.id),
      existing: saved.isEmpty
          ? const {}
          : {for (final r in saved.first.records) r.studentId: r},
    );
  }

  @override
  Future<SubmitResult> submit(AttendanceSubmission s) async {
    await Future.delayed(const Duration(milliseconds: 900));
    final slot = MockScheduleAdminRepository.allSlots()
        .firstWhere((e) => e.id == s.sessionId);

    final idx = history.indexWhere(
            (h) => h.sessionId == s.sessionId && isSameDay(h.date, s.date));
    final previous = idx >= 0
        ? {for (final r in history[idx].records) r.studentId: r.status}
        : <String, AttendanceStatus>{};

    final entry = SubmittedAttendance(
      id: idx >= 0 ? history[idx].id : 'h${_seq++}',
      sessionId: s.sessionId,
      teacherId: slot.teacher.id,
      date: s.date,
      className: slot.classItem.name,
      subjectName: slot.subject.name,
      startMin: slot.startMin,
      endMin: slot.endMin,
      students: _studentsOf(slot.classItem.id),
      records: s.records,
    );
    if (idx >= 0) {
      history[idx] = entry;
    } else {
      history.add(entry);
    }
    submittedIds.add(s.sessionId);

    // Saat mengubah, hanya siswa yang statusnya berubah yang diberi notifikasi.
    final notify = s.records
        .where((r) =>
    r.status != AttendanceStatus.present &&
        previous[r.studentId] != r.status)
        .length;
    return SubmitResult(
      savedCount: s.records.length,
      waQueued: s.sendWhatsApp ? notify : 0,
    );
  }
}
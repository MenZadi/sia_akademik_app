import '../domain/attendance_models.dart';
import 'attendance_repository.dart';

class MockAttendanceRepository implements AttendanceRepository {
  static final Set<String> submittedIds = {};

  static const _sessions = {
    's1': ('X IPA 1', 'Matematika'),
    's2': ('XI IPS 2', 'Ekonomi'),
    's3': ('XII IPA 3', 'Matematika Lanjut'),
    's4': ('X IPA 2', 'Matematika'),
  };

  static const _names = [
    'Ahmad Fauzi', 'Aisyah Putri', 'Bagas Pratama', 'Citra Lestari',
    'Dimas Saputra', 'Eka Wulandari', 'Farhan Maulana', 'Gita Permata',
    'Hendra Kusuma', 'Indah Safitri', 'Joko Susilo', 'Kirana Dewi',
    'Lutfi Hakim', 'Maya Anggraini',
  ];

  @override
  Future<AttendanceSheet> getSheet(String sessionId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final info = _sessions[sessionId];
    if (info == null) throw Exception('Sesi tidak ditemukan');
    return AttendanceSheet(
      sessionId: sessionId,
      className: info.$1,
      subjectName: info.$2,
      students: [
        for (var i = 0; i < _names.length; i++)
          Student(
            id: 'st$i',
            nis: '2024${(1001 + i).toString()}',
            name: _names[i],
          ),
      ],
    );
  }

  @override
  Future<SubmitResult> submit(AttendanceSubmission s) async {
    await Future.delayed(const Duration(milliseconds: 900));
    submittedIds.add(s.sessionId);
    final notify = s.records.where((r) => r.status.apiValue != 'present').length;
    return SubmitResult(
      savedCount: s.records.length,
      waQueued: s.sendWhatsApp ? notify : 0,
    );
  }
}
import 'dart:math';

import 'package:intl/intl.dart';
import 'package:sia_akademik/shared/models/enums.dart';
import '../domain/admin_models.dart';
import 'admin_repository.dart';

class MockAdminRepository implements AdminRepository {
  static const _classes = ['X IPA 1', 'X IPA 2', 'XI IPS 2', 'XII IPA 3'];

  static const _names = [
    'Ahmad Fauzi', 'Aisyah Putri', 'Bagas Pratama', 'Citra Lestari',
    'Dimas Saputra', 'Eka Wulandari', 'Farhan Maulana', 'Gita Permata',
    'Hendra Kusuma', 'Indah Safitri', 'Joko Susilo', 'Kirana Dewi',
    'Lutfi Hakim', 'Maya Anggraini', 'Naufal Rizky', 'Olivia Handayani',
    'Putra Wijaya', 'Qonita Azzahra', 'Rizal Firmansyah', 'Salsabila Nur',
    'Taufik Hidayat', 'Umi Kalsum', 'Vino Aditya', 'Winda Sari',
  ];

  static const _subjects = [
    'Matematika', 'Ekonomi', 'Matematika Lanjut', 'Bahasa Indonesia',
  ];

  static const _notes = {
    AttendanceStatus.sick: [
      'Demam, surat dokter menyusul',
      'Sakit perut',
      'Flu dan batuk',
    ],
    AttendanceStatus.permit: ['Acara keluarga', 'Mengikuti lomba sekolah'],
    AttendanceStatus.absent: [
      'Tidak ada kabar dari orang tua',
      'Tidak hadir tanpa keterangan',
    ],
    AttendanceStatus.late: [
      'Macet di jalan',
      'Ban sepeda bocor',
      'Bangun kesiangan',
    ],
  };

  List<AbsenceEntry> _entries(
      DateTime month,
      int seed,
      Map<AttendanceStatus, int> counts,
      ) {
    final out = <AbsenceEntry>[];
    var k = 0;
    for (final e in counts.entries) {
      if (e.key == AttendanceStatus.present) continue;
      final notes = _notes[e.key]!;
      for (var i = 0; i < e.value; i++, k++) {
        out.add(AbsenceEntry(
          date: DateTime(month.year, month.month, 1 + (seed * 3 + k * 5) % 22),
          status: e.key,
          note: notes[(seed + i) % notes.length],
          subjectName: _subjects[(seed + k) % _subjects.length],
        ));
      }
    }
    out.sort((a, b) => a.date.compareTo(b.date));
    return out;
  }

  @override
  Future<List<String>> getClassNames() async => _classes;

  @override
  Future<List<RecapRow>> getRecap({
    required DateTime month,
    String? className,
  }) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final rnd = Random(month.year * 100 + month.month);
    const days = 22;
    final rows = <RecapRow>[];

    for (var ci = 0; ci < _classes.length; ci++) {
      for (var i = 0; i < 6; i++) {
        // Selalu menghabiskan angka acak agar data stabil saat filter berubah.
        final absent = rnd.nextInt(10) < 2 ? rnd.nextInt(3) + 1 : 0;
        final sick = rnd.nextInt(4) == 0 ? rnd.nextInt(2) + 1 : 0;
        final permit = rnd.nextInt(5) == 0 ? 1 : 0;
        final tardy = rnd.nextInt(3) == 0 ? rnd.nextInt(3) + 1 : 0;
        if (className != null && className != _classes[ci]) continue;
        final seed = ci * 6 + i;
        final present = days - absent - sick - permit - tardy;
        rows.add(RecapRow(
          studentId: 'st$seed',
          studentName: _names[seed],
          className: _classes[ci],
          present: present,
          sick: sick,
          permit: permit,
          absent: absent,
          tardy: tardy,
          entries: _entries(month, seed, {
            AttendanceStatus.sick: sick,
            AttendanceStatus.permit: permit,
            AttendanceStatus.absent: absent,
            AttendanceStatus.late: tardy,
          }),
        ));
      }
    }
    return rows;
  }

  @override
  Future<List<WaLog>> getWaLogs({WaStatus? status}) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final now = DateTime.now();
    const labels = ['Sakit', 'Izin', 'Alfa', 'Terlambat'];
    final logs = <WaLog>[];

    for (var i = 0; i < 24; i++) {
      final st = i % 5 == 4
          ? WaStatus.failed
          : (i % 7 == 0 ? WaStatus.queued : WaStatus.sent);
      final name = _names[(i * 5) % _names.length];
      logs.add(WaLog(
        id: 'wa$i',
        studentName: name,
        recipient: '0812-${3000 + i * 37}-${1000 + i * 91}',
        message: 'Yth. Orang tua/wali $name, ananda tercatat '
            '${labels[i % labels.length]} pada pelajaran hari ini.',
        status: st,
        sentAt: now.subtract(Duration(minutes: 37 * i + 5)),
        errorMessage:
        st == WaStatus.failed ? 'Nomor tidak terdaftar di WhatsApp' : null,
      ));
    }
    return status == null
        ? logs
        : logs.where((l) => l.status == status).toList();
  }

  @override
  Future<String> exportRecap({
    required ExportFormat format,
    required DateTime month,
    String? className,
  }) async {
    await Future.delayed(const Duration(milliseconds: 1200));
    final period = DateFormat('yyyy-MM').format(month);
    final cls = className == null ? '' : '-${className.replaceAll(' ', '')}';
    return 'rekap-absensi-$period$cls.${format.extension}';
  }
}
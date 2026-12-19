import 'package:sia_akademik/features/admin/data/mock_master_repository.dart';
import 'package:sia_akademik/features/admin/data/mock_schedule_admin_repository.dart';
import '../domain/class_models.dart';
import 'class_repository.dart';

class MockClassRepository implements ClassRepository {
  @override
  Future<List<TeachingClass>> getTeachingClasses(String teacherId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    final slots = MockScheduleAdminRepository.allSlots()
        .where((s) => s.teacher.id == teacherId);

    // Kelompokkan per kelas + mata pelajaran.
    final groups = <String, List<dynamic>>{};
    for (final s in slots) {
      groups.putIfAbsent('${s.classItem.id}|${s.subject.id}', () => []).add(s);
    }

    final result = <TeachingClass>[];
    for (final list in groups.values) {
      final first = list.first;
      final meetings = [
        for (final s in list)
          ClassMeeting(
            day: s.day as int,
            startMin: s.startMin as int,
            endMin: s.endMin as int,
            room: s.room as String?,
          ),
      ]..sort((a, b) {
        final d = a.day.compareTo(b.day);
        return d != 0 ? d : a.startMin.compareTo(b.startMin);
      });
      final classId = first.classItem.id as String;
      result.add(TeachingClass(
        classId: classId,
        className: first.classItem.name as String,
        subjectId: first.subject.id as String,
        subjectName: first.subject.name as String,
        studentCount: MockMasterRepository.studentsOf(classId).length,
        meetings: meetings,
      ));
    }
    result.sort((a, b) => a.className.compareTo(b.className));
    return result;
  }

  @override
  Future<List<ClassStudent>> getStudents(String classId) async {
    await Future.delayed(const Duration(milliseconds: 400));
    return [
      for (final s in MockMasterRepository.studentsOf(classId))
        ClassStudent(nis: s.nis, name: s.name),
    ];
  }
}
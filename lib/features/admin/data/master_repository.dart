import '../domain/master_models.dart';

abstract interface class MasterRepository {
  Future<List<MasterClass>> getClasses();
  Future<List<MasterSubject>> getSubjects();
  Future<List<MasterStudent>> getStudents();

  /// id kosong = buat baru. Semua method bisa melempar [MasterException].
  Future<void> saveClass(MasterClass c);
  Future<void> deleteClass(String id);
  Future<void> saveSubject(MasterSubject s);
  Future<void> deleteSubject(String id);
  Future<void> saveStudent(MasterStudent s);
  Future<void> deleteStudent(String id);
}
import '../domain/class_models.dart';

abstract interface class ClassRepository {
  Future<List<TeachingClass>> getTeachingClasses(String teacherId);
  Future<List<ClassStudent>> getStudents(String classId);
}
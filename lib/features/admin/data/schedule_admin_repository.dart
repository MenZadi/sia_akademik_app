import '../domain/schedule_models.dart';

abstract interface class ScheduleAdminRepository {
  Future<ScheduleOptions> getOptions();
  Future<List<ScheduleSlot>> getSlots();

  /// slot.id kosong = buat baru. Melempar [ScheduleConflictException] jika bentrok.
  Future<void> save(ScheduleSlot slot);
  Future<void> delete(String id);
}
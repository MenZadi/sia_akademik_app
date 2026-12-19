import 'package:intl/intl.dart';

String formatClock(DateTime t) => DateFormat('HH:mm').format(t);

String formatTimeRange(DateTime start, DateTime end) =>
    '${formatClock(start)} – ${formatClock(end)}';

String formatLongDate(DateTime d) =>
    DateFormat('EEEE, d MMMM y', 'id_ID').format(d);

String greetingFor(DateTime t) {
  final h = t.hour;
  if (h < 11) return 'Selamat pagi';
  if (h < 15) return 'Selamat siang';
  if (h < 18) return 'Selamat sore';
  return 'Selamat malam';
}

String countdownLabel(Duration d) {
  if (d.inSeconds <= 60) return 'kurang dari 1 menit';
  return '${(d.inSeconds / 60).ceil()} menit';
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// 12-hour clock as in the designs: `02:50 PM`.
String formatClock(DateTime t) {
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final minute = t.minute.toString().padLeft(2, '0');
  return '${hour.toString().padLeft(2, '0')}:$minute ${t.hour < 12 ? 'AM' : 'PM'}';
}

/// Short date: `Dec 9, 2026`.
String formatDate(DateTime t) => '${_months[t.month - 1]} ${t.day}, ${t.year}';

/// اليوم من الخادم بتوقيت الفرع. لا نحوله إلى توقيت الجهاز.
String visitDate(String iso) {
  const months = [
    'يناير',
    'فبراير',
    'مارس',
    'أبريل',
    'مايو',
    'يونيو',
    'يوليو',
    'أغسطس',
    'سبتمبر',
    'أكتوبر',
    'نوفمبر',
    'ديسمبر',
  ];
  final date = DateTime.parse(iso);
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

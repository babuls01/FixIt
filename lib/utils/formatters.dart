import 'package:flutter/material.dart';

String formatRupiah(num amount) {
  final digits = amount.round().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final posFromRight = digits.length - i;
    buffer.write(digits[i]);
    if (posFromRight > 1 && posFromRight % 3 == 1) {
      buffer.write('.');
    }
  }
  return 'Rp${buffer.toString()}';
}

String formatShortDate(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
  ];
  return '${date.day} ${months[date.month - 1]}';
}

String formatDateTimeShort(DateTime date) {
  final hh = date.hour.toString().padLeft(2, '0');
  final mm = date.minute.toString().padLeft(2, '0');
  return '${formatShortDate(date)} • $hh.$mm';
}

IconData categoryIconFromKey(String? iconKey) {
  switch (iconKey) {
    case 'ac':
      return Icons.ac_unit;
    case 'fridge':
      return Icons.kitchen;
    case 'washer':
      return Icons.local_laundry_service;
    case 'tv':
      return Icons.tv;
    default:
      return Icons.electrical_services;
  }
}

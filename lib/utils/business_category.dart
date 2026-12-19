import 'package:flutter/material.dart';

const List<String> businessCategories = [
  'Studio Musik',
  'Toko Alat Musik',
  'Kuliner',
  'Kafe',
  'Kecantikan',
  'Otomotif',
  'Laundry',
  'Pendidikan',
  'Kesehatan',
  'Fashion',
  'Penginapan',
  'Olahraga',
  'Jasa',
  'Toko Lainnya',
  'Lainnya',
];

String displayBusinessCategory(Object? category) {
  final value = category?.toString().trim() ?? '';
  switch (value.toLowerCase()) {
    case 'studio':
    case 'studio musik':
      return 'Studio Musik';
    case 'toko':
    case 'toko alat musik':
      return 'Toko Alat Musik';
    case '':
      return 'Usaha';
    default:
      return value;
  }
}

IconData businessCategoryIcon(Object? category) {
  switch (category?.toString().trim().toLowerCase()) {
    case 'studio':
    case 'studio musik':
      return Icons.surround_sound_rounded;
    case 'toko':
    case 'toko alat musik':
      return Icons.store_rounded;
    default:
      return Icons.storefront_rounded;
  }
}

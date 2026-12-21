import 'package:flutter/material.dart';

import '../../models/care_event.dart';

/// Takvim, form ve geçmiş ekranlarının ortak kullandığı kategori görünümleri.
/// Kategori kodları CareEvent içindeki sabitlerden gelir.

const List<String> careTypes = [
  CareEvent.typeVaccine,
  CareEvent.typeVet,
  CareEvent.typeMedicine,
  CareEvent.typeBath,
];

String careTypeLabel(String type) {
  switch (type) {
    case CareEvent.typeVaccine:
      return 'Aşı';
    case CareEvent.typeVet:
      return 'Veteriner';
    case CareEvent.typeMedicine:
      return 'İlaç';
    case CareEvent.typeBath:
      return 'Banyo';
    default:
      return 'Diğer';
  }
}

IconData careTypeIcon(String type) {
  switch (type) {
    case CareEvent.typeVaccine:
      return Icons.vaccines;
    case CareEvent.typeVet:
      return Icons.local_hospital;
    case CareEvent.typeMedicine:
      return Icons.medication;
    case CareEvent.typeBath:
      return Icons.bathtub;
    default:
      return Icons.event;
  }
}

Color careTypeColor(String type) {
  switch (type) {
    case CareEvent.typeVaccine:
      return Colors.teal;
    case CareEvent.typeVet:
      return Colors.indigo;
    case CareEvent.typeMedicine:
      return Colors.orange;
    case CareEvent.typeBath:
      return Colors.blue;
    default:
      return Colors.grey;
  }
}

/// 05.03.2027 biçiminde tarih metni.
String formatDate(DateTime d) {
  final day = d.day.toString().padLeft(2, '0');
  final month = d.month.toString().padLeft(2, '0');
  return '$day.$month.${d.year}';
}

/// 09:30 biçiminde saat metni.
String formatTime(DateTime d) {
  final hour = d.hour.toString().padLeft(2, '0');
  final minute = d.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
} 
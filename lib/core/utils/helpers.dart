import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

final ValueNotifier<bool> showTutorialNotifier = ValueNotifier(false);

String formatTimeAgo(dynamic timestamp) {
  if (timestamp == null) return 'Baru saja';
  DateTime date = (timestamp is Timestamp) ? timestamp.toDate() : DateTime.now();
  Duration diff = DateTime.now().difference(date);

  if (diff.inDays > 365) return "${(diff.inDays / 365).floor()} tahun lalu";
  if (diff.inDays > 30) return "${(diff.inDays / 30).floor()} bulan lalu";
  if (diff.inDays > 0) return "${diff.inDays} hari lalu";
  if (diff.inHours > 0) return "${diff.inHours} jam lalu";
  if (diff.inMinutes > 0) return "${diff.inMinutes} menit lalu";
  return "Baru saja";
}
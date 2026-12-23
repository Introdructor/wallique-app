import 'package:flutter/material.dart';

/// A greeting that fits the time on the phone.
(String, IconData, Color) greeting([DateTime? time]) {
  final hour = (time ?? DateTime.now()).hour;
  const sun = Color(0xFFFFC55C);
  if (hour >= 5 && hour < 12) {
    return ('Good morning', Icons.wb_sunny_outlined, sun);
  }
  if (hour >= 12 && hour < 17) {
    return ('Good afternoon', Icons.wb_sunny_outlined, sun);
  }
  return ('Good evening', Icons.nightlight_outlined, const Color(0xFFA79FF0));
}

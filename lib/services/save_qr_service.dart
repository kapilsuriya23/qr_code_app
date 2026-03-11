import 'package:flutter/material.dart';

class SaveQRService {
  static void saveQR(BuildContext context) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text("Save feature coming soon")));
  }
}

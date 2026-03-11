import 'package:flutter/material.dart';

class TextInput extends StatelessWidget {
  final TextEditingController controller;

  const TextInput({required this.controller});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        hintText: "Enter text or URL",
        border: OutlineInputBorder(),
      ),
    );
  }
}

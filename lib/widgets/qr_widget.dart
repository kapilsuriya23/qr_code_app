import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class QRWidget extends StatelessWidget {
  final String data;

  const QRWidget({required this.data});

  @override
  Widget build(BuildContext context) {
    return QrImageView(data: data, size: 200);
  }
}

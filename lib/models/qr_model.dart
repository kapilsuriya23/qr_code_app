import 'dart:convert';

class QrModel {
  final String data;
  final DateTime createdAt;

  QrModel({required this.data, required this.createdAt});

  // ── Serialization ─────────────────────────────────────
  Map<String, dynamic> toJson() => {
    'data': data,
    'createdAt': createdAt.toIso8601String(),
  };

  factory QrModel.fromJson(Map<String, dynamic> json) => QrModel(
    data: json['data'] as String,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );

  static String encodeList(List<QrModel> items) =>
      jsonEncode(items.map((e) => e.toJson()).toList());

  static List<QrModel> decodeList(String raw) {
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => QrModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

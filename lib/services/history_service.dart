import '../models/qr_model.dart';

class HistoryService {
  static final List<QRModel> _history = [];

  static void addHistory(String data) {
    _history.add(QRModel(data: data, createdAt: DateTime.now()));
  }

  static List<QRModel> getHistory() {
    return _history;
  }
}

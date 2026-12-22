class UbsSession {
  UbsSession._();

  static Map<String, dynamic>? _current;

  static Map<String, dynamic>? get current => _current;

  static int get ubsId => (_current?['id'] as num?)?.toInt() ?? 1;

  static void set(Map<String, dynamic> data) {
    _current = Map<String, dynamic>.from(data);
  }

  static void update(Map<String, dynamic> data) {
    if (_current == null) {
      _current = Map<String, dynamic>.from(data);
    } else {
      _current!.addAll(data);
    }
  }

  static void clear() {
    _current = null;
  }
}

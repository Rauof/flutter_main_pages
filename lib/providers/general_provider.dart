import 'package:flutter_riverpod/flutter_riverpod.dart';

late String general;
const List<String> strings = ["A", "B", "C", "D"];

final generalProvider = Provider((ref) {
  return strings;
});

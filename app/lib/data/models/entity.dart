/// Base contract for every record that is stored offline and synced.
///
/// * [id] is a UUID created on the device, so records can be created offline
///   without asking the server for an id.
/// * [updatedAt] is a millisecond timestamp used for last-write-wins conflict
///   resolution between devices.
abstract class Entity {
  String get id;
  int get updatedAt;
  Map<String, dynamic> toJson();
}

double toDouble(dynamic v, [double fallback = 0]) => v is num ? v.toDouble() : double.tryParse('$v') ?? fallback;
int toInt(dynamic v, [int fallback = 0]) => v is num ? v.toInt() : int.tryParse('$v') ?? fallback;
List<String> toStringList(dynamic v) => v is List ? v.map((e) => '$e').toList() : <String>[];

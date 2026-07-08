import 'package:hive/hive.dart';

class AppUsageRecord {
  final String packageName;
  final String appName;
  final int usageSeconds;
  final int launches;
  final DateTime date;

  AppUsageRecord({
    required this.packageName,
    required this.appName,
    required this.usageSeconds,
    this.launches = 0,
    required this.date,
  });

  Duration get usageDuration => Duration(seconds: usageSeconds);

  String get formattedUsage {
    final h = usageSeconds ~/ 3600;
    final m = (usageSeconds % 3600) ~/ 60;
    if (h > 0) return '${h}h ${m}m';
    if (m > 0) return '${m}m';
    return '${usageSeconds}s';
  }

  Map<dynamic, dynamic> toMap() => {
        'packageName': packageName,
        'appName': appName,
        'usageSeconds': usageSeconds,
        'launches': launches,
        'date': date.millisecondsSinceEpoch,
      };

  factory AppUsageRecord.fromMap(Map<dynamic, dynamic> map) => AppUsageRecord(
        packageName: map['packageName'] as String,
        appName: map['appName'] as String,
        usageSeconds: map['usageSeconds'] as int,
        launches: map['launches'] as int? ?? 0,
        date: DateTime.fromMillisecondsSinceEpoch(map['date'] as int),
      );
}

class AppUsageAdapter extends TypeAdapter<AppUsageRecord> {
  @override
  final int typeId = 1;

  @override
  AppUsageRecord read(BinaryReader reader) =>
      AppUsageRecord.fromMap(reader.readMap());

  @override
  void write(BinaryWriter writer, AppUsageRecord obj) =>
      writer.writeMap(obj.toMap());
}

import 'package:hive/hive.dart';

class BlockedApp {
  final String packageName;
  final String appName;
  final int dailyLimitMinutes;
  final bool isActive;
  final DateTime? blockedUntil; // null = until midnight

  BlockedApp({
    required this.packageName,
    required this.appName,
    required this.dailyLimitMinutes,
    this.isActive = true,
    this.blockedUntil,
  });

  bool get isCurrentlyBlocked {
    if (!isActive) return false;
    if (blockedUntil == null) return false;
    return DateTime.now().isBefore(blockedUntil!);
  }

  BlockedApp copyWith({
    String? packageName,
    String? appName,
    int? dailyLimitMinutes,
    bool? isActive,
    DateTime? blockedUntil,
    bool clearBlockedUntil = false,
  }) {
    return BlockedApp(
      packageName: packageName ?? this.packageName,
      appName: appName ?? this.appName,
      dailyLimitMinutes: dailyLimitMinutes ?? this.dailyLimitMinutes,
      isActive: isActive ?? this.isActive,
      blockedUntil: clearBlockedUntil ? null : (blockedUntil ?? this.blockedUntil),
    );
  }

  Map<dynamic, dynamic> toMap() => {
        'packageName': packageName,
        'appName': appName,
        'dailyLimitMinutes': dailyLimitMinutes,
        'isActive': isActive,
        'blockedUntil': blockedUntil?.millisecondsSinceEpoch,
      };

  factory BlockedApp.fromMap(Map<dynamic, dynamic> map) => BlockedApp(
        packageName: map['packageName'] as String,
        appName: map['appName'] as String,
        dailyLimitMinutes: map['dailyLimitMinutes'] as int,
        isActive: map['isActive'] as bool? ?? true,
        blockedUntil: map['blockedUntil'] != null
            ? DateTime.fromMillisecondsSinceEpoch(map['blockedUntil'] as int)
            : null,
      );
}

class BlockedAppAdapter extends TypeAdapter<BlockedApp> {
  @override
  final int typeId = 2;

  @override
  BlockedApp read(BinaryReader reader) => BlockedApp.fromMap(reader.readMap());

  @override
  void write(BinaryWriter writer, BlockedApp obj) =>
      writer.writeMap(obj.toMap());
}

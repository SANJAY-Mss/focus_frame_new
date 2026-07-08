import 'package:hive/hive.dart';

class Session {
  final String id;
  final String taskName;
  final int durationInSeconds;
  final DateTime timestamp;
  final bool isCompleted;
  final DateTime? endTime;

  Session({
    required this.id,
    required this.taskName,
    required this.durationInSeconds,
    required this.timestamp,
    required this.isCompleted,
    this.endTime,
  });

  int get actualDurationSeconds {
    if (endTime == null) return durationInSeconds;
    return endTime!.difference(timestamp).inSeconds;
  }

  Map<dynamic, dynamic> toMap() => {
        'id': id,
        'taskName': taskName,
        'durationInSeconds': durationInSeconds,
        'timestamp': timestamp.millisecondsSinceEpoch,
        'isCompleted': isCompleted,
        'endTime': endTime?.millisecondsSinceEpoch,
      };

  factory Session.fromMap(Map<dynamic, dynamic> map) => Session(
        id: map['id'] as String,
        taskName: map['taskName'] as String,
        durationInSeconds: map['durationInSeconds'] as int,
        timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
        isCompleted: map['isCompleted'] as bool,
        endTime: map['endTime'] != null
            ? DateTime.fromMillisecondsSinceEpoch(map['endTime'] as int)
            : null,
      );
}

class SessionAdapter extends TypeAdapter<Session> {
  @override
  final int typeId = 0;

  @override
  Session read(BinaryReader reader) => Session.fromMap(reader.readMap());

  @override
  void write(BinaryWriter writer, Session obj) => writer.writeMap(obj.toMap());
}

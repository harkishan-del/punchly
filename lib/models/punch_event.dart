enum PunchType { punchIn, breakStart, breakEnd, punchOut }

extension PunchTypeX on PunchType {
  static PunchType fromKey(String key) {
    switch (key) {
      case 'in':
        return PunchType.punchIn;
      case 'break_start':
        return PunchType.breakStart;
      case 'break_end':
        return PunchType.breakEnd;
      case 'out':
        return PunchType.punchOut;
    }
    throw ArgumentError('Unknown punch type key: $key');
  }

  String get key {
    switch (this) {
      case PunchType.punchIn:
        return 'in';
      case PunchType.breakStart:
        return 'break_start';
      case PunchType.breakEnd:
        return 'break_end';
      case PunchType.punchOut:
        return 'out';
    }
  }

  String get label {
    switch (this) {
      case PunchType.punchIn:
        return 'Punch in';
      case PunchType.breakStart:
        return 'Break start';
      case PunchType.breakEnd:
        return 'Break end';
      case PunchType.punchOut:
        return 'Punch out';
    }
  }
}

class PunchEvent {
  final String id;
  final PunchType type;
  final int t; // millisecondsSinceEpoch

  PunchEvent({required this.id, required this.type, required this.t});

  DateTime get time => DateTime.fromMillisecondsSinceEpoch(t);

  Map<String, dynamic> toMap() => {'id': id, 'type': type.key, 't': t};

  factory PunchEvent.fromMap(Map<dynamic, dynamic> map) => PunchEvent(
        id: map['id'] as String,
        type: PunchTypeX.fromKey(map['type'] as String),
        t: map['t'] as int,
      );
}

enum ReportStatus { open, actioned, dismissed }

enum RecStatus {
  fresh('New'),
  shortlisted('Shortlisted'),
  used('Used');

  const RecStatus(this.label);
  final String label;
}

/// One line of `moderation_log`: who did what, to what, when.
class ModLogEntry {
  const ModLogEntry({
    required this.actorId,
    required this.actorName,
    required this.action,
    required this.targetType,
    required this.targetId,
    required this.at,
    this.note = '',
  });

  factory ModLogEntry.fromJson(Map<String, Object?> j) => ModLogEntry(
        actorId: j['actorId']! as String,
        actorName: j['actorName']! as String,
        action: j['action']! as String,
        targetType: j['targetType']! as String,
        targetId: j['targetId']! as String,
        at: DateTime.parse(j['at']! as String),
        note: (j['note'] as String?) ?? '',
      );

  final String actorId;
  final String actorName;

  /// "remove post", "suspend member", "publish audio"…
  final String action;

  /// post | profile | audio | thread | book | poll | report | recommendation
  final String targetType;
  final String targetId;
  final DateTime at;
  final String note;

  Map<String, Object?> toJson() => {
        'actorId': actorId,
        'actorName': actorName,
        'action': action,
        'targetType': targetType,
        'targetId': targetId,
        'at': at.toIso8601String(),
        'note': note,
      };
}

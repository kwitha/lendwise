class MeetingModel {
  final int id;
  final int groupId;
  final String meetingDate;
  final int meetingNumber;
  final String status;
  final bool disbursementAllowed;
  final double totalSavingsCollected;
  final double totalRepaymentsCollected;
  final double totalExpenses;
  final String? minutes;
  final String? startedAt;
  final String? closedAt;

  const MeetingModel({
    required this.id,
    required this.groupId,
    required this.meetingDate,
    required this.meetingNumber,
    required this.status,
    required this.disbursementAllowed,
    required this.totalSavingsCollected,
    required this.totalRepaymentsCollected,
    required this.totalExpenses,
    this.minutes,
    this.startedAt,
    this.closedAt,
  });

  factory MeetingModel.fromJson(Map<String, dynamic> json) {
    return MeetingModel(
      id:                          json['id'] as int,
      groupId:                     json['group_id'] as int? ?? 0,
      meetingDate:                 json['meeting_date'] as String,
      meetingNumber:               json['meeting_number'] as int,
      status:                      json['status'] as String,
      disbursementAllowed:         json['disbursement_allowed'] as bool? ?? false,
      totalSavingsCollected:       double.parse(
          json['total_savings_collected']?.toString() ?? '0'),
      totalRepaymentsCollected:    double.parse(
          json['total_repayments_collected']?.toString() ?? '0'),
      totalExpenses:               double.parse(
          json['total_expenses']?.toString() ?? '0'),
      minutes:                     json['minutes'] as String?,
      startedAt:                   json['started_at'] as String?,
      closedAt:                    json['closed_at'] as String?,
    );
  }

  bool get isInProgress => status == 'in_progress';
  bool get isCompleted  => status == 'completed';
  bool get isScheduled  => status == 'scheduled';
}
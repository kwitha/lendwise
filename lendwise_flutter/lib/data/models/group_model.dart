class GroupModel {
  final int id;
  final String name;
  final String meetingDay;
  final String? meetingTime;
  final String? meetingVenue;
  final int circleLevel;
  final String status;
  final bool hasArrears;
  final String? formedAt;
  final String? trainingCompletedAt;
  final int? membersCount;

  const GroupModel({
    required this.id,
    required this.name,
    required this.meetingDay,
    this.meetingTime,
    this.meetingVenue,
    required this.circleLevel,
    required this.status,
    required this.hasArrears,
    this.formedAt,
    this.trainingCompletedAt,
    this.membersCount,
  });

  factory GroupModel.fromJson(Map<String, dynamic> json) {
    return GroupModel(
      id:                   json['id'] as int,
      name:                 json['name'] as String,
      meetingDay:           json['meeting_day'] as String,
      meetingTime:          json['meeting_time'] as String?,
      meetingVenue:         json['meeting_venue'] as String?,
      circleLevel:          json['circle_level'] as int? ?? 1,
      status:               json['status'] as String,
      hasArrears:           json['has_arrears'] as bool? ?? false,
      formedAt:             json['formed_at'] as String?,
      trainingCompletedAt:  json['training_completed_at'] as String?,
      membersCount:         json['members_count'] as int?,
    );
  }

  bool get isActive    => status == 'active';
  bool get isTraining  => status == 'training';
  bool get isSuspended => status == 'suspended';
}
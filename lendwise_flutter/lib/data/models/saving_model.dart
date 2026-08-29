class SavingModel {
  final int id;
  final int memberId;
  final String memberName;
  final String groupRole;
  final double amount;
  final bool isPresent;
  final double runningBalance;

  const SavingModel({
    required this.id,
    required this.memberId,
    required this.memberName,
    required this.groupRole,
    required this.amount,
    required this.isPresent,
    required this.runningBalance,
  });

  factory SavingModel.fromJson(Map<String, dynamic> json) {
    return SavingModel(
      id:             json['id'] as int,
      memberId:       json['member_id'] as int,
      memberName:     json['member_name'] as String,
      groupRole:      json['group_role'] as String,
      amount:         double.parse(json['amount_saved']?.toString() ?? '0'),
      isPresent:      json['is_present'] as bool? ?? false,
      runningBalance: double.parse(json['running_balance']?.toString() ?? '0'),
    );
  }
}
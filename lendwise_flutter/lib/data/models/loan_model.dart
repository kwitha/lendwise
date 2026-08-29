import '../../core/enums/loan_status.dart';

class LoanModel {
  final int id;
  final String applicationNumber;
  final String memberName;
  final int circle;
  final double amount;
  final int durationWeeks;
  final double interestRate;
  final double totalRepayable;
  final double weeklyInstallment;
  final double outstandingBalance;
  final double? totalPaid;
  final String? startDate;
  final String? endDate;
  final LoanStatus status;
  final String? mpesaReference;
  final ApprovalStatus? approvalStatus;
  final List<PaymentAdviceModel>? paymentSchedule;

  const LoanModel({
    required this.id,
    required this.applicationNumber,
    required this.memberName,
    required this.circle,
    required this.amount,
    required this.durationWeeks,
    required this.interestRate,
    required this.totalRepayable,
    required this.weeklyInstallment,
    required this.outstandingBalance,
    this.totalPaid,
    this.startDate,
    this.endDate,
    required this.status,
    this.mpesaReference,
    this.approvalStatus,
    this.paymentSchedule,
  });

  factory LoanModel.fromJson(Map<String, dynamic> json) {
    return LoanModel(
      id:                  json['id'] as int,
      applicationNumber:   json['application_number'] as String,
      memberName:          json['member_name'] as String,
      circle:              json['circle'] as int,
      amount:              double.parse(json['amount'].toString()),
      durationWeeks:       json['duration_weeks'] as int,
      interestRate:        double.parse(json['interest_rate'].toString()),
      totalRepayable:      double.parse(json['total_repayable'].toString()),
      weeklyInstallment:   double.parse(json['weekly_installment'].toString()),
      outstandingBalance:  double.parse(json['outstanding_balance'].toString()),
      totalPaid:           json['total_paid'] != null
          ? double.parse(json['total_paid'].toString())
          : null,
      startDate:           json['start_date'] as String?,
      endDate:             json['end_date'] as String?,
      status:              LoanStatus.fromString(json['status'] as String),
      mpesaReference:      json['mpesa_reference'] as String?,
      approvalStatus:      json['approval_status'] != null
          ? ApprovalStatus.fromJson(json['approval_status'])
          : null,
      paymentSchedule:     json['payment_schedule'] != null
          ? (json['payment_schedule'] as List)
              .map((e) => PaymentAdviceModel.fromJson(e))
              .toList()
          : null,
    );
  }

  double get repaymentProgress {
    if (totalRepayable <= 0) return 0;
    return ((totalPaid ?? 0) / totalRepayable).clamp(0.0, 1.0);
  }
}

class ApprovalStatus {
  final int totalApprovers;
  final int approved;
  final int rejected;
  final int pending;
  final bool fullyApproved;
  final bool isBlocked;

  const ApprovalStatus({
    required this.totalApprovers,
    required this.approved,
    required this.rejected,
    required this.pending,
    required this.fullyApproved,
    required this.isBlocked,
  });

  factory ApprovalStatus.fromJson(Map<String, dynamic> json) {
    return ApprovalStatus(
      totalApprovers: json['total_approvers'] as int,
      approved:       json['approved'] as int,
      rejected:       json['rejected'] as int,
      pending:        json['pending'] as int,
      fullyApproved:  json['fully_approved'] as bool,
      isBlocked:      json['is_blocked'] as bool? ?? false,
    );
  }
}

class PaymentAdviceModel {
  final int weekNumber;
  final String dueDate;
  final double amountDue;
  final double amountPaid;
  final double shortfall;
  final String status;
  final String? paidAt;

  const PaymentAdviceModel({
    required this.weekNumber,
    required this.dueDate,
    required this.amountDue,
    required this.amountPaid,
    required this.shortfall,
    required this.status,
    this.paidAt,
  });

  factory PaymentAdviceModel.fromJson(Map<String, dynamic> json) {
    return PaymentAdviceModel(
      weekNumber: json['week_number'] as int,
      dueDate:    json['due_date'] as String,
      amountDue:  double.parse(json['amount_due'].toString()),
      amountPaid: double.parse(json['amount_paid'].toString()),
      shortfall:  double.parse(json['shortfall'].toString()),
      status:     json['status'] as String,
      paidAt:     json['paid_at'] as String?,
    );
  }

  bool get isPaid    => status == 'paid';
  bool get isArrears => status == 'arrears';
}
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/providers/dio_provider.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/errors/app_exception.dart';

class LoanProduct {
  final int circle;
  final double amount;
  final int durationWeeks;
  final double interestRate;
  final double totalRepayable;
  final double weeklyInstallment;

  const LoanProduct({
    required this.circle,
    required this.amount,
    required this.durationWeeks,
    required this.interestRate,
    required this.totalRepayable,
    required this.weeklyInstallment,
  });
}

final circle1Products = [2000, 3000, 4000, 5000]
    .map(
      (amount) => LoanProduct(
    circle: 1,
    amount: amount.toDouble(),
    durationWeeks: 4,
    interestRate: 20,
    totalRepayable: amount * 1.20,
    weeklyInstallment: (amount * 1.20) / 4,
  ),
)
    .toList();

final circle2Products6wk = [6000, 7000, 8000, 9000, 10000]
    .map((amount) {
  final total = amount * 1.40;
  final rawWeekly = total / 6;
  final rounded =
  amount == 10000 ? 2300.0 : (rawWeekly / 50).ceil() * 50.0;

  return LoanProduct(
    circle: 2,
    amount: amount.toDouble(),
    durationWeeks: 6,
    interestRate: 40,
    totalRepayable: total,
    weeklyInstallment: rounded,
  );
})
    .toList();

final circle2Products4wk = [6000, 7000, 8000, 9000, 10000]
    .map((amount) {
  final total = amount * 1.20;
  final rawWeekly = total / 4;
  final rounded =
  amount == 10000 ? 3000.0 : (rawWeekly / 50).ceil() * 50.0;

  return LoanProduct(
    circle: 2,
    amount: amount.toDouble(),
    durationWeeks: 4,
    interestRate: 20,
    totalRepayable: total,
    weeklyInstallment: rounded,
  );
})
    .toList();

class LoansListData {
  final List<MemberWithLoan> membersWithLoans;
  final List<MemberWithoutLoan> membersWithoutLoans;
  final String? nextMeetingDate;
  final Map<String, dynamic>? financialSummary;

  const LoansListData({
    required this.membersWithLoans,
    required this.membersWithoutLoans,
    this.nextMeetingDate,
    this.financialSummary,
  });
}

class MemberWithLoan {
  final int memberId;
  final String memberName;
  final String groupRole;
  final double totalSavings;
  final LoanSummary loan;

  const MemberWithLoan({
    required this.memberId,
    required this.memberName,
    required this.groupRole,
    required this.totalSavings,
    required this.loan,
  });

  factory MemberWithLoan.fromJson(Map<String, dynamic> json) {
    final loanJson = json['loan'];

    if (loanJson is! Map) {
      throw const FormatException(
        'Loan data is missing for a member with a loan.',
      );
    }

    return MemberWithLoan(
      memberId: _toInt(json['member_id']),
      memberName: _toString(json['member_name'], 'Unknown Member'),
      groupRole: _toString(json['group_role'], ''),
      totalSavings: _toDouble(json['total_savings']),
      loan: LoanSummary.fromJson(
        Map<String, dynamic>.from(loanJson),
      ),
    );
  }
}

class MemberWithoutLoan {
  final int memberId;
  final String memberName;
  final String groupRole;
  final double totalSavings;
  final int currentCircle;
  final bool qualifiesCircle1;
  final bool qualifiesCircle2;

  const MemberWithoutLoan({
    required this.memberId,
    required this.memberName,
    required this.groupRole,
    required this.totalSavings,
    required this.currentCircle,
    required this.qualifiesCircle1,
    required this.qualifiesCircle2,
  });

  factory MemberWithoutLoan.fromJson(Map<String, dynamic> json) {
    return MemberWithoutLoan(
      memberId: _toInt(json['member_id']),
      memberName: _toString(json['member_name'], 'Unknown Member'),
      groupRole: _toString(json['group_role'], ''),
      totalSavings: _toDouble(json['total_savings']),
      currentCircle: _toInt(json['current_circle'], 1),
      qualifiesCircle1: _toBool(json['qualifies_circle1']),
      qualifiesCircle2: _toBool(json['qualifies_circle2']),
    );
  }
}

class LoanSummary {
  final int id;
  final String applicationNumber;
  final int circle;
  final double amount;
  final double totalRepayable;
  final double weeklyInstallment;
  final double totalPaid;
  final double outstandingBalance;
  final int durationWeeks;
  final String? startDate;
  final String? endDate;
  final String status;
  final int weeksCompleted;
  final int weeksRemaining;
  final NextDue? nextDue;

  const LoanSummary({
    required this.id,
    required this.applicationNumber,
    required this.circle,
    required this.amount,
    required this.totalRepayable,
    required this.weeklyInstallment,
    required this.totalPaid,
    required this.outstandingBalance,
    required this.durationWeeks,
    this.startDate,
    this.endDate,
    required this.status,
    required this.weeksCompleted,
    required this.weeksRemaining,
    this.nextDue,
  });

  factory LoanSummary.fromJson(Map<String, dynamic> json) {
    return LoanSummary(
      id: _toInt(json['id']),
      applicationNumber: _toString(
        json['application_number'],
        'N/A',
      ),
      circle: _toInt(json['circle'], 1),
      amount: _toDouble(json['amount']),
      totalRepayable: _toDouble(json['total_repayable']),
      weeklyInstallment: _toDouble(json['weekly_installment']),
      totalPaid: _toDouble(json['total_paid']),
      outstandingBalance: _toDouble(json['outstanding_balance']),
      durationWeeks: _toInt(json['duration_weeks']),
      startDate: _toNullableString(json['start_date']),
      endDate: _toNullableString(json['end_date']),
      status: _toString(json['status'], 'unknown'),
      weeksCompleted: _toInt(json['weeks_completed']),
      weeksRemaining: _toInt(json['weeks_remaining']),
      nextDue: json['next_due'] is Map
          ? NextDue.fromJson(
        Map<String, dynamic>.from(json['next_due']),
      )
          : null,
    );
  }

  double get repaymentProgress {
    if (totalRepayable <= 0) {
      return 0.0;
    }

    return (totalPaid / totalRepayable).clamp(0.0, 1.0);
  }
}

class NextDue {
  final int weekNumber;
  final String dueDate;
  final double amountDue;

  const NextDue({
    required this.weekNumber,
    required this.dueDate,
    required this.amountDue,
  });

  factory NextDue.fromJson(Map<String, dynamic> json) {
    return NextDue(
      weekNumber: _toInt(json['week_number']),
      dueDate: _toString(json['due_date'], ''),
      amountDue: _toDouble(json['amount_due']),
    );
  }
}

class LoanDetailData {
  final LoanFullDetail loan;
  final List<PaymentAdvice> paymentSchedule;
  final List<Map<String, dynamic>> repayments;
  final ApprovalStatusData? approvalStatus;

  const LoanDetailData({
    required this.loan,
    required this.paymentSchedule,
    required this.repayments,
    this.approvalStatus,
  });
}

class LoanFullDetail {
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
  final double totalPaid;
  final String? startDate;
  final String? endDate;
  final String status;
  final String? mpesaReference;
  final String? mpesaSentAt;
  final String? rejectionReason;

  const LoanFullDetail({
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
    required this.totalPaid,
    this.startDate,
    this.endDate,
    required this.status,
    this.mpesaReference,
    this.mpesaSentAt,
    this.rejectionReason,
  });

  factory LoanFullDetail.fromJson(Map<String, dynamic> json) {
    return LoanFullDetail(
      id: _toInt(json['id']),
      applicationNumber: _toString(
        json['application_number'],
        'N/A',
      ),
      memberName: _toString(
        json['member_name'],
        'Unknown Member',
      ),
      circle: _toInt(json['circle'], 1),
      amount: _toDouble(json['amount']),
      durationWeeks: _toInt(json['duration_weeks']),
      interestRate: _toDouble(json['interest_rate']),
      totalRepayable: _toDouble(json['total_repayable']),
      weeklyInstallment: _toDouble(json['weekly_installment']),
      outstandingBalance: _toDouble(
        json['outstanding_balance'],
      ),
      totalPaid: _toDouble(json['total_paid']),
      startDate: _toNullableString(json['start_date']),
      endDate: _toNullableString(json['end_date']),
      status: _toString(json['status'], 'unknown'),
      mpesaReference: _toNullableString(
        json['mpesa_reference'],
      ),
      mpesaSentAt: _toNullableString(
        json['mpesa_sent_at'],
      ),
      rejectionReason: _toNullableString(
        json['rejection_reason'],
      ),
    );
  }

  double get repaymentProgress {
    if (totalRepayable <= 0) {
      return 0.0;
    }

    return (totalPaid / totalRepayable).clamp(0.0, 1.0);
  }
}

class PaymentAdvice {
  final int weekNumber;
  final String dueDate;
  final double amountDue;
  final double amountPaid;
  final double shortfall;
  final String status;
  final String? paidAt;

  const PaymentAdvice({
    required this.weekNumber,
    required this.dueDate,
    required this.amountDue,
    required this.amountPaid,
    required this.shortfall,
    required this.status,
    this.paidAt,
  });

  factory PaymentAdvice.fromJson(Map<String, dynamic> json) {
    return PaymentAdvice(
      weekNumber: _toInt(json['week_number']),
      dueDate: _toString(json['due_date'], ''),
      amountDue: _toDouble(json['amount_due']),
      amountPaid: _toDouble(json['amount_paid']),
      shortfall: _toDouble(json['shortfall']),
      status: _toString(json['status'], 'pending'),
      paidAt: _toNullableString(json['paid_at']),
    );
  }

  bool get isPaid => status == 'paid';

  bool get isArrears => status == 'arrears';

  bool get isPending => status == 'pending';
}

class ApprovalStatusData {
  final int totalApprovers;
  final int approved;
  final int rejected;
  final int pending;
  final bool fullyApproved;
  final bool isBlocked;
  final List<ApproverItem> approvers;

  const ApprovalStatusData({
    required this.totalApprovers,
    required this.approved,
    required this.rejected,
    required this.pending,
    required this.fullyApproved,
    required this.isBlocked,
    required this.approvers,
  });

  factory ApprovalStatusData.fromJson(Map<String, dynamic> json) {
    final approversJson = json['approvers'];

    final List<ApproverItem> approvers = [];

    if (approversJson is List) {
      for (final item in approversJson) {
        if (item is Map) {
          approvers.add(
            ApproverItem.fromJson(
              Map<String, dynamic>.from(item),
            ),
          );
        }
      }
    }

    return ApprovalStatusData(
      totalApprovers: _toInt(json['total_approvers']),
      approved: _toInt(json['approved']),
      rejected: _toInt(json['rejected']),
      pending: _toInt(json['pending']),
      fullyApproved: _toBool(json['fully_approved']),
      isBlocked: _toBool(json['is_blocked']),
      approvers: approvers,
    );
  }
}

class ApproverItem {
  final String approverName;
  final String role;
  final String status;
  final String? notes;
  final String? actedAt;

  const ApproverItem({
    required this.approverName,
    required this.role,
    required this.status,
    this.notes,
    this.actedAt,
  });

  factory ApproverItem.fromJson(Map<String, dynamic> json) {
    return ApproverItem(
      approverName: _toString(
        json['approver'],
        'Unknown',
      ),
      role: _toString(
        json['role'],
        '',
      ),
      status: _toString(
        json['status'],
        'pending',
      ),
      notes: _toNullableString(json['notes']),
      actedAt: _toNullableString(json['acted_at']),
    );
  }
}

final loansProvider =
FutureProvider.family<LoansListData, int>((ref, groupId) async {
  final dio = ref.watch(dioProvider);

  final response = await dio.get(
    ApiConstants.loans(groupId),
  );

  final responseData = response.data;

  if (responseData is! Map) {
    throw const FormatException(
      'Invalid loans response from server.',
    );
  }

  final membersWithLoansData =
  responseData['members_with_loans'];

  final membersWithoutLoansData =
  responseData['members_without_loans'];

  final membersWithLoans = <MemberWithLoan>[];

  if (membersWithLoansData is List) {
    for (final item in membersWithLoansData) {
      if (item is Map) {
        membersWithLoans.add(
          MemberWithLoan.fromJson(
            Map<String, dynamic>.from(item),
          ),
        );
      }
    }
  }

  final membersWithoutLoans = <MemberWithoutLoan>[];

  if (membersWithoutLoansData is List) {
    for (final item in membersWithoutLoansData) {
      if (item is Map) {
        membersWithoutLoans.add(
          MemberWithoutLoan.fromJson(
            Map<String, dynamic>.from(item),
          ),
        );
      }
    }
  }

  Map<String, dynamic>? financialSummary;

  if (responseData['financial_summary'] is Map) {
    financialSummary = Map<String, dynamic>.from(
      responseData['financial_summary'],
    );
  }

  return LoansListData(
    membersWithLoans: membersWithLoans,
    membersWithoutLoans: membersWithoutLoans,
    nextMeetingDate: _toNullableString(
      responseData['next_meeting_date'],
    ),
    financialSummary: financialSummary,
  );
});

final loanDetailProvider =
FutureProvider.family<LoanDetailData, ({int groupId, int loanId})>(
      (ref, args) async {
    final dio = ref.watch(dioProvider);

    final results = await Future.wait([
      dio.get(
        ApiConstants.loan(
          args.groupId,
          args.loanId,
        ),
      ),
      dio.get(
        ApiConstants.paymentSchedule(
          args.groupId,
          args.loanId,
        ),
      ),
      dio.get(
        ApiConstants.loanRepayments(
          args.groupId,
          args.loanId,
        ),
      ),
      dio.get(
        ApiConstants.loanApprovals(
          args.groupId,
          args.loanId,
        ),
      ),
    ]);

    final loanResponse = results[0].data;
    final scheduleResponse = results[1].data;
    final repaymentResponse = results[2].data;
    final approvalResponse = results[3].data;

    final loanData = loanResponse['loan'];

    if (loanData is! Map) {
      throw const FormatException(
        'Loan details are missing from the server response.',
      );
    }

    final scheduleData =
        scheduleResponse['payment_schedule'] as List? ?? [];

    final repayData =
        repaymentResponse['repayment_history'] as List? ?? [];

    final approvalData =
    approvalResponse is Map
        ? approvalResponse
        : <String, dynamic>{};

    final approvalSummary =
    approvalData['approval_summary'];

    ApprovalStatusData? approvalStatus;

    if (approvalSummary is Map) {
      approvalStatus = ApprovalStatusData.fromJson({
        ...Map<String, dynamic>.from(approvalSummary),
        'approvers': approvalData['approvers'] ?? [],
      });
    }

    return LoanDetailData(
      loan: LoanFullDetail.fromJson(
        Map<String, dynamic>.from(loanData),
      ),
      paymentSchedule: scheduleData
          .whereType<Map>()
          .map(
            (item) => PaymentAdvice.fromJson(
          Map<String, dynamic>.from(item),
        ),
      )
          .toList(),
      repayments: repayData
          .whereType<Map>()
          .map(
            (item) => Map<String, dynamic>.from(item),
      )
          .toList(),
      approvalStatus: approvalStatus,
    );
  },
);

final myPendingApprovalsProvider =
FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final dio = ref.watch(dioProvider);

  final response = await dio.get('/my-approvals');

  final data = response.data;

  if (data is! Map || data['pending_approvals'] is! List) {
    return [];
  }

  return (data['pending_approvals'] as List)
      .whereType<Map>()
      .map(
        (item) => Map<String, dynamic>.from(item),
  )
      .toList();
});

class LoanActionsState {
  final bool isLoading;
  final String? error;

  const LoanActionsState({
    this.isLoading = false,
    this.error,
  });

  LoanActionsState copyWith({
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return LoanActionsState(
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : error ?? this.error,
    );
  }
}

class LoanActionsNotifier
    extends StateNotifier<LoanActionsState> {
  final Ref _ref;

  LoanActionsNotifier(this._ref)
      : super(const LoanActionsState());

  Future<bool> applyLoan({
    required int groupId,
    required int groupMemberId,
    required int circle,
    required double amount,
    required int durationWeeks,
  }) {
    return _doAction(() async {
      final dio = _ref.read(dioProvider);

      await dio.post(
        ApiConstants.loans(groupId),
        data: {
          'group_member_id': groupMemberId,
          'circle': circle,
          'amount': amount,
          'duration_weeks': durationWeeks,
        },
      );

      _ref.invalidate(loansProvider(groupId));
    });
  }

  Future<bool> actOnLoan({
    required int groupId,
    required int loanId,
    required String action,
    String? notes,
  }) {
    return _doAction(() async {
      final dio = _ref.read(dioProvider);

      await dio.post(
        ApiConstants.approveLoan(
          groupId,
          loanId,
        ),
        data: {
          'action': action,
          if (notes != null) 'notes': notes,
        },
      );

      _ref.invalidate(
        loanDetailProvider(
          (
          groupId: groupId,
          loanId: loanId,
          ),
        ),
      );

      _ref.invalidate(
        myPendingApprovalsProvider,
      );
    });
  }

  Future<bool> disburseLoan({
    required int groupId,
    required int loanId,
    required String mpesaReference,
  }) {
    return _doAction(() async {
      final dio = _ref.read(dioProvider);

      await dio.post(
        ApiConstants.disburseLoan(
          groupId,
          loanId,
        ),
        data: {
          'mpesa_reference': mpesaReference,
        },
      );

      _ref.invalidate(
        loansProvider(groupId),
      );

      _ref.invalidate(
        loanDetailProvider(
          (
          groupId: groupId,
          loanId: loanId,
          ),
        ),
      );
    });
  }

  Future<bool> reapplyLoan({
    required int groupId,
    required int loanId,
    required bool autoPopulate,
    int? circle,
    double? amount,
    int? durationWeeks,
  }) {
    return _doAction(() async {
      final dio = _ref.read(dioProvider);

      await dio.post(
        ApiConstants.reapplyLoan(
          groupId,
          loanId,
        ),
        data: {
          'auto_populate': autoPopulate,
          if (!autoPopulate && circle != null)
            'circle': circle,
          if (!autoPopulate && amount != null)
            'amount': amount,
          if (!autoPopulate && durationWeeks != null)
            'duration_weeks': durationWeeks,
        },
      );

      _ref.invalidate(
        loansProvider(groupId),
      );
    });
  }

  Future<bool> _doAction(
      Future<void> Function() action,
      ) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
    );

    try {
      await action();

      state = state.copyWith(
        isLoading: false,
      );

      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: extractException(e).message,
      );

      return false;
    }
  }
}

final loanActionsProvider =
StateNotifierProvider<
    LoanActionsNotifier,
    LoanActionsState>(
      (ref) => LoanActionsNotifier(ref),
);

int _toInt(dynamic value, [int defaultValue = 0]) {
  if (value == null) {
    return defaultValue;
  }

  if (value is int) {
    return value;
  }

  if (value is double) {
    return value.toInt();
  }

  return int.tryParse(value.toString()) ?? defaultValue;
}

double _toDouble(
    dynamic value, [
      double defaultValue = 0.0,
    ]) {
  if (value == null) {
    return defaultValue;
  }

  if (value is num) {
    return value.toDouble();
  }

  return double.tryParse(value.toString()) ?? defaultValue;
}

String _toString(
    dynamic value, [
      String defaultValue = '',
    ]) {
  if (value == null) {
    return defaultValue;
  }

  return value.toString();
}

String? _toNullableString(dynamic value) {
  if (value == null) {
    return null;
  }

  return value.toString();
}

bool _toBool(dynamic value) {
  if (value == null) {
    return false;
  }

  if (value is bool) {
    return value;
  }

  if (value is num) {
    return value != 0;
  }

  final text = value.toString().toLowerCase();

  return text == 'true' ||
      text == '1' ||
      text == 'yes';
}
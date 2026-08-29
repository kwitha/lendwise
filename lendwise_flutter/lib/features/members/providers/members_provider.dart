import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/providers/dio_provider.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/errors/app_exception.dart';

// ── Member Model ──────────────────────────────────────────────────
class MemberModel {
  final int id;
  final String name;
  final String groupRole;
  final double totalSavings;
  final int currentCircle;
  final String status;
  final String? joinedAt;
  final String? businessName;
  final String? businessLocation;
  final String? businessPermitNumber;
  final double? estimatedBusinessCapital;
  final String? homeAddress;
  final String? collateralDescription;
  final bool? registrationFeePaid;
  final String? mpesaNumber;
  final String? phone;
  final List<ActiveLoanSummary> activeLoans;

  const MemberModel({
    required this.id,
    required this.name,
    required this.groupRole,
    required this.totalSavings,
    required this.currentCircle,
    required this.status,
    this.joinedAt,
    this.businessName,
    this.businessLocation,
    this.businessPermitNumber,
    this.estimatedBusinessCapital,
    this.homeAddress,
    this.collateralDescription,
    this.registrationFeePaid,
    this.mpesaNumber,
    this.phone,
    this.activeLoans = const [],
  });

  factory MemberModel.fromJson(Map<String, dynamic> json) {
    return MemberModel(
      id:                         json['id'] as int,
      name:                       json['name'] as String,
      groupRole:                  json['group_role'] as String,
      totalSavings:               double.parse(
          json['total_savings']?.toString() ?? '0'),
      currentCircle:              json['current_circle'] as int? ?? 1,
      status:                     json['status'] as String,
      joinedAt:                   json['joined_at'] as String?,
      businessName:               json['business_name'] as String?,
      businessLocation:           json['business_location'] as String?,
      businessPermitNumber:       json['business_permit_number'] as String?,
      estimatedBusinessCapital:   json['estimated_business_capital'] != null
          ? double.parse(json['estimated_business_capital'].toString())
          : null,
      homeAddress:                json['home_address'] as String?,
      collateralDescription:      json['collateral_description'] as String?,
      registrationFeePaid:        json['registration_fee_paid'] as bool?,
      mpesaNumber:                json['mpesa_number'] as String?,
      phone:                      json['phone'] as String?,
      activeLoans:                (json['active_loans'] as List? ?? [])
          .map((l) => ActiveLoanSummary.fromJson(l))
          .toList(),
    );
  }

  bool get isActive       => status == 'active';
  bool get isLeader       =>
      ['chairperson', 'treasurer', 'secretary'].contains(groupRole);
  bool get hasActiveLoan  => activeLoans.isNotEmpty;
  bool get qualifiesC1    => totalSavings >= 500;
  bool get qualifiesC2    => totalSavings >= 600 && currentCircle >= 2;
}

class ActiveLoanSummary {
  final int id;
  final String applicationNumber;
  final int circle;
  final double amount;
  final double outstandingBalance;
  final double totalRepayable;
  final String? startDate;
  final String? endDate;
  final String status;

  const ActiveLoanSummary({
    required this.id,
    required this.applicationNumber,
    required this.circle,
    required this.amount,
    required this.outstandingBalance,
    required this.totalRepayable,
    this.startDate,
    this.endDate,
    required this.status,
  });

  factory ActiveLoanSummary.fromJson(Map<String, dynamic> json) {
    return ActiveLoanSummary(
      id:                 json['id'] as int,
      applicationNumber:  json['application_number'] as String,
      circle:             json['circle'] as int,
      amount:             double.parse(json['amount'].toString()),
      outstandingBalance: double.parse(
          json['outstanding_balance'].toString()),
      totalRepayable:     double.parse(json['total_repayable'].toString()),
      startDate:          json['start_date'] as String?,
      endDate:            json['end_date'] as String?,
      status:             json['status'] as String,
    );
  }
}

// ── Members List Provider ─────────────────────────────────────────
final membersProvider =
    FutureProvider.family<List<MemberModel>, int>((ref, groupId) async {
  final dio      = ref.watch(dioProvider);
  final response = await dio.get(ApiConstants.members(groupId));
  final list     = response.data['members'] as List;
  return list.map((m) => MemberModel.fromJson(m)).toList();
});

// ── Single Member Provider ────────────────────────────────────────
class MemberDetailData {
  final MemberModel member;
  final List<Map<String, dynamic>> savingsHistory;
  final List<Map<String, dynamic>> loanHistory;

  const MemberDetailData({
    required this.member,
    required this.savingsHistory,
    required this.loanHistory,
  });
}

final memberDetailProvider = FutureProvider.family<MemberDetailData,
    ({int groupId, int memberId})>((ref, args) async {
  final dio = ref.watch(dioProvider);

  final results = await Future.wait([
    dio.get(ApiConstants.member(args.groupId, args.memberId)),
    dio.get(ApiConstants.memberSavingsHistory(args.groupId, args.memberId)),
    dio.get(ApiConstants.memberLoanHistory(args.groupId, args.memberId)),
  ]);

  final memberData  = results[0].data['member'];
  final savingsData = results[1].data;
  final loansData   = results[2].data;

  return MemberDetailData(
    member:         MemberModel.fromJson(memberData),
    savingsHistory: (savingsData['savings_history'] as List? ?? [])
        .map((s) => s as Map<String, dynamic>)
        .toList(),
    loanHistory:    (loansData['loan_history'] as List? ?? [])
        .map((l) => l as Map<String, dynamic>)
        .toList(),
  );
});

// ── Member Actions Notifier ───────────────────────────────────────
class MemberActionsState {
  final bool isLoading;
  final String? error;

  const MemberActionsState({this.isLoading = false, this.error});

  MemberActionsState copyWith({
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) =>
      MemberActionsState(
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : error ?? this.error,
      );
}

class MemberActionsNotifier extends StateNotifier<MemberActionsState> {
  final Ref _ref;

  MemberActionsNotifier(this._ref) : super(const MemberActionsState());

  Future<bool> activateMember(int groupId, int memberId) =>
      _doAction(() async {
        final dio = _ref.read(dioProvider);
        await dio.post(ApiConstants.memberActivate(groupId, memberId));
        _ref.invalidate(membersProvider(groupId));
      });

  Future<bool> assignRole(
      int groupId, int memberId, String role) =>
      _doAction(() async {
        final dio = _ref.read(dioProvider);
        await dio.post(
          ApiConstants.memberAssignRole(groupId, memberId),
          data: {'group_role': role},
        );
        _ref.invalidate(membersProvider(groupId));
      });

  Future<bool> suspendMember(int groupId, int memberId) =>
      _doAction(() async {
        final dio = _ref.read(dioProvider);
        await dio.post(
          ApiConstants.member(groupId, memberId) + '/suspend',
        );
        _ref.invalidate(membersProvider(groupId));
      });

  Future<bool> reinstateMember(int groupId, int memberId) =>
      _doAction(() async {
        final dio = _ref.read(dioProvider);
        await dio.post(
          ApiConstants.member(groupId, memberId) + '/reinstate',
        );
        _ref.invalidate(membersProvider(groupId));
      });

  Future<bool> _doAction(Future<void> Function() action) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await action();
      state = state.copyWith(isLoading: false);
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

final memberActionsProvider =
    StateNotifierProvider<MemberActionsNotifier, MemberActionsState>((ref) {
  return MemberActionsNotifier(ref);
});

// ── Register Member State ─────────────────────────────────────────
class RegisterMemberState {
  final bool isLoading;
  final String? error;
  final bool success;

  const RegisterMemberState({
    this.isLoading = false,
    this.error,
    this.success = false,
  });

  RegisterMemberState copyWith({
    bool? isLoading,
    String? error,
    bool? success,
    bool clearError = false,
  }) =>
      RegisterMemberState(
        isLoading: isLoading ?? this.isLoading,
        error:     clearError ? null : error ?? this.error,
        success:   success ?? this.success,
      );
}

class RegisterMemberNotifier extends StateNotifier<RegisterMemberState> {
  final Ref _ref;

  RegisterMemberNotifier(this._ref) : super(const RegisterMemberState());

  Future<bool> register({
    required int groupId,
    required String name,
    required String email,
    required String password,
    required String phone,
    required String mpesaNumber,
    required String idNumber,
    required String businessName,
    String? businessPermitNumber,
    String? businessDescription,
    String? businessLocation,
    double? estimatedBusinessCapital,
    String? homeAddress,
    String? collateralDescription,
    required bool registrationFeePaid,
    String? registrationFeePaidAt,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final dio = _ref.read(dioProvider);
      await dio.post(
        ApiConstants.members(groupId),
        data: {
          'name':                       name,
          'email':                      email,
          'password':                   password,
          'password_confirmation':      password,
          'phone':                      phone,
          'mpesa_number':               mpesaNumber,
          'id_number':                  idNumber,
          'business_name':              businessName,
          if (businessPermitNumber != null)
            'business_permit_number':   businessPermitNumber,
          if (businessDescription != null)
            'business_description':     businessDescription,
          if (businessLocation != null)
            'business_location':        businessLocation,
          if (estimatedBusinessCapital != null)
            'estimated_business_capital': estimatedBusinessCapital,
          if (homeAddress != null) 'home_address': homeAddress,
          if (collateralDescription != null)
            'collateral_description':   collateralDescription,
          'registration_fee_paid':      registrationFeePaid,
          if (registrationFeePaidAt != null)
            'registration_fee_paid_at': registrationFeePaidAt,
        },
      );

      _ref.invalidate(membersProvider(groupId));
      state = state.copyWith(isLoading: false, success: true);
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

final registerMemberProvider =
    StateNotifierProvider<RegisterMemberNotifier, RegisterMemberState>(
        (ref) => RegisterMemberNotifier(ref));
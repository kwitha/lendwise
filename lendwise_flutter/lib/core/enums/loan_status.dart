enum LoanStatus {
  pending,
  approved,
  disbursed,
  active,
  completed,
  defaulted,
  rejected,
  expired;

  static LoanStatus fromString(String value) {
    return LoanStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => LoanStatus.pending,
    );
  }

  String get displayName => switch (this) {
    LoanStatus.pending   => 'Pending',
    LoanStatus.approved  => 'Approved',
    LoanStatus.disbursed => 'Disbursed',
    LoanStatus.active    => 'Active',
    LoanStatus.completed => 'Completed',
    LoanStatus.defaulted => 'Defaulted',
    LoanStatus.rejected  => 'Rejected',
    LoanStatus.expired   => 'Expired',
  };
}
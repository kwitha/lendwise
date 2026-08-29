enum UserRole {
  admin,
  loanOfficer,
  chairperson,
  treasurer,
  secretary,
  member;

  static UserRole fromString(String value) {
    return switch (value) {
      'admin'        => UserRole.admin,
      'loan_officer' => UserRole.loanOfficer,
      'chairperson'  => UserRole.chairperson,
      'treasurer'    => UserRole.treasurer,
      'secretary'    => UserRole.secretary,
      _              => UserRole.member,
    };
  }

  String get displayName => switch (this) {
    UserRole.admin       => 'Admin',
    UserRole.loanOfficer => 'Loan Officer',
    UserRole.chairperson => 'Chairperson',
    UserRole.treasurer   => 'Treasurer',
    UserRole.secretary   => 'Secretary',
    UserRole.member      => 'Member',
  };

  bool get isAdmin       => this == UserRole.admin;
  bool get isLoanOfficer => this == UserRole.loanOfficer;
  bool get isLeader      => [chairperson, treasurer, secretary].contains(this);
  bool get isMember      => this == UserRole.member;

  bool get canAccessTreasurerPage =>
    [admin, loanOfficer, chairperson, treasurer, secretary].contains(this);
}
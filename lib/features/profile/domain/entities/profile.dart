/// Pure Dart entity representing user profile and operational assignment data.
class Profile {
  const Profile({
    required this.id,
    required this.employeeId,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.department,
    required this.role,
    required this.currentShift,
    required this.assignedArea,
    required this.status,
    required this.lastActivity,
  });

  final String id;
  final String employeeId;
  final String fullName;
  final String email;
  final String phone;
  final String department;
  final String role;
  final String currentShift;
  final String assignedArea;
  final String status;
  final String lastActivity;
}

import '../../../domain/entities/profile.dart';

/// Isolated mock fixtures for User Profile.
abstract class MockProfileData {
  static const profile = Profile(
    id: 'usr-001',
    employeeId: 'EMP-09241',
    fullName: 'Operational Team',
    email: 'operational@gtdlogistics.co.id',
    phone: '+62 812 3456 7890',
    department: 'Operations & Logistics',
    role: 'Operations Staff',
    currentShift: '06:00 - 18:00 WIB',
    assignedArea: 'Pelabuhan Tanjung Priok',
    status: 'active',
    lastActivity: 'Unloading Tongkang Maju Jaya',
  );
}

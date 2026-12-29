import '../../domain/entities/assignment.dart';
import '../../domain/repositories/assignment_repository.dart';
import '../datasources/mock/mock_assignment_data.dart';

/// Concrete mock implementation of [AssignmentRepository].
class MockAssignmentRepository implements AssignmentRepository {
  MockAssignmentRepository({
    this.shouldThrowError = false,
    this.shouldReturnEmptyList = false,
  });

  final bool shouldThrowError;
  final bool shouldReturnEmptyList;

  @override
  Future<List<Assignment>> getAssignments() async {
    await Future.delayed(const Duration(milliseconds: 600));

    if (shouldThrowError) {
      throw Exception(
        'Unable to load assignments. Please check network connection.',
      );
    }

    if (shouldReturnEmptyList) {
      return [];
    }

    return MockAssignmentData.assignments;
  }

  @override
  Future<Assignment> getAssignmentById(String id) async {
    await Future.delayed(const Duration(milliseconds: 600));

    if (shouldThrowError) {
      throw Exception(
        'Unable to load assignment details. Please check network connection.',
      );
    }

    final assignments = MockAssignmentData.assignments;
    return assignments.firstWhere(
      (asg) => asg.id == id,
      orElse: () => assignments.first,
    );
  }

  @override
  Stream<List<Assignment>> watchAssignments() {
    return Stream.value(MockAssignmentData.assignments);
  }

  @override
  Stream<Assignment?> watchAssignmentById(String id) {
    final assignments = MockAssignmentData.assignments;
    return Stream.value(
      assignments.firstWhere(
        (asg) => asg.id == id,
        orElse: () => assignments.first,
      ),
    );
  }

  @override
  Future<void> requestCheckpointCompletion({
    required String sessionId,
    required String checkpointId,
  }) async {
    // Mock implementation for test scopes
  }

  @override
  Future<void> refreshAssignments({bool pruneStaleSessions = false}) async {}

  @override
  Future<void> refreshAssignmentById(String id) async {}

  @override
  Future<void> refreshCheckpoint(String sessionId, String checkpointId) async {}
}

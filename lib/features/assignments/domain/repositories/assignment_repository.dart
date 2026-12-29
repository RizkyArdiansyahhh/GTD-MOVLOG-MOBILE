import '../entities/assignment.dart';

/// Abstract domain repository contract for operational assignments / shipping sessions.
abstract class AssignmentRepository {
  /// Fetches the list of operational assignments for the current operator.
  Future<List<Assignment>> getAssignments();

  /// Fetches a single assignment details by ID.
  Future<Assignment> getAssignmentById(String id);

  /// Reactive stream of operational assignments list.
  Stream<List<Assignment>> watchAssignments();

  /// Reactive stream of a single assignment details by ID.
  Stream<Assignment?> watchAssignmentById(String id);

  /// Atomically flags checkpoint with is_pending_completion = true and enqueues COMPLETE_CHECKPOINT outbox.
  Future<void> requestCheckpointCompletion({
    required String sessionId,
    required String checkpointId,
  });

  /// Pulls latest sessions from server and selectively merges into local cache without overwriting dirty data.

  /// When [pruneStaleSessions] is true and all paginated pages from the server complete,
  /// clean local sessions absent from the server response are removed.
  Future<void> refreshAssignments({bool pruneStaleSessions = false});

  /// Pulls single session details and checkpoints from server and selectively merges into local cache.
  Future<void> refreshAssignmentById(String id);

  /// Pulls single checkpoint details from server and selectively merges into local cache.
  Future<void> refreshCheckpoint(String sessionId, String checkpointId);
}

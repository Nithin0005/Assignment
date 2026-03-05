import 'package:uuid/uuid.dart';

class IdempotencyHelper {
  static const Uuid _uuid = Uuid();

  /// Generate a globally unique action ID using UUID v4.
  static String generateActionId() => _uuid.v4();

  /// Returns true if the action has already been processed (duplicate).
  static bool isDuplicate(String actionId, Set<String> processedIds) =>
      processedIds.contains(actionId);
}

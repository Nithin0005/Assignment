import 'package:flutter_test/flutter_test.dart';
import 'package:assignment/core/utils/idempotency_helper.dart';

void main() {
  group('IdempotencyHelper — unit tests', () {
    test('generateActionId returns a valid UUID v4 string', () {
      final id = IdempotencyHelper.generateActionId();
      // UUID v4 format: xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx
      final uuidRegex = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
        caseSensitive: false,
      );
      expect(
        uuidRegex.hasMatch(id),
        isTrue,
        reason: 'Generated ID must be UUID v4 format',
      );
    });

    test('generateActionId produces unique IDs on every call', () {
      final ids = List.generate(
        100,
        (_) => IdempotencyHelper.generateActionId(),
      );
      final unique = ids.toSet();
      expect(
        unique.length,
        equals(100),
        reason: 'All generated IDs must be unique',
      );
    });

    test('isDuplicate returns false for a new action', () {
      final processed = <String>{};
      const actionId = 'action-123';
      expect(IdempotencyHelper.isDuplicate(actionId, processed), isFalse);
    });

    test('isDuplicate returns true for a previously processed action', () {
      const actionId = 'action-456';
      final processed = <String>{actionId};
      expect(IdempotencyHelper.isDuplicate(actionId, processed), isTrue);
    });
  });

  group('Queue deduplication — retry idempotency simulation', () {
    test(
      'backend processes action exactly once despite multiple retry attempts',
      () async {
        // Simulates: backend receives the same action 3 times (retries)
        // Only the first one should apply; subsequent ones are blocked
        final processedIds = <String>{};
        int appliedCount = 0;

        Future<void> mockBackendCall(String actionId) async {
          if (IdempotencyHelper.isDuplicate(actionId, processedIds)) {
            return; // idempotency guard
          }
          processedIds.add(actionId);
          appliedCount++;
        }

        const sameId = 'uuid-idempotency-test';
        await mockBackendCall(sameId);
        await mockBackendCall(sameId); // retry 1
        await mockBackendCall(sameId); // retry 2

        expect(
          appliedCount,
          equals(1),
          reason: 'Action must be applied exactly once regardless of retries',
        );
        expect(processedIds.length, equals(1));
      },
    );

    test('different action IDs are all processed independently', () async {
      final processedIds = <String>{};
      int appliedCount = 0;

      Future<void> mockBackendCall(String actionId) async {
        if (IdempotencyHelper.isDuplicate(actionId, processedIds)) return;
        processedIds.add(actionId);
        appliedCount++;
      }

      final ids = List.generate(5, (_) => IdempotencyHelper.generateActionId());
      for (final id in ids) {
        await mockBackendCall(id);
      }

      expect(
        appliedCount,
        equals(5),
        reason: 'All 5 distinct actions must be processed',
      );
    });

    test('Last-Write-Wins: newer timestamp overwrites older', () {
      final remote = <String, String>{};

      void applyLWW(String noteId, String incomingTs, String existingTs) {
        if (remote.containsKey(noteId)) {
          if (DateTime.parse(incomingTs).isAfter(DateTime.parse(existingTs))) {
            remote[noteId] = incomingTs;
          }
        } else {
          remote[noteId] = incomingTs;
        }
      }

      const noteId = 'note-lww-test';
      final older = '2024-01-01T10:00:00.000Z';
      final newer = '2024-01-01T12:00:00.000Z';

      applyLWW(noteId, older, '');
      applyLWW(noteId, newer, older); // newer wins
      applyLWW(noteId, older, newer); // older is rejected

      expect(
        remote[noteId],
        equals(newer),
        reason: 'Last-Write-Wins: the newest timestamp must always persist',
      );
    });
  });
}

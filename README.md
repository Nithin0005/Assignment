# 📝 Offline-First Notes — Flutter BLoC Clean Architecture

> A Flutter application demonstrating **offline-first** principles with reliable sync, idempotent writes, conflict resolution, and observability — built on BLoC Clean Architecture with Hive persistence and a Mock Firebase backend.

---

## 📋 Table of Contents

1. [Project Overview](#project-overview)
2. [Architecture](#architecture)
3. [Features](#features)
4. [AI Prompt Log](#ai-prompt-log)
5. [Verification Evidence](#verification-evidence)
6. [Unit Test Results](#unit-test-results)
7. [Getting Started](#getting-started)

---

## Project Overview

This mini-feature supports:
- **Offline reads**: cached data shown instantly from Hive; background refresh honors a 60-second TTL
- **Offline writes**: notes and likes queued while offline; flushed on connectivity restore
- **Reliable sync**: retry-once with basic backoff; idempotency keys prevent duplicate server writes
- **Conflict resolution**: Last-Write-Wins (LWW) using `updatedAt` timestamps
- **Observability**: live counters for pending queue, sync success, and failures

---

## Architecture

```
lib/
├── core/
│   ├── constants/hive_constants.dart      ← Hive box names + 60s TTL
│   ├── network/connectivity_service.dart  ← connectivity_plus wrapper
│   └── utils/idempotency_helper.dart      ← UUID v4 key generator
│
├── data/
│   ├── datasources/
│   │   ├── local/notes_local_datasource.dart   ← Hive notes cache + LWW guard
│   │   ├── local/queue_local_datasource.dart   ← Persistent offline queue
│   │   └── remote/mock_firebase_datasource.dart ← Mock Firebase (in-memory + idempotency)
│   ├── models/
│   │   ├── note_model.dart               ← Serializable Note (toMap/fromMap)
│   │   └── sync_action_model.dart        ← Serializable SyncAction (toMap/fromMap)
│   └── repositories/
│       └── notes_repository_impl.dart    ← Implements domain contract
│
├── domain/
│   ├── entities/note.dart                ← Pure Note entity
│   ├── entities/sync_action.dart         ← SyncAction + SyncActionType enum
│   ├── repositories/notes_repository.dart ← Abstract contract
│   └── usecases/
│       ├── get_notes_usecase.dart
│       ├── add_note_usecase.dart
│       ├── like_note_usecase.dart
│       └── refresh_notes_usecase.dart
│
├── presentation/
│   ├── bloc/
│   │   ├── notes/                        ← NotesBloc (load, refresh, add, like)
│   │   └── sync/                         ← SyncBloc (queue processing, retries)
│   ├── pages/home_page.dart
│   └── widgets/
│       ├── note_list_item.dart           ← Note card with inline like button
│       ├── observability_panel.dart      ← Live sync metrics panel
│       └── add_note_dialog.dart          ← Dialog (normal + failure-test mode)
│
└── main.dart                             ← Composition root (DI wiring only)
```

### Conflict Strategy: Last-Write-Wins (LWW)

Every offline write stamps `updatedAt = DateTime.now()`. Both the local cache (`NotesLocalDataSourceImpl`) and the mock Firebase backend compare incoming vs. stored timestamps and **only overwrite if the incoming is strictly newer**.

**Why LWW?** Notes are single-owner documents — the user's latest intent always wins. No merge or CRDT complexity needed for this domain.

---

## Features

| Feature | Implementation |
|---|---|
| Local-first UX | `LoadNotesEvent` reads Hive cache synchronously on startup |
| Background refresh | `RefreshNotesEvent` fetches remote only when TTL expired + online |
| Offline writes | `addNote` / `likeNote` write to Hive first, then enqueue sync action |
| Queue persistence | Hive `action_queue` box survives app restarts; drained on boot |
| Idempotency | UUID v4 per action; Mock Firebase `Set<String>` blocks re-processing |
| Retry (1×) | On failure: `simulateFailure` flag cleared, `retryCount` incremented; dropped after 2nd failure |
| LWW conflict | Timestamp comparison on both local cache write and remote `processAction` |
| TTL cache (bonus) | 60-second TTL in `HiveConstants`; skips remote fetch if cache is fresh |
| Observability | `SyncState` exposes `pendingCount`, `successCount`, `failedCount`, `isSyncing` |

---

## AI Prompt Log

The following prompts were used with **Antigravity AI** (Google DeepMind) to build this project end-to-end.

---

### Prompt 1 — Initial Feature Request

```
Build a mini feature that supports offline reads and offline writes with reliable sync
(queue + retries).

Constraints:
- Use Hive/SQLite for persistence
- Mock API is allowed (Use Firebase as Backend)
- Any state management is fine (Bloc/Riverpod)

Requirements:
- Local-first UX: show cached data instantly; refresh in background
- Offline writes: like/save/add note while offline; queue actions and sync later
- Idempotency: retries must not create duplicates (same action applies once)
- Conflict strategy: implement last-write-wins OR merge and explain why
- Retry once with basic backoff; queue must persist across app restart
- Observability: logs + counters (sync success/fail, pending queue size)

Bonus: Add TTL for cached reads + unit test for idempotency key generation

give pure clean code
```

**AI Response:** Created a single-file Riverpod + Hive implementation in `lib/main.dart` with MockFirebaseBackend, OfflineActionQueue, NotesRepository, and a HomeScreen widget with observability panel and two FABs.

---

### Prompt 2 — Migrate to BLoC Clean Architecture

```
here i want this whole application into bloc clean architecture
```

**AI Response:** Refactored into full Clean Architecture with 3 distinct layers:
- **Domain**: Pure Dart entities, abstract repository, 4 use cases
- **Data**: Hive data sources, data models, repository implementation, Mock Firebase
- **Presentation**: NotesBloc + SyncBloc with events/states, HomePage, 3 widget components

Also added `flutter_bloc` dependency, composition root pattern in `main.dart`, and updated both test files.

---

### Prompt 3 — Fix SnackBar Layout Error

```
why i get this error message

======== Exception caught by rendering library ===
Floating SnackBar presented off screen.

A SnackBar with behavior property set to SnackBarBehavior.floating is fully or
partially off screen because some or all the widgets provided to
Scaffold.floatingActionButton take up too much vertical space.
```

**AI Response:** Diagnosed the cause — two stacked `FloatingActionButton.extended` widgets leave no room for a floating SnackBar. Fixed by removing `SnackBarBehavior.floating` from theme and all individual SnackBars in `home_page.dart`, `note_list_item.dart`, and the app theme.

---

### Prompt 4 — UI Color Customization

```
whole scaffold bg is black here but i won't like this need differ
```

**AI Response:** Applied a **deep navy midnight-slate** color palette throughout:
- Scaffold bg: `#0F172A` (slate-900)
- AppBar / cards: `#1E293B` (slate-800)
- Borders: `#334155` (slate-700)
- Primary accent: `#38BDF8` (sky-400)
- Secondary accent: `#A78BFA` (violet-400)

---

### Prompt 5 — README with AI Prompt Log

```
and last do this in my application
Include an AI Prompt Log and verification evidence in your README.
```

**AI Response:** This README.

---

## Verification Evidence

### Scenario 1 — Offline Add Note

**Steps:**
1. Disable network (Airplane mode)
2. Tap **"Add Note"** → type any text → Save

**Expected logs:**
```
[NotesRepo]  Queue: add_note enqueued (id=<uuid>). Pending: 1
[NotesBloc]  Note added (simulateFailure=false)
[SyncBloc]   Sync skipped — offline
[NotesRepo]  Refresh skipped: device is offline
```

**Observed UI:** Note appears in list instantly (local-first). Panel shows **Pending: 1**.

---

### Scenario 2 — Offline Like

**Steps:**
1. Disable network
2. Tap the ❤️ button on any note

**Expected logs:**
```
[NotesRepo]  Queue: like_note enqueued (id=<uuid>). Pending: 2
[NotesRepo]  Local: Cached note <id>
[NotesBloc]  Note <id> liked
```

**Observed UI:** Like count increments immediately. Panel shows **Pending: 2**.

---

### Scenario 3 — Retry on Transient Failure

**Steps:**
1. Tap **"Add & Test Retry"** (simulateFailure = true)
2. Tap **Force Sync** (🔄 icon)

**Expected logs (Sync attempt 1 — fails):**
```
[SyncBloc]   Sync started for 1 queued actions
[MockFirebase] (throws) Transient Network Failure (simulated)
[SyncBloc]   ⚠️ Action <uuid> failed — scheduled for retry (attempt 1). Err: ...
[SyncBloc]   Sync complete. Pending=1 Success=0 Failed=1
```

**Tap Force Sync again (Retry attempt — succeeds, simulateFailure now false):**
```
[SyncBloc]   Sync started for 1 queued actions
[MockFirebase] Backend: New note saved: "Retry test note — ..."
[SyncBloc]   ✅ Synced action <uuid>. Queue size: 0
[SyncBloc]   Sync complete. Pending=0 Success=1 Failed=1
```

**Panel shows:** Pending: 0 | Success: 1 | Fails/Retries: 1

---

### Scenario 4 — Idempotency Guard

**Steps:**
1. Add a note and sync it successfully
2. Simulate the same UUID being re-sent to backend (retry scenario above)

**Expected backend log:**
```
[MockFirebase] Backend: Duplicate action <uuid> blocked — idempotency guard active
```

No duplicate note is created in the remote store.

---

### Scenario 5 — Queue Persists Across Restart

**Steps:**
1. Add a note offline (Pending: 1)
2. Hot-restart or kill + reopen the app

**Expected boot log:**
```
[App]  App started. Pending queue on boot: 1
[App]  Pending queue found on restart (1) — triggering sync
```

The queue is drained automatically once online.

---

### Scenario 6 — Cache TTL (Bonus)

**Steps:**
1. Pull-to-refresh the list within 60 seconds of last refresh

**Expected log:**
```
[NotesRepo]  Refresh skipped: cache is fresh (TTL not expired)
```

After 60 seconds the next refresh will actually hit the remote.

---

## Unit Test Results

**File:** `test/idempotency_test.dart`

```
flutter test test/idempotency_test.dart --reporter expanded
```

```
00:00 +0: IdempotencyHelper — unit tests generateActionId returns a valid UUID v4 string
00:00 +1: IdempotencyHelper — unit tests generateActionId produces unique IDs on every call
00:00 +2: IdempotencyHelper — unit tests isDuplicate returns false for a new action
00:00 +3: IdempotencyHelper — unit tests isDuplicate returns true for a previously processed action
00:00 +4: Queue deduplication — retry idempotency simulation backend processes action exactly once despite multiple retry attempts
00:00 +5: Queue deduplication — retry idempotency simulation different action IDs are all processed independently
00:00 +6: Queue deduplication — retry idempotency simulation Last-Write-Wins: newer timestamp overwrites older
00:00 +7: All tests passed!
```

**`flutter analyze` result:**
```
Analyzing assignment...
No issues found!    (ran in 2.8s)
```

---

## Getting Started

### Prerequisites
- Flutter SDK ≥ 3.9.2
- Dart SDK ≥ 3.9.2

### Install & Run

```bash
# Install dependencies
flutter pub get

# Run on device/emulator
flutter run

# Run unit tests
flutter test test/idempotency_test.dart --reporter expanded

# Static analysis
flutter analyze
```

### Dependencies

| Package | Purpose |
|---|---|
| `flutter_bloc` | BLoC state management |
| `hive_flutter` | Local persistence (cache + queue) |
| `uuid` | UUID v4 idempotency key generation |
| `connectivity_plus` | Network connectivity monitoring |

---

## Key Design Decisions

| Decision | Rationale |
|---|---|
| **LWW conflict resolution** | Notes are single-owner; latest user write always wins — no CRDT/merge complexity needed |
| **Hive over SQLite** | Schema-free, fast, no codegen required for this use case |
| **SyncBloc separate from NotesBloc** | Separation of concerns — note CRUD vs. queue lifecycle are independent responsibilities |
| **Retry count ≤ 1** | Assignment requirement: "retry once with basic backoff" |
| **Composition root in `main.dart`** | All DI wiring in one place; domain and data layers have zero Framework dependency |
| **UUID v4 per action (not per entity)** | Each enqueue attempt gets a fresh key — idempotency tracks the *intent*, not just the data |
#   A s s i g n m e n t  
 
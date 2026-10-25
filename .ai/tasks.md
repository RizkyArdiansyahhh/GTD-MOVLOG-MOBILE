# Development Tasks & Roadmap — GTD Logistics Mobile App

This document tracks the phased development roadmap for **GTD Logistics Mobile App**.

---

## Roadmap Phases Overview

```text
Phase 1: Foundation Setup  ──▶  Phase 2: Auth UI  ──▶  Phase 3: Main Features UI  ──▶  Phase 4: API Integration (WAITING FOR API)
```

---

## Phase 1 — Foundation & Core Infrastructure

- [x] Establish AI Agent Documentation & Rules (`AGENTS.md`, `docs/`, `.ai/`)
- [x] Flutter foundation package setup (`pubspec.yaml`: `flutter_riverpod`, `go_router`, `google_fonts`)
- [x] Core directory structure setup (`lib/core/`, `lib/shared/`, `lib/features/`)
- [x] App Theme & Design Tokens setup (`lib/core/theme/`: `#1C2D44`, `#F8C944`, Plus Jakarta Sans)
- [x] GoRouter Router configuration (`lib/core/router/app_router.dart`)
- [x] Riverpod root initialization in `main.dart` (`ProviderScope` + `MaterialApp.router`)
- [x] Shared reusable UI components (`lib/shared/widgets/`):
  - [x] Custom primary/secondary buttons (`gtd_button.dart`)
  - [x] Custom text input fields (`gtd_text_field.dart`)
  - [x] Custom cards (`gtd_card.dart`)
  - [x] Logistics Status Badges (`gtd_status_badge.dart` - presentation defaults)
  - [x] Loading (`gtd_loading.dart`), Empty state (`gtd_empty_state.dart`), and Error retry widgets (`gtd_error_state.dart`)
- [ ] Mock Data Architecture Foundation (`lib/features/auth/domain/`, etc.)

---

## Phase 2 — Authentication UI & Simulated State

- [x] Splash Screen UI (`splash_screen.dart` - GTD brand & navigation to `/login`)
- [x] Login Screen UI (`login_screen.dart` - Username/Password fields, validation rules)
- [x] Login loading state & error banner presentation (`GtdButton` & `GtdCard` error feedback)
- [x] `MockAuthRepository` & Auth Riverpod `loginNotifierProvider`
- [x] Login flow simulation (`/` → `/login`)
- [ ] Logout dialog & session reset simulation (Deferred to Dashboard / Profile UI phase)

---

## Phase 3 — Main Application UI & Mock Repositories

- [x] **Dashboard Module** (`lib/features/dashboard/`):
  - [x] Summary Banner & Shift status UI (`dashboard_screen.dart` - Navy header & mock user avatar)
  - [x] Shipment & Delivery metrics cards (`GtdCard` overview grid & status breakdown)
  - [x] Recent Activity Feed list & item widgets (`GtdStatusBadge` items)
  - [x] **Assignment Module (Phase 4A)** (`lib/features/assignments/`):
  - [x] Assignment List Screen / Buat Laporan UI (`assignment_list_screen.dart`)
  - [x] Operational Assignment Card & Activity Item (`AssignmentCard` & `AssignmentActivityItem`)
  - [x] `MockAssignmentRepository` & Riverpod state (`assignmentListProvider`)
- [x] **Activity Report Module (Phase 4B)** (`lib/features/reports/`):
  - [x] Activity Report Form Screen (`activity_report_screen.dart`)
  - [x] Report Camera UI Simulation Screen (`report_camera_screen.dart`)
  - [x] Report Success Screen (`report_success_screen.dart`)
  - [x] Photo & Form Section Widgets (`ReportPhotoSection` & `ReportFormSection`)
  - [x] `MockReportRepository` & Riverpod state (`reportDraftProvider` & `reportSubmissionNotifierProvider`)
- [ ] **Shipment Module** (`lib/features/shipment/`):
  - [ ] Shipment List Screen with search bar & status filter chips
  - [ ] Shipment Card item widget
  - [ ] Shipment Detail Screen (Package info, status timeline)
  - [ ] `ShipmentRepository` interface & `MockShipmentRepository`
- [ ] **Delivery Module** (`lib/features/delivery/`):
  - [ ] Assigned Delivery List Screen
  - [ ] Delivery Task Detail Screen
  - [ ] Update Delivery Status Sheet / Modal
  - [ ] Proof of Delivery (POD) UI placeholder (Recipient name, Signature placeholder, Photo placeholder)
  - [ ] `DeliveryRepository` interface & `MockDeliveryRepository`
- [x] **Profile Module (Phase 5)** (`lib/features/profile/`):
  - [x] Profile Screen UI (`profile_screen.dart` - User details, Operational info, Account actions)
  - [x] Account Settings Screen UI (`settings_screen.dart` - Appearance preferences, App info tiles)
  - [x] Logout confirmation dialog (`logout_dialog.dart`)
  - [x] `MockProfileRepository` & Profile Riverpod state (`profileProvider` & `logoutNotifierProvider`)

---

## Phase 4 — Real API Integration

> **STATUS: WAITING FOR LARAVEL REST API**

- [ ] *DO NOT START UNTIL LARAVEL API CONTRACT IS FINALIZED*
- [ ] Implement Dio HTTP Client & Auth Bearer Token Interceptor
- [ ] Implement `Flutter Secure Storage` token persistence service
- [ ] Implement `ApiAuthRepository`
- [ ] Implement `ApiShipmentRepository`
- [ ] Implement `ApiDeliveryRepository`
- [ ] Swap Riverpod provider bindings from Mock Repositories to API Repositories
- [ ] End-to-end authentication & live data integration testing

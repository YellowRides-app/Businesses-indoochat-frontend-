# IndooChat Business — Flutter app (frontend only)

Android + iOS frontend for IndooChat Business. Only the UI is here: it has **no demo data**.
There are no sample customers, chats, products, orders or call history. Everything on screen
is what the user creates in the app.

The backend is not connected yet. Until it is, the app runs on an empty in-memory store
(`lib/data/mock/mock_backend.dart`), so every screen opens and works, but nothing is saved
after the app closes. The dedicated IndooChat Business backend plugs in later
(PostgreSQL + ScyllaDB + Redis). The contract it must meet is in `docs/BACKEND_CONTRACT.md`.
This app does not use the live consumer IndooChat backend or its data.

## Run

Needs Flutter 3.50+ (Xcode for iOS, Android SDK for Android).

```bash
flutter pub get
flutter run            # on a connected phone, emulator or simulator
```

Login before the backend is connected: enter any phone number, then any 4-digit code.

## Connecting the backend

1. Write `Api*Repository` classes (HTTP + WebSocket) that implement the interfaces in
   `lib/data/repositories/repositories.dart`.
2. Swap them in for `MockBackend` in `lib/app.dart` (one place).
3. No screen code changes.

**Settings → Backend Trace (Dev)** lists every call the app makes and the store
(PostgreSQL / ScyllaDB / Redis) it maps to.

Numbers that need server-side analytics (catalog views, daily message history,
average reply time) show 0 or "—" until the backend sends them.

## Structure

```
lib/
  main.dart, app.dart            entry + backend wiring (swap MockBackend here)
  core/theme/                    Serene Blue Light design tokens & typography
  core/widgets/                  shared UI (buttons, chips, toggles, rows…)
  data/models/                   domain models
  data/repositories/             backend contracts the UI depends on
  data/mock/                     empty in-memory store used until the backend exists
  data/backend_trace.dart        logs which store each call would hit
  state/app_state.dart           app state (ChangeNotifier + provider)
  features/
    onboarding/                  phone login, OTP, language, profile setup
    home/                        5-tab shell
    chats/                       inbox, chat, labels, translation sheets, starred
    updates/ calls/ camera/
    tools/                       catalog, quick replies, greeting/away,
                                 broadcast, events, groups, insights
    settings/                    settings, profile hub, translation, packs, devices, trace
docs/BACKEND_CONTRACT.md         endpoints, stores and JSON the UI expects
```

## Not in this app (by instruction)

No payments, no Business AI Assistant, no color labels, no appointments (events only),
no ads / "Advertise on IndooChat".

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

## Theme and chat look

**Settings → Chats** sets the look for the whole app:

- **Visual theme:** Follow system, Vibrant light, Onyx dark, or Smart schedule (dark from 8 PM to 7 AM)
- **Theme collections (12):** Signature Blue, Emerald, Violet, Rose, Lagoon and more. Each sets the app's
  accent colour, the sent-message colour and the chat background, in light and dark
- **Chat wallpaper (32):** Default, Minimal, 12 solid colours, 12 gradients, 6 patterns (dots, grid, waves),
  or a photo from the gallery
- **Wallpaper dimming:** darkens any wallpaper (0–80%)
- **Bubble style:** follow the theme, or one of 9 colours for your sent messages
- **Font size:** small, medium or large message text

**⋯ → Chat theme** inside a chat shows the same page. There the theme collection, wallpaper, dimming
and bubble style apply only to that chat; visual theme and font size still apply to the whole app.
A collection picked for a chat also colours the buttons, links and sheets inside that chat
(`lib/core/theme/accent_scope.dart`). **Use app default for this chat** removes the chat's own look.

These are device settings. They are saved on the phone (`appearance.json` in the app's
documents folder) and are not sent to the backend. Colours come from `lib/core/theme/app_colors.dart`,
where every token has a light and a dark value; the collections, wallpapers and bubble colours are
listed in `lib/state/appearance.dart`.

## Structure

```
lib/
  main.dart, app.dart            entry + backend wiring (swap MockBackend here)
  core/theme/                    Serene Blue design tokens (light + dark) & typography
  core/widgets/                  shared UI (buttons, chips, toggles, rows…)
  data/models/                   domain models
  data/repositories/             backend contracts the UI depends on
  data/mock/                     empty in-memory store used until the backend exists
  data/backend_trace.dart        logs which store each call would hit
  state/app_state.dart           app state (ChangeNotifier + provider)
  state/appearance.dart          theme, collections, wallpapers, bubble style, font size, per-chat looks (saved on the phone)
  features/
    onboarding/                  phone login, OTP, language, profile setup
    home/                        5-tab shell
    chats/                       inbox, chat, labels, translation sheets, starred
    updates/ calls/ camera/
    tools/                       catalog, quick replies, greeting/away,
                                 broadcast, events, groups, insights
    settings/                    settings, chats (theme), profile hub, translation, packs, devices, trace
docs/BACKEND_CONTRACT.md         endpoints, stores and JSON the UI expects
```

## Not in this app (by instruction)

No payments, no Business AI Assistant, no color labels, no appointments (events only),
no ads / "Advertise on IndooChat".

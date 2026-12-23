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

## Brand: logo, colours, splash

| Colour | Hex | Used for |
| --- | --- | --- |
| Deep Emerald Teal | `#0B6E69` | buttons, links, sent messages |
| Midnight Blue | `#073B4C` | end of the button and logo gradient |
| Saffron Gold | `#F4A62A` | unread badges, stars, call timer, the dot in the logo |
| Muted Teal | `#134E4A` | text on tinted chips, sent messages in dark mode |
| Deep Slate | `#0E161A` | text, dark mode background |
| Off-White | `#E8EEF0` | chat background, splash |

They live in `lib/core/theme/app_colors.dart`. Greys, borders and the lighter teal for dark mode
are made from them; green, red and orange stay for status (in stock, error, pending).

The logo is drawn in code (`lib/core/widgets/brand_logo.dart`), so it is sharp at every size.
`swift tool/make_icons.swift` redraws the iOS icons, the iOS launch image and the older Android icons
from the same geometry; Android's adaptive icon and splash are the vector files in `res/drawable`.

**Splash:** the phone's own launch screen shows the logo, then `lib/features/splash/` adds
"IndooChat Business" under it and opens the login page.

## Phones, foldables and tablets

The layout follows the **window size**, not the device model, so it also adapts to folding,
rotation and split screen (`lib/core/layout/adaptive.dart`):

| Window width | Layout |
| --- | --- |
| under 600 | bottom tab bar, one page at a time |
| 600 to 700 | tabs in a rail on the left |
| 700 and up | rail, list and the open page side by side (chat next to the inbox) |

- An open chat, and what is typed in it, stays when the window changes size.
- Open pages with `openPage(context, page)`; use `openFullScreen` for calls, camera and photo viewers.
- Wrap page bodies in `PageWidth` and use `showAppSheet` for bottom sheets, so they fit every size.

`flutter test` opens every screen at 18 device sizes, upright and sideways, and fails if anything is cut off.

## Theme and chat look

**Settings → Chats** sets the look for the whole app:

- **Visual theme:** Follow system, Vibrant light, Onyx dark, or Smart schedule (dark from 8 PM to 7 AM)
- **Theme collections (13):** IndooChat Teal (the brand, default), Emerald, Violet, Rose, Signature Blue and more. Each sets the app's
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
  core/theme/                    brand colours (light + dark) & typography
  core/layout/                   phone / tablet / foldable layout, page opening, bottom sheets
  core/widgets/                  shared UI (buttons, chips, toggles, rows…)
  data/models/                   domain models
  data/repositories/             backend contracts the UI depends on
  data/mock/                     empty in-memory store used until the backend exists
  data/backend_trace.dart        logs which store each call would hit
  state/app_state.dart           app state (ChangeNotifier + provider)
  state/appearance.dart          theme, collections, wallpapers, bubble style, font size, per-chat looks (saved on the phone)
  features/
    splash/                      logo + name while the app opens
    onboarding/                  phone login, OTP, language, profile setup
    home/                        5-tab shell
    chats/                       inbox, chat, labels, translation sheets, starred
    updates/ calls/ camera/
    tools/                       catalog, quick replies, greeting/away,
                                 broadcast, events, groups, insights
    settings/                    settings, chats (theme), profile hub, translation, packs, devices, trace
test/responsive_test.dart        every screen at every device size
tool/make_icons.swift            redraws the app icons
docs/BACKEND_CONTRACT.md         endpoints, stores and JSON the UI expects
```

## Not in this app (by instruction)

No payments, no Business AI Assistant, no color labels, no appointments (events only),
no ads / "Advertise on IndooChat".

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

**Settings → Help and feedback → Backend Trace (Dev)** lists every call the app makes and the store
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

**Settings → Appearance** (theme, collections) and **Settings → Chats** (wallpaper, bubbles) set the look for the whole app:

- **Visual theme:** Follow system, Vibrant light, Onyx dark, or Smart schedule (dark from 8 PM to 7 AM)
- **Theme collections (13):** IndooChat Teal (the brand, default), Emerald, Violet, Rose, Signature Blue and more. Each sets the app's
  accent colour, the sent-message colour and the chat background, in light and dark
- **Chat wallpaper (32):** Default, Minimal, 12 solid colours, 12 gradients, 6 patterns (dots, grid, waves),
  or a photo from the gallery
- **Wallpaper dimming:** darkens any wallpaper (0–80%)
- **Bubble style:** follow the theme, or one of 9 colours for your sent messages

**⋯ → Chat theme** inside a chat shows the same page. There the theme collection, wallpaper, dimming
and bubble style apply only to that chat; the visual theme still applies to the whole app.
A collection picked for a chat also colours the buttons, links and sheets inside that chat
(`lib/core/theme/accent_scope.dart`). **Use app default for this chat** removes the chat's own look.

These are device settings. They are saved on the phone (`appearance.json` in the app's
documents folder) and are not sent to the backend. Colours come from `lib/core/theme/app_colors.dart`,
where every token has a light and a dark value; the collections, wallpapers and bubble colours are
listed in `lib/state/appearance.dart`.

## Speed and cache

- A chat that was opened before shows its messages at once and refreshes them behind
  (`AppState.openConversation`). Messages stay in memory only, and logging out clears them.
- Photos are decoded at the size they are shown (`core/media/local_photo.dart`), so many more
  fit in Flutter's image cache.
- Chats are built from the newest message up; older ones are built as you scroll.
- A tab is built when it is first opened, and does not rebuild while another one is on screen.
- Themes and text styles are built once and reused.

## Language Intelligence

Settings → Language Intelligence works like the same page in IndooChat:

- **Private Mode** (default) and **On-demand**: nothing is translated on its own. Tapping a customer
  message translates it on the phone, offers the missing language as a download, or asks before
  sending that one message online.
- **Smart Mode**: customer messages and the chat list are translated as they arrive.

`lib/data/translation_plan.dart` decides the route before any text leaves the phone; `AppState` keeps
the translations (in memory, cleared at log out) and calls the server only in Smart Mode or after a
yes for that message. The mode, Wi-Fi only and downloaded languages are saved on the phone.

`TranslationRepository` is where the real engines go: the phone's language packs (for example Google
ML Kit) and `POST /translate`. Until then no text is really translated and no pack is really downloaded.

`lib/data/models/languages.dart` holds 432 languages: the 42 IndooChat app languages first, then the
rest of what Google Translate and MADLAD-400 support. 59 of them have a pack for the phone. The app's
own menus have their own list (App Language, below). Once the backend is connected, `GET /translate/languages` replaces the list.

## App Language

**Settings → App Language** changes the language of the app's own menus, buttons and dates. It has the same 42
languages as IndooChat. The first start uses the phone's language when the app has it, otherwise English.
The choice is saved on the phone. Only the words change: icons, logo and buttons stay in the same place, in Urdu, Arabic and Hebrew too.

- The words are in `assets/l10n/<code>.json`: English text → translation. Every language covers the whole
  app, about 990 texts each (pt-BR and pt-PT share one file). Backend Trace, a page for developers, stays in English.
  A new text stays in English until it is added to the files. The translations were written by AI: ask someone who
  speaks the language to read a file before release.
- In code, write `tr('Order {0}', [id])`. The shared widgets (`TopBar`, `NavRow`, `PrimaryButton`, `showToast`…)
  translate their own labels. Texts sent to customers go through `forCustomer(() => …)` and stay in English.
- `test/app_language_test.dart` fails when a file has a text the app no longer uses or a wrong `{0}`.
- `flutter test --tags languages` opens every page and window in six languages and fails when a text does not fit.
  Other languages: `flutter test --tags languages --dart-define=LANGS=fr,ja`.

## Translation plan

**Settings → Language Intelligence → Translation plan** shows the price, characters left, days left and what is included, from
`GET /subscription`. Payment is not part of the app: without a running plan the button only says so.

## Settings

Settings is not in the bottom bar. It opens from the "+" menu of Chats and Updates:

- On top: business photo, QR code, "+" (accounts on this phone, "Add another account") and "Reserve username"
- **Reserve username:** a new name, or the one from the Instagram or Facebook page. It becomes the chat link `indoo.biz/@name`
- **More accounts:** `lib/state/accounts.dart` keeps one `AppState` per account; switching starts the app with that account's data
- Then: linked devices, account, privacy, lists, chats, appearance, events, notifications, storage and data,
  Facebook and Instagram, app language, language intelligence, help and feedback, invite a contact

## Structure

```
lib/
  main.dart, app.dart            entry + backend wiring (swap MockBackend here)
  core/theme/                    brand colours (light + dark) & typography
  core/layout/                   phone / tablet / foldable layout, page opening, bottom sheets
  core/widgets/                  shared UI (buttons, chips, toggles, rows…)
  core/l10n/                     app language and tr()
  data/models/                   domain models
  data/translation_plan.dart     how a message can be translated: phone, download or online
  data/repositories/             backend contracts the UI depends on
  data/mock/                     empty in-memory store used until the backend exists
  data/backend_trace.dart        logs which store each call would hit
  state/app_state.dart           app state (ChangeNotifier + provider)
  state/accounts.dart            the accounts on this phone, one AppState each
  state/appearance.dart          theme, collections, wallpapers, bubble style, per-chat looks (saved on the phone)
  features/
    splash/                      logo + name while the app opens
    onboarding/                  phone login, OTP, language, profile setup
    home/                        4-tab shell
    chats/                       inbox, chat, labels, translation sheets, starred
    updates/                     status (add, privacy, archive) and channels, all from the Updates tab
    calls/ camera/
    tools/                       the Tools tab (last 7 days, grow, organise, manage, help): catalog of products
                                 and services, quick replies, greeting, away, broadcast, events, groups,
                                 insights, Instagram / Facebook links
    settings/                    settings, chats (theme), profile hub, language intelligence, devices, trace
test/responsive_test.dart        every screen at every device size
test/translation_test.dart       what each translation mode may do
test/updates_test.dart           status, archive, privacy, channels and the "+" menu of Updates
test/settings_test.dart         rows of Settings, search, username, more than one account
test/tools_test.dart             order and pages of Tools, services, Instagram / Facebook links
test/smooth_test.dart            chat list, message cache, hidden tabs, language list
tool/make_icons.swift            redraws the app icons
docs/BACKEND_CONTRACT.md         endpoints, stores and JSON the UI expects
```

## Not in this app (by instruction)

No payments, no Business AI Assistant, no color labels, no appointments (events only),
no ads / "Advertise on IndooChat".

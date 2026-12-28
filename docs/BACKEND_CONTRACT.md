# IndooChat Business — Backend Contract (v0.1, frontend-first)

The Flutter app currently runs on **`MockBackend`** (`lib/data/mock/mock_backend.dart`),
an in-memory implementation of every repository in
`lib/data/repositories/repositories.dart`. It starts empty (no demo data) and keeps
nothing after the app closes. It does **not** use the live consumer IndooChat backend
or its data.

When the dedicated IndooChat Business backend is ready:

1. Add `Api*Repository` classes (HTTP + WebSocket) that implement the same interfaces.
2. Swap them in `lib/app.dart` (one place).
3. No screen code changes.

In the running app, **Settings → Backend Trace (Dev)** lists every call and the store it maps to.

## Store ownership

| Store | Owns |
|---|---|
| **PostgreSQL** | Business profile & hours, catalog products, quick replies, greeting/away automation rules, events, call logs, broadcasts |
| **ScyllaDB** | Messages (`messages_by_conversation`), delivery/read status, typing events |
| **Redis** | OTP codes, refresh sessions, presence, unread counters, caches (`biz:profile`, `biz:catalog`, `biz:quick_replies`), greeting/away cooldowns, active-call state |

## Endpoints the UI needs

### Auth — Redis
| Method | Path | Notes |
|---|---|---|
| POST | `/auth/send-otp` | `SET otp:{phone} EX 300` |
| POST | `/auth/verify-otp` | returns JWT + refresh token; `session:{refreshToken}` 30d |

### Business profile — PostgreSQL (+ Redis cache)
| Method | Path | Notes |
|---|---|---|
| GET | `/business/profile` | cache `biz:profile:{id}` |
| PUT | `/business/profile` | upsert `business_profiles`, `business_hours`; DEL cache. `instagram` and `facebook` are public usernames (or empty); no password or token is ever sent |
| GET | `/business/username/{name}` | is the name free? 3–30 of a–z, 0–9, `.`, `_`; unique in `business_profiles.username` |

The reserved name is saved with `PUT /business/profile` (`username`, and `handle` = `indoo.biz/@name`). The server must check again
that it is free. Each account on the phone has its own login: its own JWT and refresh token, and its own WebSocket.

### Catalog — PostgreSQL (+ Redis cache)
| GET | `/business/catalog` | cache `biz:catalog:{bizId}` |
|---|---|---|
| PUT | `/business/catalog/{id}` | upsert; DEL cache. `type` is `product` or `service`; a service has no stock and is always available |
| DELETE | `/business/catalog/{id}` | soft delete |

### Insights — PostgreSQL + ScyllaDB (cached in Redis)
| GET | `/business/insights?days=7` | `conversations`, `catalog_views`, `orders_created` for the card on top of Tools |
|---|---|---|

Reading Instagram or Facebook messages or insights inside the app is not part of this: it needs Meta's own
API and the owner's sign-in there.

### Quick replies & automation — PostgreSQL (+ Redis)
| GET/PUT/DELETE | `/business/quick-replies[/{id}]` | cache `biz:quick_replies:{id}` |
|---|---|---|
| GET/PUT | `/business/automation` | cooldown keys in Redis: `greet_cd:{customerId}` (N days), `away_cd:{customerId}` (24h) |

### Messaging — ScyllaDB (+ Redis)
| GET | `/conversations` | metadata from PostgreSQL, unread from Redis |
|---|---|---|
| GET | `/conversations/{id}/messages?limit=50` | ScyllaDB partition by conversation |
| WS | `message.send` / `message.new` / `message.read` / `typing` | status fan-out |
| POST | `/translate` `{message_id, text, from?, to}` | IndooChat's translation service; result cached in Redis. The app calls it only in Smart Mode, or after the user said yes for that one message |
| GET | `/translate/languages` | languages the service knows (replaces `lib/data/models/languages.dart`) |
| GET | `/subscription` | translation plan, PostgreSQL `translation_subscriptions`: `active`, `char_limit` (per 30 days), `chars_used`, `period_end`, `available` (sold in this country), `price`, `currency`. Buying a plan is not built yet |

`message.new` carries the text as the customer wrote it, plus `language` when their app knows it.
Translations are made on the reader's side (`lib/data/translation_plan.dart`): on the phone when the
language packs are there, otherwise as above.

### Calls, events, broadcast
| GET | `/calls/history` | PostgreSQL `call_logs` |
| GET | `/calls/scheduled` | PostgreSQL `scheduled_calls` (call plan, earliest first) |
| PUT | `/calls/scheduled/{id}` | PostgreSQL `scheduled_calls` upsert; Redis `ZADD call_reminders <ts> <id>`; chat message to customer |
| DELETE | `/calls/scheduled/{id}` | PostgreSQL delete; Redis `ZREM call_reminders <id>`; chat message to customer |
| — | reminder push at `scheduled_at` | worker pops Redis `call_reminders` and sends a push / in-app banner |
|---|---|---|
| POST | `/calls`, `/calls/{id}/end` | Redis `call_active:{userId}`; log to PostgreSQL |
| GET/POST | `/business/events` | PostgreSQL `business_events` (title, description, start_at, end_at, location, online, customer_ids); invites go out as chat messages |
| POST | `/business/broadcasts` | PostgreSQL + fan-out into ScyllaDB |
| GET/POST | `/business/labels` | PostgreSQL `chat_labels` (id, name, color) |
| PUT/DELETE | `/business/labels/{id}` | rename / recolour / delete (chats untouched) |
| PUT | `/business/labels/{id}/chats` | PostgreSQL `chat_label_members` (label_id, conversation_id) |
| PUT | `/conversations/{id}/favourite` | PostgreSQL `conversations.favourite` |

Inbox filters: All, Unread, Favourites, Groups (`conversations.is_group`), and "+" → Labels.

### Media, groups, status, settings (added for the "everything works" pass)

| Method | Path | Store |
|---|---|---|
| POST | `/media/upload` (presigned) | R2 object → returns `media_url` for logo, product photos, group photo, chat media |
| WS | `message.send` with `kind` = image / video / voice / document + `media_url`, `duration_sec` | ScyllaDB |
| POST | `/business/groups` | PostgreSQL `groups`, `group_members` (photo_url, announce_only) |
| GET/POST/DELETE | `/business/status[/{id}]` | PostgreSQL `status_posts` + R2 media (`caption`, `posted_at`, `background` for text statuses, `privacy` + viewer ids). Customers see it for 24 h; after that GET still returns it to the business when the archive is on |
| GET/PUT | `/business/status/settings` | PostgreSQL `business_settings`: `privacy` CONTACTS / EXCEPT / SELECTED, `except_viewer_ids` or `selected_viewer_ids`, `archive` (true/false). A change only applies to new statuses |
| GET | `/users/me/channels` | PostgreSQL `channels` (name, description, photo_url, followers) with their latest `channel_updates` |
| POST, PUT/DELETE | `/channels`, `/channels/{id}` | PostgreSQL `channels` |
| POST/DELETE | `/channels/{id}/updates[/{update_id}]` | PostgreSQL `channel_updates` (text, media_url, posted_at) + fan-out to followers |
| PUT | `/business/settings` | PostgreSQL `business_settings` (privacy, notifications, auto-download, backup) |
| PUT | `/business/account/pin` | PostgreSQL (hashed 2-step PIN) |
| POST/DELETE | `/business/blocked[/{customer_id}]` | PostgreSQL `blocked_contacts` |
| POST | `/business/backup` | Encrypted backup → R2 |
| POST | `/business/account/report`, `DELETE /business/account` | PostgreSQL jobs |
| POST | `/support/tickets` | PostgreSQL `support_tickets` |
| POST | `/support/feedback` | PostgreSQL `app_feedback` |
| POST | `/business/devices/link` `{session_id}` or `{code}` | Redis pending web session (from IndooWeb QR `indoo-web://link?d=…&s=…` or 8-char code) → PostgreSQL `linked_devices`, E2EE key exchange, max 4 |
| DELETE | `/business/devices/{id}` | PostgreSQL `linked_devices` + revoke Redis session |
| WS | `message.react` `{message_id, emoji\|null}` (same emoji again = remove) | ScyllaDB `message_reactions` (one per sender per message) |
| WS | `message.send` with `reply_to_id` (quote shown from the original) / `forwarded: true` | ScyllaDB |
| WS | `message.delete` `{message_id, for_everyone}` → placeholder "deleted"; for-me hides it on this device only | ScyllaDB |
| PUT | `/messages/{id}/star` | ScyllaDB `starred_messages` |

Until the backend exists, picked photos/videos/voice notes/documents stay as local
file paths on the phone (`logoPath`, `Product.photos`, `Message.mediaPath`) and are
lost when the app restarts.

### Not sent to the backend

Theme, theme collection, chat wallpaper, dimming, bubble style and per-chat looks are device settings.
The app saves them on the phone (`lib/state/appearance.dart`); no endpoint is needed.
The translation mode, "Download on Wi-Fi only" and the downloaded languages are saved on the phone too (`lib/state/app_state.dart`).
The App Language is saved on the phone (`lib/core/l10n/app_language.dart`). Texts the server writes itself (push notifications, SMS) need the language sent along later.

## Model → JSON

Every model in `lib/data/models/models.dart` has `toJson()` with snake_case keys;
keep the API payloads in the same shape.

## Out of scope (sir's instruction)

No payment integration in this app: no UPI/COD/payment links, invoices, receipts,
subscription plans or paid ad campaigns.

No Business AI Assistant either (sir's instruction): no smart-reply drafts,
AI catalog writer or lead-intent detection.

Labels live only behind the Inbox filter "+" → Labels: no label chips on chat rows,
in chats or on calls, and broadcasts still go to customers picked by name (`customer_ids`).

Events only, no appointments/bookings (sir's instruction). "Create Order" in chat only records an
order reference; it never collects money.

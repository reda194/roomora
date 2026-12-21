# Roomora

Flutter furniture store app. It runs in one of two modes:

- **Live**: real catalog, accounts and user data from the Roomora backend
  (NestJS API + Supabase). Used whenever backend configuration is compiled in.
- **Demo**: the Figma fixtures (`HomeCatalog`, sample cart/addresses/orders).
  Used by tests, previews, and debug builds without configuration. A
  **release build without configuration refuses to start** rather than ship
  demo data.

## Run

```bash
cp config/example.json config/dev.json   # fill in real values (gitignored)
flutter run --dart-define-from-file=config/dev.json
flutter run                              # demo mode (debug only)
```

| Key | Value |
| --- | --- |
| `SUPABASE_URL` | Supabase project URL |
| `SUPABASE_PUBLISHABLE_KEY` | Publishable / anon key only. A service-role or `sb_secret_` key is rejected at startup. |
| `API_BASE_URL` | Backend base URL including the version, e.g. `https://…/v1` |
| `AUTH_OTP_LENGTH` | Email code length set in Supabase Auth (default `6`) |
| `DELIVERY_COUNTRY_CODE` | Country for new addresses (default `SA`) |

None of these are secrets; the service-role key must never be given to the app.
`config/*.json` is gitignored except `config/example.json`.

## How live mode is wired

- `lib/core/backend/`
  - `live_backend.dart`: initializes Supabase; the session is stored in the
    platform keystore (`secure_session_storage.dart`), never SharedPreferences.
  - `api_client.dart`: Roomora API client; sends the user's access token, maps
    the backend error envelope to user-safe messages.
  - `catalog_repository.dart`: `GET /v1/categories`, `/v1/products` (search,
    price/category filters, all pages).
  - `user_data_repository.dart`: profile (`GET /v1/me` + `profiles`), addresses,
    favorites, cart, order history. These tables are row-level-security
    protected; the app uses the user's own session.
  - `auth_service.dart`: Supabase email + password auth with code verification.
  - `live_sync.dart`: loads account data on sign-in, pushes cart/favorites
    changes, merges the guest cart and favorites on sign-in.
- Screens check `LiveBackend.maybeOf(context)`; when it is `null` they keep
  their demo behavior.

## What is live vs. not available yet

| Feature | Live builds |
| --- | --- |
| Sign up, email code verification, sign in/out, forgot/reset password, change password | Supabase Auth |
| Catalog, search, price & category filters, SAR prices, stock | Backend API |
| Profile (name, phone), addresses, favorites, cart (guest cart merged on sign-in) | Supabase tables (RLS) |
| Order history and status (read-only) | Supabase `orders` (RLS) |
| **Placing orders / payment** | Not available. Checkout says so; nothing is charged or recorded. |
| Order tracking, cancellation, courier chat | Not offered for real orders |
| Notifications feed | Empty state |
| Account deletion, email change, Google/Facebook login | Not available (says so) |
| AI assistant | Local keyword search over the live catalog, labeled “Preview” |

## Supabase Auth settings this app needs

Email verification and password reset use **codes**, so the hosted email
templates ("Confirm signup" and "Reset password") must include `{{ .Token }}`.
The default templates only contain a link.

## Checks

```bash
flutter analyze
flutter test
```

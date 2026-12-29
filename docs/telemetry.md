# HealthFolio crash and usage tracking

HealthFolio can send crash reports to Sentry and high-level usage events to PostHog. Both stay off unless the matching environment variables are set.

## Environment variables

| Variable | Used by | Purpose |
|---|---|---|
| `EXPO_PUBLIC_SENTRY_DSN` | Native iOS and Expo | Sentry DSN. Leave unset to disable crash reporting. |
| `EXPO_PUBLIC_POSTHOG_KEY` | Native iOS and Expo | PostHog project key. Leave unset to disable usage events. |
| `EXPO_PUBLIC_POSTHOG_HOST` | Native iOS and Expo | PostHog host. Defaults to `https://us.i.posthog.com`. |

Native iOS reads the same values from Info.plist keys `HealthFolioSentryDSN`, `HealthFolioPostHogKey`, and `HealthFolioPostHogHost`, which Expo fills from the `EXPO_PUBLIC_*` variables at build time.

## What is sent

- Hashed user id
- Screen names
- High-level actions: `document_uploaded`, `assistant_message_sent`, `pdf_opened`, `search_used`, `profile_added`, `profile_deleted`
- Crash type and stack frames

## What is never sent

- Medical content, document titles, filenames, lab values
- Assistant questions or answers
- Names, emails, or other account details
- Search query text

If a value looks like personal or medical content, it is replaced with `redacted` or dropped.

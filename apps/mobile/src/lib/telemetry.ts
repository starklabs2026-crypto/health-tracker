const ALLOWED_EVENTS = new Set([
  'screen_viewed',
  'document_uploaded',
  'assistant_message_sent',
  'pdf_opened',
  'search_used',
  'profile_added',
  'profile_deleted',
]);

const ALLOWED_PROPERTY_KEYS = new Set(['screen', 'source', 'category']);

type TelemetryProperties = Partial<Record<'screen' | 'source' | 'category', string>>;

let distinctId = 'anonymous';

function readEnv(name: string): string | undefined {
  const value = process.env[name]?.trim();
  return value ? value : undefined;
}

function sentryDsn(): string | undefined {
  return readEnv('EXPO_PUBLIC_SENTRY_DSN');
}

function postHogKey(): string | undefined {
  return readEnv('EXPO_PUBLIC_POSTHOG_KEY');
}

function postHogHost(): string {
  return readEnv('EXPO_PUBLIC_POSTHOG_HOST') ?? 'https://us.i.posthog.com';
}

function hashId(value: string): string {
  let hash = 2166136261;
  for (let index = 0; index < value.length; index += 1) {
    hash ^= value.charCodeAt(index);
    hash = Math.imul(hash, 16777619);
  }
  return `hf_${(hash >>> 0).toString(16)}`;
}

function sanitizeToken(value: string): string {
  const trimmed = value.trim();
  if (!trimmed || trimmed.includes('@') || /\s/.test(trimmed)) return 'redacted';
  return trimmed.slice(0, 40);
}

function safeProperties(properties: TelemetryProperties): Record<string, string> {
  const next: Record<string, string> = {};
  for (const [key, value] of Object.entries(properties)) {
    if (!ALLOWED_PROPERTY_KEYS.has(key) || !value) continue;
    next[key] = sanitizeToken(value);
  }
  return next;
}

async function postJson(url: string, body: unknown, headers?: Record<string, string>): Promise<void> {
  try {
    await fetch(url, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', ...headers },
      body: JSON.stringify(body),
    });
  } catch {
    // Telemetry must never interrupt app flows.
  }
}

function parseSentryDsn(dsn: string): { envelopeUrl: string; publicKey: string } | null {
  try {
    const url = new URL(dsn);
    const publicKey = url.username;
    const project = url.pathname.replace(/^\//, '');
    if (!publicKey || !project) return null;
    return {
      envelopeUrl: `${url.protocol}//${url.host}/api/${project}/envelope/`,
      publicKey,
    };
  } catch {
    return null;
  }
}

export function identifyTelemetryUser(userId: string | null | undefined): void {
  distinctId = userId ? hashId(userId) : 'anonymous';
}

export function trackScreen(screen: string): void {
  trackEvent('screen_viewed', { screen });
}

export function trackEvent(event: string, properties: TelemetryProperties = {}): void {
  if (!ALLOWED_EVENTS.has(event)) return;
  const safe = safeProperties(properties);
  const posthog = postHogKey();
  if (posthog) {
    void postJson(`${postHogHost().replace(/\/$/, '')}/capture/`, {
      api_key: posthog,
      event,
      distinct_id: distinctId,
      properties: { ...safe, $lib: 'healthfolio-expo' },
    });
  }

  const dsn = sentryDsn();
  const parsed = dsn ? parseSentryDsn(dsn) : null;
  if (!dsn || !parsed) return;
  const eventId = `${Date.now().toString(16)}${Math.random().toString(16).slice(2, 10)}`;
  const envelope = [
    JSON.stringify({ event_id: eventId, dsn, sent_at: new Date().toISOString() }),
    JSON.stringify({ type: 'event' }),
    JSON.stringify({
      event_id: eventId,
      timestamp: new Date().toISOString(),
      platform: 'javascript',
      level: 'info',
      logger: 'healthfolio',
      message: { formatted: event },
      user: { id: distinctId },
      tags: safe,
    }),
  ].join('\n');
  void fetch(parsed.envelopeUrl, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/x-sentry-envelope',
      'X-Sentry-Auth': `Sentry sentry_version=7, sentry_key=${parsed.publicKey}, sentry_client=healthfolio.telemetry/1.0.1`,
    },
    body: envelope,
  }).catch(() => undefined);
}

export function captureTelemetryError(error: unknown): void {
  const dsn = sentryDsn();
  const parsed = dsn ? parseSentryDsn(dsn) : null;
  if (!dsn || !parsed) return;
  const eventId = `${Date.now().toString(16)}${Math.random().toString(16).slice(2, 10)}`;
  const name = error instanceof Error ? sanitizeToken(error.name) : 'Error';
  const envelope = [
    JSON.stringify({ event_id: eventId, dsn, sent_at: new Date().toISOString() }),
    JSON.stringify({ type: 'event' }),
    JSON.stringify({
      event_id: eventId,
      timestamp: new Date().toISOString(),
      platform: 'javascript',
      level: 'error',
      logger: 'healthfolio',
      message: { formatted: name },
      user: { id: distinctId },
    }),
  ].join('\n');
  void fetch(parsed.envelopeUrl, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/x-sentry-envelope',
      'X-Sentry-Auth': `Sentry sentry_version=7, sentry_key=${parsed.publicKey}, sentry_client=healthfolio.telemetry/1.0.1`,
    },
    body: envelope,
  }).catch(() => undefined);
}

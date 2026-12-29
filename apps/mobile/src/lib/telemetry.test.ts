import { describe, expect, it } from 'vitest';

import { identifyTelemetryUser, trackEvent } from './telemetry';

describe('telemetry privacy', () => {
  it('does not throw when keys are unset', () => {
    identifyTelemetryUser('user-123');
    expect(() => trackEvent('search_used', { screen: 'records' })).not.toThrow();
    expect(() => trackEvent('assistant_message_sent')).not.toThrow();
  });

  it('ignores unknown events', () => {
    expect(() => trackEvent('lab_value_copied', { category: 'glucose 110' })).not.toThrow();
  });
});

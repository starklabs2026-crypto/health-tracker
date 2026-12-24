import { describe, expect, it } from 'vitest';

import {
  biometricUnlockCopy,
  googleSignInConfigureOptions,
  isAppleSignInOffered,
  socialSignInCaption,
} from './platformAuth';

describe('Android auth platform gating', () => {
  it('offers Apple Sign-In only on iOS', () => {
    expect(isAppleSignInOffered('ios')).toBe(true);
    expect(isAppleSignInOffered('android')).toBe(false);
    expect(isAppleSignInOffered('web')).toBe(false);
  });

  it('keeps Apple out of Android sign-in copy', () => {
    expect(socialSignInCaption('android', 'signin')).toBe('Sign in with email or Google.');
    expect(socialSignInCaption('android', 'signup')).toBe('Start with email or Google.');
    expect(socialSignInCaption('ios', 'signin')).toContain('Apple');
  });

  it('uses Android biometric wording on Android', () => {
    expect(biometricUnlockCopy('android')).toMatch(/fingerprint/i);
    expect(biometricUnlockCopy('android')).not.toMatch(/Face ID|Touch ID/);
    expect(biometricUnlockCopy('ios')).toMatch(/Face ID/);
  });

  it('configures Google Sign-In on Android with the web client id only', () => {
    expect(
      googleSignInConfigureOptions('android', {
        webClientId: 'web-client.apps.googleusercontent.com',
      }),
    ).toEqual({
      webClientId: 'web-client.apps.googleusercontent.com',
      scopes: ['openid', 'email', 'profile'],
    });
  });

  it('still requires the iOS client id on iOS', () => {
    expect(() =>
      googleSignInConfigureOptions('ios', {
        webClientId: 'web-client.apps.googleusercontent.com',
      }),
    ).toThrow(/Missing OAuth client IDs/);
  });
});

export type RuntimePlatform = 'ios' | 'android' | 'web' | string;

export function isAppleSignInOffered(platform: RuntimePlatform): boolean {
  return platform === 'ios';
}

export function socialSignInCaption(
  platform: RuntimePlatform,
  mode: 'signup' | 'signin',
): string {
  if (isAppleSignInOffered(platform)) {
    return mode === 'signup'
      ? 'Start with email, Apple, or Google.'
      : 'Sign in with email, Apple, or Google.';
  }
  return mode === 'signup' ? 'Start with email or Google.' : 'Sign in with email or Google.';
}

export function biometricUnlockCopy(platform: RuntimePlatform): string {
  if (platform === 'android') return 'Use fingerprint or screen lock to continue.';
  if (platform === 'ios') return 'Use Face ID or Touch ID to continue.';
  return 'Unlock HealthFolio to continue.';
}

export function googleSignInConfigureOptions(
  platform: RuntimePlatform,
  ids: { iosClientId?: string; webClientId?: string },
): { webClientId: string; iosClientId?: string; scopes: string[] } {
  const webClientId = ids.webClientId?.trim();
  const iosClientId = ids.iosClientId?.trim();
  if (!webClientId) {
    throw new Error('Google sign-in is not fully configured yet. Missing OAuth client IDs.');
  }
  if (platform === 'ios' && !iosClientId) {
    throw new Error('Google sign-in is not fully configured yet. Missing OAuth client IDs.');
  }
  return {
    webClientId,
    ...(iosClientId ? { iosClientId } : {}),
    scopes: ['openid', 'email', 'profile'],
  };
}

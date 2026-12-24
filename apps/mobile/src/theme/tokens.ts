import { Platform } from 'react-native';

export const colors = {
  primary: '#168DFF',
  primaryDark: '#0B5CAD',
  secondary: '#22D883',
  violet: '#607083',
  navy: '#101820',
  surface: '#EEF3F6',
  surfaceRaised: '#FFFFFF',
  surfaceInset: '#E6EDF3',
  background: '#F4F7FA',
  softSurface: '#E9F0F5',
  textPrimary: '#11181D',
  textSecondary: 'rgba(17,24,29,0.66)',
  textMuted: 'rgba(17,24,29,0.42)',
  border: '#D7E1E8',
  mutedBorder: '#E7EEF3',
  amber: '#B97705',
  amberBg: '#FFF4DA',
  blue: '#168DFF',
  blueBg: '#E8F4FF',
  greenBg: '#EAFBF2',
  redBg: '#FFEDEF',
  violetBg: '#F0F4F8',
  primaryBg: '#E8F4FF',
  rangeNormal: '#18B779',
  rangeLow: '#168DFF',
  rangeHigh: '#B97705',
  rangeCritical: '#D94343',
  danger: '#D94343',
} as const;

export const radius = { card: 26, hero: 30, input: 24, pill: 999 } as const;
export const spacing = { xs: 4, sm: 10, md: 16, lg: 24, xl: 34 } as const;
export const tapTarget = 44;

export const fonts = {
  regular: Platform.select({
    ios: 'AvenirNext-Regular',
    android: 'sans-serif',
    default: 'AvenirNext-Regular',
  }) as string,
  medium: Platform.select({
    ios: 'AvenirNext-Medium',
    android: 'sans-serif-medium',
    default: 'AvenirNext-Medium',
  }) as string,
  bold: Platform.select({
    ios: 'AvenirNext-Bold',
    android: 'sans-serif-medium',
    default: 'AvenirNext-Bold',
  }) as string,
};

export function raisedShadow(elevation: number) {
  return Platform.OS === 'android' ? { elevation } : {};
}

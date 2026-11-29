// Vibra typography for the admin (React + MUI). Spread into createTheme({ typography: vibraTypography }).
// Admin is a desktop tool, so it uses the same family and roles at the same sizes.
import type { ThemeOptions } from '@mui/material/styles';

const fontFamily = "'Plus Jakarta Sans', 'Noto Sans Devanagari', 'Noto Sans Gujarati', 'Noto Sans JP', system-ui, -apple-system, 'Segoe UI', sans-serif";

export const vibraTypography: ThemeOptions['typography'] = {
  fontFamily,
  fontWeightRegular: 500,
  fontWeightMedium: 600,
  fontWeightBold: 800,
  h1: { fontSize: 46, fontWeight: 800, lineHeight: 1.05, letterSpacing: '-1.5px' },
  h2: { fontSize: 34, fontWeight: 800, lineHeight: 1.1, letterSpacing: '-0.8px' },
  h3: { fontSize: 28, fontWeight: 800, lineHeight: 1.1, letterSpacing: '-0.6px' },
  h4: { fontSize: 24, fontWeight: 800, lineHeight: 1.2, letterSpacing: '-0.4px' },
  h5: { fontSize: 20, fontWeight: 800, lineHeight: 1.25, letterSpacing: '-0.3px' },
  h6: { fontSize: 17, fontWeight: 800, lineHeight: 1.3, letterSpacing: '-0.1px' },
  subtitle1: { fontSize: 15, fontWeight: 700, lineHeight: 1.4 },
  subtitle2: { fontSize: 14, fontWeight: 700, lineHeight: 1.3 },
  body1: { fontSize: 15, fontWeight: 500, lineHeight: 1.4 },
  body2: { fontSize: 13, fontWeight: 600, lineHeight: 1.4 },
  button: { fontSize: 16, fontWeight: 800, lineHeight: 1.2, textTransform: 'none' },
  caption: { fontSize: 12, fontWeight: 600, lineHeight: 1.35 },
  overline: { fontSize: 12, fontWeight: 800, lineHeight: 1.3, letterSpacing: '0.8px' },
};

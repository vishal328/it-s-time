// Vibra MUI theme for the admin: light + dark with the same tokens as the app.
import { createTheme, type PaletteMode } from '@mui/material/styles';
import { vibraTypography } from './muiTypography'; // from /typography

const tokens = {
  light: { bg: '#F8F6FD', card: '#FFFFFF', ink: '#1A1530', muted: '#8B87A0', line: '#EEEBF6', primaryText: '#895CF6', danger: '#E11D48', lav: '#F4F0FF' },
  dark:  { bg: '#120F22', card: '#1C1833', ink: '#F3F0FF', muted: '#A9A3C4', line: '#2E2850', primaryText: '#B9A0FF', danger: '#FB7185', lav: '#241D45' },
};

export const vibraTheme = (mode: PaletteMode) => {
  const t = tokens[mode];
  return createTheme({
    palette: {
      mode,
      primary: { main: '#895CF6', dark: '#6D3FE0', contrastText: '#fff' },
      secondary: { main: '#F472B6', contrastText: '#fff' },
      success: { main: '#22C55E' }, warning: { main: '#F59E0B' }, error: { main: t.danger },
      background: { default: t.bg, paper: t.card },
      text: { primary: t.ink, secondary: t.muted },
      divider: t.line,
    },
    shape: { borderRadius: 12 },
    typography: vibraTypography,
    components: {
      MuiButton: { defaultProps: { disableElevation: true }, styleOverrides: { root: { borderRadius: 12 } } },
      MuiPaper: { styleOverrides: { root: { backgroundImage: 'none' } } },
      MuiChip: { styleOverrides: { root: { fontWeight: 700, borderRadius: 10 } } },
    },
  });
};

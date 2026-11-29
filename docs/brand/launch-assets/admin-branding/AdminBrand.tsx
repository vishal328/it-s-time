// Admin branding: logo for the top bar / drawer and the sign-in screen.
// Logo is concept 1 ("v." spark) until hd picks one; only VibraMark changes if it does.
// index.html: <link rel="icon" type="image/svg+xml" href="/favicon.svg"> <link rel="icon" sizes="32x32" href="/favicon-32.png">
//             <link rel="apple-touch-icon" href="/favicon-180.png"> <title>Vibra Admin</title>
import { Box, Button, Paper, Stack, TextField, Typography, Alert } from '@mui/material';
import type { FormEvent, ReactNode } from 'react';

const GRAD = 'linear-gradient(135deg,#895CF6 0%,#B57BF7 55%,#F472B6 100%)';

export function VibraMark({ size = 32, onBrand = false }: { size?: number; onBrand?: boolean }) {
  return (
    <Box component="svg" viewBox="0 0 1024 1024" width={size} height={size} aria-hidden sx={{ flexShrink: 0, display: 'block' }}>
      {!onBrand && (
        <>
          <defs><linearGradient id="vb-adm" gradientUnits="userSpaceOnUse" x1="0" y1="0" x2="1024" y2="1024">
            <stop offset="0" stopColor="#895CF6" /><stop offset=".55" stopColor="#B57BF7" /><stop offset="1" stopColor="#F472B6" /></linearGradient></defs>
          <rect width="1024" height="1024" rx="230" fill="url(#vb-adm)" />
        </>
      )}
      <path d="M292 372 L452 676 L612 372" fill="none" stroke="#fff" strokeWidth={148} strokeLinecap="round" strokeLinejoin="round" />
      <circle cx="752" cy="640" r="76" fill="#fff" />
    </Box>
  );
}

/** Top bar / drawer header: mark + "vibra." + Admin tag. Collapses to the mark when `compact`. */
export function AdminLogo({ compact = false }: { compact?: boolean }) {
  return (
    <Stack direction="row" alignItems="center" spacing={1.25} sx={{ userSelect: 'none' }}>
      <VibraMark size={30} />
      {!compact && (
        <>
          <Typography component="span" sx={{ fontSize: 22, fontWeight: 800, letterSpacing: '-0.6px', lineHeight: 1, color: 'text.primary' }}>
            vibra<Box component="span" sx={{ color: '#F472B6' }}>.</Box>
          </Typography>
          <Box component="span" sx={{ fontSize: 11, fontWeight: 800, letterSpacing: '.6px', textTransform: 'uppercase',
            px: 1, py: '2px', borderRadius: '7px', bgcolor: 'action.selected', color: 'primary.main' }}>Admin</Box>
        </>
      )}
    </Stack>
  );
}

/** Sign-in screen. Brand panel on the left (hidden on small screens), form on the right. */
export function AdminSignIn({ onSubmit, error, loading, footer }: {
  onSubmit: (email: string, password: string) => void; error?: string; loading?: boolean; footer?: ReactNode;
}) {
  const submit = (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault();
    const f = new FormData(e.currentTarget);
    onSubmit(String(f.get('email') ?? ''), String(f.get('password') ?? ''));
  };
  return (
    <Box sx={{ minHeight: '100dvh', display: 'grid', gridTemplateColumns: { xs: '1fr', md: '1.1fr 1fr' }, bgcolor: 'background.default' }}>
      <Box sx={{ display: { xs: 'none', md: 'flex' }, flexDirection: 'column', justifyContent: 'space-between', p: 6, background: GRAD, color: '#fff' }}>
        <Stack direction="row" alignItems="center" spacing={1.5}>
          <VibraMark size={40} onBrand />
          <Typography sx={{ fontSize: 30, fontWeight: 800, letterSpacing: '-1px' }}>vibra.</Typography>
        </Stack>
        <Box>
          <Typography sx={{ fontSize: 40, fontWeight: 800, letterSpacing: '-1px', lineHeight: 1.1, maxWidth: 420 }}>Keep the vibe safe and running.</Typography>
          <Typography sx={{ mt: 1.5, opacity: .85, fontWeight: 600, maxWidth: 420 }}>Moderation, members, tags and settings for the Vibra app.</Typography>
        </Box>
        <Typography sx={{ fontSize: 12, opacity: .75, fontWeight: 600 }}>Authorised staff only. Every action is logged.</Typography>
      </Box>
      <Box sx={{ display: 'grid', placeItems: 'center', p: 3 }}>
        <Paper component="form" onSubmit={submit} elevation={0}
          sx={{ width: '100%', maxWidth: 400, p: 4, borderRadius: '22px', border: 1, borderColor: 'divider' }}>
          <Box sx={{ display: { md: 'none' }, mb: 3 }}><AdminLogo /></Box>
          <Typography variant="h5">Sign in</Typography>
          <Typography variant="body2" color="text.secondary" sx={{ mt: .5, mb: 3 }}>Use your Vibra admin account.</Typography>
          <Stack spacing={2}>
            {error && <Alert severity="error">{error}</Alert>}
            <TextField id="admin-email" name="email" type="email" label="Email" autoComplete="username" required fullWidth autoFocus />
            <TextField id="admin-password" name="password" type="password" label="Password" autoComplete="current-password" required fullWidth />
            <Button type="submit" variant="contained" size="large" disabled={loading} sx={{ height: 52, borderRadius: '16px', background: GRAD }}>
              {loading ? 'Signing in…' : 'Sign in'}
            </Button>
          </Stack>
          {footer}
        </Paper>
      </Box>
    </Box>
  );
}

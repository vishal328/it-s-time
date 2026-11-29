// Vibra loaders for the admin (React + MUI). Pure SVG + CSS keyframes, no extra packages.
//   <VibraLoader />                 brand mark, the "v." dot bounces and lands with a ripple
//   <VibraLoader onBrand />         white version for gradient surfaces
//   <VibraDots />                   three-dot wave for buttons and table footers
//   <VibraPageLoader label="Loading users" />   centred block for route/page loads
//   <VibraTopBar />                 2px gradient bar for background refetches (put at the top of the layout)
// Honours prefers-reduced-motion. Logo is concept 1 ("v." spark).
import { Box, Typography } from '@mui/material';
import { keyframes } from '@mui/material/styles';

const GRAD = 'linear-gradient(135deg,#895CF6 0%,#B57BF7 55%,#F472B6 100%)';

const bounce = keyframes`
  0%   { transform: translateY(0) scale(1.15, .85); }
  10%  { transform: translateY(0) scale(1, 1); }
  45%  { transform: translateY(-230px) scale(.95, 1.05); animation-timing-function: ease-in; }
  80%  { transform: translateY(0) scale(1, 1); }
  90%  { transform: translateY(0) scale(1.15, .85); }
  100% { transform: translateY(0) scale(1.15, .85); }`;
const ripple = keyframes`
  0%   { transform: scale(1); opacity: .5; }
  35%  { transform: scale(2.45); opacity: 0; }
  100% { transform: scale(2.45); opacity: 0; }`;
const wave = keyframes`
  0%, 55%, 100% { transform: translateY(0); opacity: .55; }
  25%           { transform: translateY(-60%); opacity: 1; }`;
const slide = keyframes`
  0% { transform: translateX(-100%); } 100% { transform: translateX(250%); }`;

const still = { '@media (prefers-reduced-motion: reduce)': { animation: 'none' } };

export function VibraLoader({ size = 56, onBrand = false, label = 'Loading' }: { size?: number; onBrand?: boolean; label?: string }) {
  const dot = onBrand ? '#fff' : '#F472B6';
  return (
    <Box component="svg" role="img" aria-label={label} viewBox="183 235 680 680" width={size} height={size} sx={{ display: 'block', overflow: 'visible' }}>
      <defs>
        <linearGradient id="vibra-ld-g" gradientUnits="userSpaceOnUse" x1="260" y1="300" x2="800" y2="740">
          <stop offset="0" stopColor="#895CF6" /><stop offset=".55" stopColor="#B57BF7" /><stop offset="1" stopColor="#F472B6" />
        </linearGradient>
      </defs>
      <path d="M292 372 L452 676 L612 372" fill="none" stroke={onBrand ? '#fff' : 'url(#vibra-ld-g)'} strokeWidth={148} strokeLinecap="round" strokeLinejoin="round" />
      <Box component="circle" cx={752} cy={640} r={76} fill="none" stroke={dot} strokeWidth={10}
        sx={{ transformBox: 'fill-box', transformOrigin: 'center', animation: `${ripple} 1.1s linear infinite`, ...still, opacity: 0 }} />
      <Box component="circle" cx={752} cy={640} r={76} fill={dot}
        sx={{ transformBox: 'fill-box', transformOrigin: '50% 100%', animation: `${bounce} 1.1s ease-out infinite`, ...still }} />
    </Box>
  );
}

export function VibraDots({ dotSize = 8, color }: { dotSize?: number; color?: string }) {
  const cols = ['#895CF6', '#B57BF7', '#F472B6'];
  return (
    <Box role="status" aria-label="Loading" sx={{ display: 'inline-flex', gap: `${dotSize * 0.6}px`, alignItems: 'center', height: dotSize * 2 }}>
      {cols.map((c, i) => (
        <Box key={c} sx={{ width: dotSize, height: dotSize, borderRadius: '50%', bgcolor: color ?? c,
          animation: `${wave} .9s ease-in-out ${i * 0.14}s infinite`, ...still }} />
      ))}
    </Box>
  );
}

export function VibraPageLoader({ label }: { label?: string }) {
  return (
    <Box sx={{ minHeight: 320, height: '100%', display: 'grid', placeItems: 'center' }}>
      <Box sx={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: 2 }}>
        <VibraLoader size={64} />
        {label && <Typography variant="subtitle2" color="text.secondary">{label}</Typography>}
      </Box>
    </Box>
  );
}

export function VibraTopBar({ active = true }: { active?: boolean }) {
  if (!active) return null;
  return (
    <Box role="progressbar" aria-label="Loading" sx={{ position: 'fixed', top: 0, left: 0, right: 0, height: 2, overflow: 'hidden', zIndex: 2000 }}>
      <Box sx={{ width: '40%', height: '100%', background: GRAD, animation: `${slide} 1.2s ease-in-out infinite`, ...still }} />
    </Box>
  );
}

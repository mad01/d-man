// Fixture for internal/settings/drift_test.go: lines 49-63 of webkit/src/webkit.ts
// in github.com/mad01/thismoon at commit aeeedb50fcec, copied unchanged.

// ── Storage keys (global, not per-page) ──
const THEME_KEY  = 'webkit-theme';
/** Per-mode palette family: `webkit-palette-light` / `webkit-palette-dark`; absent = default. */
const PALETTE_KEY_PREFIX = 'webkit-palette-';
const FONT_KEY   = 'webkit-font';
const SIZE_KEY   = 'webkit-size';
const FIXATION_KEY = 'webkit-fixation';
const SPEED_KEY  = 'webkit-ra-speed';

const FONT_STACKS: Record<string, string> = {
  'Fira Code': "'Fira Code', 'SF Mono', 'Cascadia Code', monospace",
  'Inter':     "'Inter', 'Helvetica Neue', Arial, sans-serif",
  'Lexend':    "'Lexend', 'Helvetica Neue', Arial, sans-serif",
  'Work Sans': "'Work Sans', 'Helvetica Neue', Arial, sans-serif",
};

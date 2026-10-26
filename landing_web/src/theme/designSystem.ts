/**
 * PULSEOPS DESIGN SYSTEM ARCHITECTURE (2026 EDITION)
 * Single Source of Truth for tokens, glassmorphism levels, typography, and semantic colors.
 * 
 * Philosophy:
 * Apple-level product presentation + Premium medical technology + AI-native operating system.
 */

export const pulseOpsTokens = {
  colors: {
    // Primary Brand Palette
    pulseBlue: '#1677FF',
    electricCyan: '#18D9FF',
    pulseTeal: '#19D7C5',
    deepNavy: '#071A33',
    midnight: '#06101F',
    softIce: '#F5FAFF',
    pureWhite: '#FFFFFF',

    // Gradients
    gradients: {
      primary: 'linear-gradient(135deg, #1677FF 0%, #18D9FF 100%)',
      accent: 'linear-gradient(135deg, #18D9FF 0%, #19D7C5 100%)',
      ai: 'linear-gradient(135deg, #1677FF 0%, #8B5CF6 100%)',
      calmClinical: 'linear-gradient(135deg, #19D7C5 0%, #1677FF 100%)',
      darkSurface: 'linear-gradient(135deg, rgba(7, 26, 51, 0.85) 0%, rgba(6, 16, 31, 0.95) 100%)',
      lightSurface: 'linear-gradient(135deg, rgba(255, 255, 255, 0.85) 0%, rgba(245, 250, 255, 0.75) 100%)',
    },

    // Semantic States (Controlled, never overpowering)
    emergency: {
      light: '#DC2626',
      dark: '#EF4444',
      bgLight: 'rgba(254, 242, 242, 0.9)',
      bgDark: 'rgba(239, 68, 68, 0.12)',
      borderLight: 'rgba(252, 165, 165, 0.5)',
      borderDark: 'rgba(239, 68, 68, 0.3)',
    },
    success: {
      light: '#059669',
      dark: '#10B981',
      bgLight: 'rgba(236, 253, 245, 0.9)',
      bgDark: 'rgba(16, 185, 129, 0.12)',
      borderLight: 'rgba(110, 231, 183, 0.5)',
      borderDark: 'rgba(16, 185, 129, 0.3)',
    },
    warning: {
      light: '#D97706',
      dark: '#F59E0B',
      bgLight: 'rgba(255, 251, 235, 0.9)',
      bgDark: 'rgba(245, 158, 11, 0.12)',
      borderLight: 'rgba(252, 211, 77, 0.5)',
      borderDark: 'rgba(245, 158, 11, 0.3)',
    },
  },

  // 4-Level Glass Design System
  glass: {
    level1: {
      name: 'Glass 01 - Subtle',
      description: 'Used for nested cards, secondary list items, and subtle backings.',
      light: 'bg-white/55 backdrop-blur-md border border-slate-200/50 shadow-sm',
      dark: 'bg-[#071a33]/45 backdrop-blur-md border border-cyan-500/10 shadow-sm',
    },
    level2: {
      name: 'Glass 02 - Medium',
      description: 'Used for primary cards, sidebars, drawer panels, and modal containers.',
      light: 'bg-white/75 backdrop-blur-xl border border-white/80 shadow-md ring-1 ring-slate-900/5',
      dark: 'bg-[#071a33]/70 backdrop-blur-xl border border-cyan-400/15 shadow-xl ring-1 ring-white/5',
    },
    level3: {
      name: 'Glass 03 - Strong',
      description: 'Used for floating navigation, sticky headers, and action sheets.',
      light: 'bg-white/88 backdrop-blur-2xl border border-white/95 shadow-xl ring-1 ring-slate-900/5',
      dark: 'bg-[#06101f]/85 backdrop-blur-2xl border border-cyan-400/25 shadow-2xl ring-1 ring-cyan-500/20',
    },
    level4: {
      name: 'Glass 04 - Hero Refractive',
      description: 'Used for the AI assistant floating workspace, hero cards, and queue ticket hero.',
      light: 'bg-gradient-to-br from-white/95 via-white/85 to-[#f5faff]/90 backdrop-blur-3xl border border-white shadow-2xl ring-1 ring-cyan-500/20',
      dark: 'bg-gradient-to-br from-[#071a33]/90 via-[#06101f]/95 to-[#050b16]/98 backdrop-blur-3xl border border-cyan-400/35 shadow-[0_20px_60px_-15px_rgba(24,217,255,0.25)] ring-1 ring-white/10',
    },
  },

  typography: {
    fontFamily: "'Plus Jakarta Sans', 'Inter', -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif",
  },

  radii: {
    xs: '0.375rem',  // 6px
    sm: '0.5rem',    // 8px
    md: '0.75rem',   // 12px
    lg: '1rem',      // 16px
    xl: '1.25rem',   // 20px
    '2xl': '1.5rem', // 24px
    '3xl': '2rem',   // 32px
    full: '9999px',
  },
} as const;

export type PulseOpsGlassLevel = keyof typeof pulseOpsTokens.glass;

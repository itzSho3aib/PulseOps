import type { Config } from 'tailwindcss';

export default {
  darkMode: 'class',
  content: ['./index.html', './src/**/*.{ts,tsx}'],
  theme: {
    extend: {
      screens: {
        xs: '480px',
        lg: '992px',
      },
      colors: {
        // PulseOps 2026 Brand Design System
        'pulse-blue': '#1677FF',
        'electric-cyan': '#18D9FF',
        'pulse-teal': '#19D7C5',
        'deep-navy': '#071A33',
        midnight: '#06101F',
        'soft-ice': '#F5FAFF',
        primary: {
          50: '#f0fdfa',
          100: '#ccfbf1',
          200: '#99f6e4',
          300: '#5eead4',
          400: '#2dd4bf',
          500: '#14b8a6',
          600: '#0d9488',
          700: '#0f766e',
          800: '#115e59',
          900: '#134e4a',
          950: '#042f2e',
        },
      },
      fontFamily: {
        sans: [
          'Plus Jakarta Sans',
          'Inter',
          'ui-sans-serif',
          'system-ui',
          '-apple-system',
          'Segoe UI',
          'Noto Sans Arabic',
          'IBM Plex Sans Arabic',
          'Roboto',
          'Helvetica Neue',
          'Arial',
          'sans-serif',
        ],
      },
      boxShadow: {
        card: '0 1px 3px 0 rgb(15 23 42 / 0.06), 0 1px 2px -1px rgb(15 23 42 / 0.06)',
        'card-dark': '0 1px 3px 0 rgb(0 0 0 / 0.4), 0 1px 2px -1px rgb(0 0 0 / 0.35)',
        'card-hover': '0 12px 24px -4px rgb(15 23 42 / 0.08), 0 4px 6px -2px rgb(15 23 42 / 0.04)',
        'card-hover-dark': '0 12px 28px -4px rgb(0 0 0 / 0.6), 0 4px 8px -2px rgb(0 0 0 / 0.4)',
        glow: '0 0 20px -3px rgba(24, 217, 255, 0.35)',
        'glow-lg': '0 0 35px -5px rgba(24, 217, 255, 0.45)',
        'glow-teal': '0 0 25px -4px rgba(25, 215, 197, 0.4)',
        'command-center': '0 25px 60px -15px rgba(6, 16, 31, 0.85), inset 0 1px 1px 0 rgba(255, 255, 255, 0.12)',
      },
      keyframes: {
        'fade-in': {
          from: { opacity: '0' },
          to: { opacity: '1' },
        },
        'fade-in-up': {
          from: { opacity: '0', transform: 'translateY(10px)' },
          to: { opacity: '1', transform: 'translateY(0)' },
        },
        'scale-in': {
          from: { opacity: '0', transform: 'scale(0.96)' },
          to: { opacity: '1', transform: 'scale(1)' },
        },
        // Physical directions; pair with ltr:/rtl: variants for RTL-correct entrances.
        'slide-in-start': {
          from: { opacity: '0', transform: 'translateX(-12px)' },
          to: { opacity: '1', transform: 'translateX(0)' },
        },
        'slide-in-end': {
          from: { opacity: '0', transform: 'translateX(12px)' },
          to: { opacity: '1', transform: 'translateX(0)' },
        },
        'slide-drawer-start': {
          from: { transform: 'translateX(-100%)' },
          to: { transform: 'translateX(0)' },
        },
        'slide-drawer-end': {
          from: { transform: 'translateX(100%)' },
          to: { transform: 'translateX(0)' },
        },
        shimmer: {
          from: { backgroundPosition: '200% 0' },
          to: { backgroundPosition: '-200% 0' },
        },
        'pulse-soft': {
          '0%, 100%': { opacity: '1', transform: 'scale(1)' },
          '50%': { opacity: '0.55', transform: 'scale(0.8)' },
        },
        'liquid-drift': {
          '0%, 100%': { transform: 'translate(0px, 0px) scale(1)' },
          '33%': { transform: 'translate(14px, -16px) scale(1.08)' },
          '66%': { transform: 'translate(-12px, 12px) scale(0.94)' },
        },
        'liquid-drift-reverse': {
          '0%, 100%': { transform: 'translate(0px, 0px) scale(1)' },
          '33%': { transform: 'translate(-16px, 14px) scale(1.06)' },
          '66%': { transform: 'translate(12px, -12px) scale(0.95)' },
        },
        // Bottom sheet entrance (mobile modals / More menu)
        'sheet-up': {
          from: { transform: 'translateY(100%)' },
          to: { transform: 'translateY(0)' },
        },
        // AI typing indicator dots
        'typing-dot': {
          '0%, 60%, 100%': { transform: 'translateY(0)', opacity: '0.45' },
          '30%': { transform: 'translateY(-4px)', opacity: '1' },
        },
        // AI "thinking" waveform bars
        'wave-bar': {
          '0%, 100%': { transform: 'scaleY(0.4)' },
          '50%': { transform: 'scaleY(1)' },
        },
      },
      animation: {
        'fade-in': 'fade-in 180ms ease-out both',
        'fade-in-up': 'fade-in-up 220ms ease-out both',
        'scale-in': 'scale-in 180ms ease-out both',
        'slide-in-start': 'slide-in-start 220ms ease-out both',
        'slide-in-end': 'slide-in-end 220ms ease-out both',
        'slide-drawer-start': 'slide-drawer-start 220ms ease-out both',
        'slide-drawer-end': 'slide-drawer-end 220ms ease-out both',
        shimmer: 'shimmer 1.6s linear infinite',
        'pulse-soft': 'pulse-soft 1.8s ease-in-out infinite',
        'liquid-drift': 'liquid-drift 12s ease-in-out infinite',
        'liquid-drift-reverse': 'liquid-drift-reverse 15s ease-in-out infinite',
        'sheet-up': 'sheet-up 280ms cubic-bezier(0.16, 1, 0.3, 1) both',
        'typing-dot': 'typing-dot 1.2s ease-in-out infinite',
        'wave-bar': 'wave-bar 1s ease-in-out infinite',
      },
    },
  },
  plugins: [],
} satisfies Config;

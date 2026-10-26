import { useTheme } from './ThemeContext';

/**
 * Recharts theme tokens that adapt to light/dark mode:
 * grid/axis strokes, tick fills and tooltip surface.
 */
export function useChartTheme() {
  const { isDark } = useTheme();
  return {
    isDark,
    grid: isDark ? '#334155' : '#e2e8f0',
    axisLine: isDark ? '#475569' : '#cbd5e1',
    tick: (fontSize = 11) => ({ fontSize, fill: isDark ? '#94a3b8' : '#64748b' }),
    tooltip: {
      contentStyle: {
        backgroundColor: isDark ? '#1e293b' : '#ffffff',
        border: `1px solid ${isDark ? '#334155' : '#e2e8f0'}`,
        borderRadius: 12,
        color: isDark ? '#f1f5f9' : '#0f172a',
        fontSize: 12,
        boxShadow: isDark ? '0 8px 24px rgb(0 0 0 / 0.45)' : '0 8px 24px rgb(15 23 42 / 0.12)',
      },
      labelStyle: { color: isDark ? '#cbd5e1' : '#475569', fontWeight: 600 },
      itemStyle: { color: isDark ? '#f1f5f9' : '#0f172a' },
    },
  };
}

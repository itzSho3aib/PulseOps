import { Navigate, Outlet, useLocation } from 'react-router-dom';
import { useAuth } from '@/auth/AuthContext';
import { useT } from '@/i18n';
import type { Role } from '@/types/api';

import { WebSplashLoader } from '@/components/brand/WebSplashLoader';

export function RequireAuth({ roles }: { roles?: Role[] }) {
  const { status, hasRole } = useAuth();
  const t = useT();
  const location = useLocation();

  if (status === 'loading') {
    return <WebSplashLoader fullScreen={false} message={t('common.loading')} />;
  }

  if (status === 'unauthenticated') {
    return <Navigate to="/login" replace state={{ from: location.pathname }} />;
  }

  if (roles && roles.length > 0 && !hasRole(...roles)) {
    return <Navigate to="/403" replace />;
  }

  return <Outlet />;
}

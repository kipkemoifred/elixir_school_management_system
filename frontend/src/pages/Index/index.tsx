import { Navigate, useAccess } from '@umijs/max';

// Sends each role to its home page.
export default function IndexPage() {
  const access = useAccess();
  if (!access.isLoggedIn) return <Navigate to="/login" replace />;
  if (access.canPortal && !access.isStaff) return <Navigate to="/portal" replace />;
  if (access.isStaff) return <Navigate to="/dashboard" replace />;
  if (access.canPlatform) return <Navigate to="/platform/schools" replace />;
  return <Navigate to="/login" replace />;
}

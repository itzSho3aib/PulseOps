import 'admin_dashboard_screen.dart';

/// Department managers see the same backend-driven operations dashboard as
/// hospital admins. The backend scopes /analytics and /queues to the manager's
/// department, so no client-side filtering or demo data is needed.
class ManagerDashboardScreen extends AdminDashboardScreen {
  const ManagerDashboardScreen({super.key}) : super(isManager: true);
}

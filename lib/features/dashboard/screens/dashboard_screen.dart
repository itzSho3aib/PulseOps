import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../../system_admin/screens/system_admin_dashboard_screen.dart';
import 'admin_dashboard_screen.dart';
import 'doctor_dashboard_screen.dart';
import 'manager_dashboard_screen.dart';
import 'nurse_dashboard_screen.dart';
import 'patient_dashboard_screen.dart';
import 'receptionist_dashboard_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final role = authState.user?.role ?? 'patient';

    switch (role) {
      case 'system_admin':
      case 'SYSTEM_ADMIN':
        return const SystemAdminDashboardScreen();
      case 'admin':
      case 'hospital_admin':
        return const AdminDashboardScreen();
      case 'doctor':
        return const DoctorDashboardScreen();
      case 'manager':
      case 'department_manager':
        return const ManagerDashboardScreen();
      case 'nurse':
      case 'NURSE':
        return const NurseDashboardScreen();
      case 'receptionist':
      case 'reception':
        return const ReceptionistDashboardScreen();
      case 'patient':
      default:
        return const PatientDashboardScreen();
    }
  }
}

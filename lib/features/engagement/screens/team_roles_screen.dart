import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/widgets/pulse_liquid_glass.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/engagement_models.dart';
import '../providers/engagement_providers.dart';

class TeamRolesScreen extends ConsumerStatefulWidget {
  const TeamRolesScreen({super.key});

  @override
  ConsumerState<TeamRolesScreen> createState() => _TeamRolesScreenState();
}

class _TeamRolesScreenState extends ConsumerState<TeamRolesScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _query = '';
  bool _saving = false;
  String? _selectedHospitalId;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() {
        _query = value.trim();
      });
    });
  }

  String _effectiveHospitalId(
    bool isSystemAdmin,
    String? userHospitalId,
    List<AdminHospitalOption> hospitals,
  ) {
    if (!isSystemAdmin) {
      return userHospitalId ?? '';
    }
    if (_selectedHospitalId != null &&
        hospitals.any((h) => h.id == _selectedHospitalId)) {
      return _selectedHospitalId!;
    }
    if (hospitals.isNotEmpty) {
      return hospitals.first.id;
    }
    return userHospitalId ?? '';
  }

  Future<void> _promote(
    CandidateUser candidate,
    bool isAr, {
    required bool isSystemAdmin,
    required String activeHospitalId,
    required List<AdminHospitalOption> hospitals,
  }) async {
    final departments = activeHospitalId.isNotEmpty
        ? await ref.read(
            adminHospitalDepartmentsProvider(activeHospitalId).future,
          )
        : await ref.read(hospitalDepartmentsProvider.future);
    if (!mounted) return;
    final result = await showDialog<_RoleChoice>(
      context: context,
      builder: (ctx) => _AssignRoleDialog(
        candidate: candidate,
        departments: departments,
        hospitals: hospitals,
        initialHospitalId: activeHospitalId,
        isSystemAdmin: isSystemAdmin,
        isAr: isAr,
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _saving = true);
    try {
      final targetHospitalId = result.role == 'SYSTEM_ADMIN'
          ? null
          : (result.hospitalId ?? activeHospitalId);
      await ref.read(engagementApiProvider).assignRole(
            userId: candidate.id,
            role: result.role,
            hospitalId: targetHospitalId,
            departmentId: result.departmentId,
            consultationFee: result.fee,
          );
      ref.invalidate(teamProvider);
      if (targetHospitalId != null && targetHospitalId.isNotEmpty) {
        ref.invalidate(adminTeamProvider(targetHospitalId));
      }
      ref.invalidate(systemAdminsProvider);
      ref.invalidate(teamCandidatesProvider(_query));
      if (!mounted) return;
      setState(() {
        _saving = false;
        _search.clear();
        _query = '';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تمت ترقية ${candidate.fullName} إلى ${_roleLabel(result.role, true)} بنجاح.'
                : '${candidate.fullName} was promoted to ${_roleLabel(result.role, false)}.',
          ),
        ),
      );
    } on EngagementException catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _editRole(
    TeamMember member,
    bool isAr, {
    required bool isSystemAdmin,
    required String activeHospitalId,
    required List<AdminHospitalOption> hospitals,
  }) async {
    final departments = activeHospitalId.isNotEmpty
        ? await ref.read(
            adminHospitalDepartmentsProvider(activeHospitalId).future,
          )
        : await ref.read(hospitalDepartmentsProvider.future);
    if (!mounted) return;
    final result = await showDialog<_RoleChoice>(
      context: context,
      builder: (ctx) => _AssignRoleDialog(
        candidate: CandidateUser(
          id: member.userId,
          fullName: member.fullName,
          email: member.email,
          phone: member.phone,
        ),
        departments: departments,
        hospitals: hospitals,
        initialHospitalId: activeHospitalId,
        isSystemAdmin: isSystemAdmin,
        isAr: isAr,
        editing: true,
        initialRole: member.role,
        initialDepartmentId: member.departmentId,
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _saving = true);
    try {
      final targetHospitalId = result.role == 'SYSTEM_ADMIN'
          ? null
          : (result.hospitalId ?? activeHospitalId);
      await ref.read(engagementApiProvider).assignRole(
            userId: member.userId,
            role: result.role,
            hospitalId: targetHospitalId,
            departmentId: result.departmentId,
            consultationFee: result.fee,
          );
      ref.invalidate(teamProvider);
      if (targetHospitalId != null && targetHospitalId.isNotEmpty) {
        ref.invalidate(adminTeamProvider(targetHospitalId));
      }
      ref.invalidate(systemAdminsProvider);
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr
                ? 'تم تحديث دور ${member.fullName}.'
                : '${member.fullName}’s role was updated.',
          ),
        ),
      );
    } on EngagementException catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _remove(
    TeamMember member,
    bool isAr, {
    required String activeHospitalId,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'إزالة الدور' : 'Remove role'),
        content: Text(
          isAr
              ? 'سيتم إرجاع ${member.fullName} إلى حساب مريض. هل تريد المتابعة؟'
              : '${member.fullName} will return to a patient account. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isAr ? 'إزالة' : 'Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(engagementApiProvider).removeRole(
            member.userId,
            hospitalId: activeHospitalId.isNotEmpty ? activeHospitalId : null,
          );
      ref.invalidate(teamProvider);
      if (activeHospitalId.isNotEmpty) {
        ref.invalidate(adminTeamProvider(activeHospitalId));
      }
      ref.invalidate(teamCandidatesProvider(_query));
    } on EngagementException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _removeSystemAdmin(
    SystemAdminAccount admin,
    bool isAr,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isAr ? 'إلغاء صلاحية مدير النظام' : 'Revoke System Admin',
        ),
        content: Text(
          isAr
              ? 'هل أنت متأكد من سحب صلاحية مدير النظام السحابي من ${admin.fullName}؟'
              : 'Revoke global System Admin access from ${admin.fullName}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isAr ? 'سحب الصلاحية' : 'Revoke'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(engagementApiProvider).removeSystemAdmin(admin.userId);
      ref.invalidate(systemAdminsProvider);
      ref.invalidate(teamCandidatesProvider(_query));
    } on EngagementException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? AppColors.textDarkPrimary : AppColors.textLightPrimary;
    final muted = isDark
        ? AppColors.textDarkSecondary
        : AppColors.textLightSecondary;

    final auth = ref.watch(authProvider);
    final role = (auth.user?.role ?? '').toLowerCase();
    final isSystemAdmin = role == 'system_admin';
    final hospitalsAsync = isSystemAdmin
        ? ref.watch(adminHospitalsProvider)
        : const AsyncValue<List<AdminHospitalOption>>.data([]);
    final hospitals = hospitalsAsync.valueOrNull ?? const <AdminHospitalOption>[];
    final activeHospitalId = _effectiveHospitalId(
      isSystemAdmin,
      auth.user?.hospitalId,
      hospitals,
    );

    final team = isSystemAdmin
        ? (activeHospitalId.isNotEmpty
            ? ref.watch(adminTeamProvider(activeHospitalId))
            : const AsyncValue<List<TeamMember>>.data([]))
        : ref.watch(teamProvider);

    final candidates = ref.watch(teamCandidatesProvider(_query));
    final departments = isSystemAdmin
        ? (ref
                .watch(adminHospitalDepartmentsProvider(activeHospitalId))
                .valueOrNull ??
            const <DepartmentOption>[])
        : (ref.watch(hospitalDepartmentsProvider).valueOrNull ??
            const <DepartmentOption>[]);
    final departmentNames = {
      for (final department in departments) department.id: department.name,
    };
    final systemAdmins = isSystemAdmin
        ? ref.watch(systemAdminsProvider)
        : const AsyncValue<List<SystemAdminAccount>>.data([]);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(teamProvider);
        if (activeHospitalId.isNotEmpty) {
          ref.invalidate(adminTeamProvider(activeHospitalId));
          ref.invalidate(adminHospitalDepartmentsProvider(activeHospitalId));
        }
        if (isSystemAdmin) {
          ref.invalidate(adminHospitalsProvider);
          ref.invalidate(systemAdminsProvider);
        }
        ref.invalidate(teamCandidatesProvider(_query));
      },
      child: ListView(
        padding: EdgeInsets.symmetric(
          horizontal: MediaQuery.of(context).size.width < 720 ? 16 : 28,
          vertical: 20,
        ),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr
                          ? 'إدارة الحسابات وترقية الأدوار'
                          : 'Accounts & Role Promotions',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                        color: text,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isAr
                          ? 'رقِّ حساب أي مريض إلى طبيب أو تمريض أو استقبال أو مدير قسم أو مدير مستشفى أو مدير نظام.'
                          : 'Promote any patient account to Doctor, Nurse, Receptionist, Dept Manager, Hospital Admin, or System Admin.',
                      style: TextStyle(fontSize: 12, color: muted, height: 1.5),
                    ),
                  ],
                ),
              ),
              if (isSystemAdmin) ...[
                const SizedBox(width: 12),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.teal,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => context.go('/hospitals'),
                  icon: const Icon(LucideIcons.building2, size: 16),
                  label: Text(
                    isAr ? 'إدارة وإضافة المستشفيات' : 'Manage Hospitals',
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),

          // System Admin Hospital Context Selector
          if (isSystemAdmin) ...[
            PulseLiquidGlass(
              level: GlassLevel.subtle,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.building2,
                    size: 18,
                    color: AppColors.electricCyan,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    isAr ? 'المستشفى المحدد:' : 'Target Hospital:',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: text,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: hospitals.isEmpty
                        ? Text(
                            isAr
                                ? 'لا توجد مستشفيات بعد — أضف مستشفى من شبكة المستشفيات'
                                : 'No hospitals yet — add one in Hospital Mesh',
                            style: TextStyle(fontSize: 12, color: muted),
                          )
                        : DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: activeHospitalId.isNotEmpty
                                  ? activeHospitalId
                                  : hospitals.first.id,
                              isExpanded: true,
                              items: hospitals
                                  .map(
                                    (h) => DropdownMenuItem(
                                      value: h.id,
                                      child: Text(
                                        '${h.localizedName(isAr)}${h.city.isNotEmpty ? ' • ${h.city}' : ''}',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: text,
                                        ),
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedHospitalId = val);
                                }
                              },
                            ),
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Promote Patient Account Card
          PulseLiquidGlass(
            level: GlassLevel.medium,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      LucideIcons.userPlus,
                      size: 18,
                      color: AppColors.electricCyan,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isAr
                            ? 'ترقية حساب مريض إلى أي دور (طبيب / تمريض / استقبال / مدير قسم / إدارة / مدير نظام)'
                            : 'Promote a patient account to any role',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: text,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _search,
                  onChanged: _onSearch,
                  decoration: InputDecoration(
                    hintText: isAr
                        ? 'ابحث بالبريد الإلكتروني أو اسم المريض للترقية...'
                        : 'Search patient by email or name to promote...',
                    prefixIcon: const Icon(LucideIcons.search, size: 18),
                    isDense: true,
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(LucideIcons.x, size: 16),
                            onPressed: () {
                              _search.clear();
                              _onSearch('');
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 10),
                candidates.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(12),
                    child: Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  ),
                  error: (error, _) => Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      error is EngagementException
                          ? error.message
                          : (isAr ? 'تعذر البحث.' : 'Search failed.'),
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 11.5,
                      ),
                    ),
                  ),
                  data: (items) {
                    if (items.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(10),
                        child: Text(
                          isAr
                              ? 'لا توجد حسابات مطابقة للبحث.'
                              : 'No matching accounts found.',
                          style: TextStyle(fontSize: 11, color: muted),
                        ),
                      );
                    }
                    final shown = _query.isEmpty ? items.take(8).toList() : items;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            isAr
                                ? 'الحسابات المتاحة للترقية (${items.length}):'
                                : 'Accounts available for promotion (${items.length}):',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: muted,
                            ),
                          ),
                        ),
                        ...shown.map(
                          (candidate) => ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              radius: 16,
                              backgroundColor: AppColors.navy.withValues(
                                alpha: 0.18,
                              ),
                              child: Text(
                                candidate.fullName.isEmpty
                                    ? '?'
                                    : candidate.fullName.substring(0, 1),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.electricCyan,
                                ),
                              ),
                            ),
                            title: Text(
                              candidate.fullName,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: text,
                              ),
                            ),
                            subtitle: Text(
                              '${candidate.email}${candidate.currentRole != null ? ' • ${_roleLabel(candidate.currentRole!, isAr)}' : ''}',
                              style: TextStyle(fontSize: 10.5, color: muted),
                            ),
                            trailing: FilledButton.tonalIcon(
                              onPressed: _saving
                                  ? null
                                  : () => _promote(
                                        candidate,
                                        isAr,
                                        isSystemAdmin: isSystemAdmin,
                                        activeHospitalId: activeHospitalId,
                                        hospitals: hospitals,
                                      ),
                              icon: const Icon(LucideIcons.shieldCheck, size: 14),
                              label: Text(
                                isAr ? 'ترقية الدور' : 'Promote',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Hospital Team Members
          Row(
            children: [
              Text(
                isAr ? 'أعضاء المستشفى والكادر' : 'Hospital Team Members',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: text,
                ),
              ),
              const Spacer(),
              Text(
                isAr
                    ? 'يمكن تعديل الدور أو إرجاع العضو لحساب مريض'
                    : 'Edit role or return member to patient account',
                style: TextStyle(fontSize: 10, color: muted),
              ),
            ],
          ),
          const SizedBox(height: 10),
          team.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(30),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (error, _) => PulseLiquidGlass(
              level: GlassLevel.subtle,
              padding: const EdgeInsets.all(18),
              child: Text(
                error is EngagementException
                    ? error.message
                    : (isAr ? 'تعذر تحميل الفريق.' : 'Unable to load the team.'),
                style: const TextStyle(color: AppColors.error),
              ),
            ),
            data: (members) {
              if (members.isEmpty) {
                return PulseLiquidGlass(
                  level: GlassLevel.subtle,
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    isAr
                        ? 'لا يوجد أعضاء معينون في هذا المستشفى بعد. استخدم بطاقة الترقية أعلاه لتعيين الأطباء والكادر.'
                        : 'No team members assigned to this hospital yet. Use the promotion card above.',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                );
              }
              return PulseLiquidGlass(
                level: GlassLevel.subtle,
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: members
                      .map(
                        (member) => ListTile(
                          dense: true,
                          leading: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: _roleColor(member.role).withValues(
                                alpha: 0.14,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              _roleIcon(member.role),
                              size: 16,
                              color: _roleColor(member.role),
                            ),
                          ),
                          title: Text(
                            member.fullName,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: text,
                            ),
                          ),
                          subtitle: Text(
                            '${member.email} • ${_roleLabel(member.role, isAr)}'
                            '${member.departmentId != null && departmentNames[member.departmentId] != null ? ' • ${departmentNames[member.departmentId]}' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 10, color: muted),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: isAr ? 'تعديل الدور' : 'Edit role',
                                visualDensity: VisualDensity.compact,
                                onPressed: _saving
                                    ? null
                                    : () => _editRole(
                                          member,
                                          isAr,
                                          isSystemAdmin: isSystemAdmin,
                                          activeHospitalId: activeHospitalId,
                                          hospitals: hospitals,
                                        ),
                                icon: const Icon(
                                  LucideIcons.pencil,
                                  size: 15,
                                  color: AppColors.electricCyan,
                                ),
                              ),
                              IconButton(
                                tooltip: isAr ? 'إزالة الدور' : 'Remove role',
                                visualDensity: VisualDensity.compact,
                                onPressed: _saving
                                    ? null
                                    : () => _remove(
                                          member,
                                          isAr,
                                          activeHospitalId: activeHospitalId,
                                        ),
                                icon: const Icon(
                                  LucideIcons.userMinus,
                                  size: 16,
                                  color: AppColors.error,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              );
            },
          ),

          // Global System Admins Section (Visible to System Admin)
          if (isSystemAdmin) ...[
            const SizedBox(height: 22),
            Row(
              children: [
                Text(
                  isAr ? 'مديرو النظام السحابي (System Admins)' : 'Platform System Admins',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: text,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            systemAdmins.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => const SizedBox.shrink(),
              data: (admins) {
                if (admins.isEmpty) return const SizedBox.shrink();
                return PulseLiquidGlass(
                  level: GlassLevel.subtle,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: admins
                        .map(
                          (admin) => ListTile(
                            dense: true,
                            leading: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: AppColors.navy.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                LucideIcons.shieldCheck,
                                size: 16,
                                color: AppColors.electricCyan,
                              ),
                            ),
                            title: Text(
                              admin.fullName,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: text,
                              ),
                            ),
                            subtitle: Text(
                              '${admin.email} • ${isAr ? 'مدير النظام السحابي' : 'System Admin'}',
                              style: TextStyle(fontSize: 10, color: muted),
                            ),
                            trailing: admin.isSelf
                                ? Chip(
                                    label: Text(
                                      isAr ? 'حسابك الحالي' : 'You',
                                      style: const TextStyle(fontSize: 10),
                                    ),
                                  )
                                : IconButton(
                                    tooltip: isAr
                                        ? 'سحب صلاحية مدير النظام'
                                        : 'Revoke System Admin',
                                    icon: const Icon(
                                      LucideIcons.userMinus,
                                      size: 16,
                                      color: AppColors.error,
                                    ),
                                    onPressed: () =>
                                        _removeSystemAdmin(admin, isAr),
                                  ),
                          ),
                        )
                        .toList(),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _RoleChoice {
  final String role;
  final String? hospitalId;
  final String? departmentId;
  final double? fee;

  const _RoleChoice(this.role, this.hospitalId, this.departmentId, this.fee);
}

class _AssignRoleDialog extends ConsumerStatefulWidget {
  final CandidateUser candidate;
  final List<DepartmentOption> departments;
  final List<AdminHospitalOption> hospitals;
  final String initialHospitalId;
  final bool isSystemAdmin;
  final bool isAr;
  final bool editing;
  final String? initialRole;
  final String? initialDepartmentId;

  const _AssignRoleDialog({
    required this.candidate,
    required this.departments,
    required this.hospitals,
    required this.initialHospitalId,
    required this.isSystemAdmin,
    required this.isAr,
    this.editing = false,
    this.initialRole,
    this.initialDepartmentId,
  });

  @override
  ConsumerState<_AssignRoleDialog> createState() => _AssignRoleDialogState();
}

class _AssignRoleDialogState extends ConsumerState<_AssignRoleDialog> {
  late String _role;
  late String? _hospitalId;
  late String? _departmentId;
  late final TextEditingController _fee;

  @override
  void initState() {
    super.initState();
    final initial = (widget.initialRole ?? '').toUpperCase();
    final supported = {
      'DOCTOR',
      'RECEPTIONIST',
      'NURSE',
      'DEPARTMENT_MANAGER',
      'HOSPITAL_ADMIN',
      if (widget.isSystemAdmin) 'SYSTEM_ADMIN',
    };
    _role = supported.contains(initial) ? initial : 'DOCTOR';
    _hospitalId = widget.initialHospitalId.isNotEmpty
        ? widget.initialHospitalId
        : (widget.hospitals.isNotEmpty ? widget.hospitals.first.id : null);
    _departmentId = widget.initialDepartmentId;
    _fee = TextEditingController(
      text: widget.editing ? '' : '300',
    );
  }

  @override
  void dispose() {
    _fee.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isAr;
    final needsHospital = _role != 'SYSTEM_ADMIN';
    final needsDepartment = _role == 'DOCTOR' || _role == 'DEPARTMENT_MANAGER';

    final dynamicDepartments = (widget.isSystemAdmin &&
            _hospitalId != null &&
            _hospitalId!.isNotEmpty)
        ? (ref
                .watch(adminHospitalDepartmentsProvider(_hospitalId!))
                .valueOrNull ??
            widget.departments)
        : widget.departments;

    if (needsDepartment &&
        _departmentId != null &&
        !dynamicDepartments.any((d) => d.id == _departmentId)) {
      _departmentId =
          dynamicDepartments.isNotEmpty ? dynamicDepartments.first.id : null;
    } else if (needsDepartment &&
        _departmentId == null &&
        dynamicDepartments.isNotEmpty) {
      _departmentId = dynamicDepartments.first.id;
    }

    return AlertDialog(
      title: Text(
        widget.editing
            ? (isAr
                  ? 'تعديل دور ${widget.candidate.fullName}'
                  : 'Edit ${widget.candidate.fullName}’s role')
            : (isAr
                  ? 'ترقية ${widget.candidate.fullName}'
                  : 'Promote ${widget.candidate.fullName}'),
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: _role,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: isAr ? 'الدور الجديد' : 'New role',
                  isDense: true,
                ),
                items: [
                  const DropdownMenuItem(
                    value: 'DOCTOR',
                    child: Text('Doctor / طبيب'),
                  ),
                  const DropdownMenuItem(
                    value: 'NURSE',
                    child: Text('Nurse / ممرض'),
                  ),
                  const DropdownMenuItem(
                    value: 'RECEPTIONIST',
                    child: Text('Receptionist / موظف استقبال'),
                  ),
                  const DropdownMenuItem(
                    value: 'DEPARTMENT_MANAGER',
                    child: Text('Department Manager / مدير قسم'),
                  ),
                  const DropdownMenuItem(
                    value: 'HOSPITAL_ADMIN',
                    child: Text('Hospital Admin / مدير مستشفى'),
                  ),
                  if (widget.isSystemAdmin)
                    const DropdownMenuItem(
                      value: 'SYSTEM_ADMIN',
                      child: Text('System Admin / مدير النظام السحابي'),
                    ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _role = value;
                    if (_role != 'DOCTOR' && _role != 'DEPARTMENT_MANAGER') {
                      _departmentId = null;
                    }
                  });
                },
              ),
              if (widget.isSystemAdmin &&
                  needsHospital &&
                  widget.hospitals.isNotEmpty) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _hospitalId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: isAr ? 'المستشفى' : 'Hospital',
                    isDense: true,
                  ),
                  items: widget.hospitals
                      .map(
                        (h) => DropdownMenuItem(
                          value: h.id,
                          child: Text(h.localizedName(isAr)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() {
                      _hospitalId = value;
                      _departmentId = null;
                    });
                  },
                ),
              ],
              if (needsDepartment) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _departmentId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: isAr ? 'القسم الطبي' : 'Medical Department',
                    isDense: true,
                  ),
                  items: dynamicDepartments
                      .map(
                        (department) => DropdownMenuItem(
                          value: department.id,
                          child: Text(department.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _departmentId = value),
                ),
              ],
              if (_role == 'DOCTOR') ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _fee,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: isAr
                        ? 'رسوم الكشف (جنيه مصري)'
                        : 'Consultation fee (EGP)',
                    hintText: widget.editing
                        ? (isAr
                              ? 'اتركه فارغًا للإبقاء على الرسوم الحالية'
                              : 'Leave blank to keep the current fee')
                        : null,
                    isDense: true,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(isAr ? 'إلغاء' : 'Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.teal,
            foregroundColor: Colors.white,
          ),
          onPressed: () {
            if (needsHospital &&
                widget.isSystemAdmin &&
                (_hospitalId == null || _hospitalId!.isEmpty)) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isAr ? 'اختر المستشفى أولًا.' : 'Choose a hospital first.',
                  ),
                ),
              );
              return;
            }
            if (needsDepartment && _departmentId == null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    isAr ? 'اختر القسم أولًا.' : 'Choose a department first.',
                  ),
                ),
              );
              return;
            }
            Navigator.of(context).pop(
              _RoleChoice(
                _role,
                _hospitalId,
                _departmentId,
                _role == 'DOCTOR' && _fee.text.trim().isNotEmpty
                    ? double.tryParse(_fee.text.trim())
                    : null,
              ),
            );
          },
          child: Text(isAr ? 'تأكيد الترقية' : 'Save Role'),
        ),
      ],
    );
  }
}

Color _roleColor(String role) {
  switch (role.toUpperCase()) {
    case 'DOCTOR':
      return AppColors.navy;
    case 'RECEPTIONIST':
      return AppColors.amber;
    case 'NURSE':
      return AppColors.emerald;
    case 'DEPARTMENT_MANAGER':
      return AppColors.purple;
    case 'HOSPITAL_ADMIN':
      return AppColors.pulseBlue;
    case 'SYSTEM_ADMIN':
      return AppColors.electricCyan;
    default:
      return AppColors.aqua;
  }
}

IconData _roleIcon(String role) {
  switch (role.toUpperCase()) {
    case 'DOCTOR':
      return LucideIcons.stethoscope;
    case 'RECEPTIONIST':
      return LucideIcons.bellRing;
    case 'NURSE':
      return LucideIcons.heartPulse;
    case 'DEPARTMENT_MANAGER':
      return LucideIcons.briefcase;
    case 'HOSPITAL_ADMIN':
      return LucideIcons.building2;
    case 'SYSTEM_ADMIN':
      return LucideIcons.shieldCheck;
    default:
      return LucideIcons.user;
  }
}

String _roleLabel(String role, bool isAr) {
  switch (role.toUpperCase()) {
    case 'DOCTOR':
      return isAr ? 'طبيب' : 'Doctor';
    case 'RECEPTIONIST':
      return isAr ? 'استقبال' : 'Receptionist';
    case 'NURSE':
      return isAr ? 'تمريض' : 'Nurse';
    case 'DEPARTMENT_MANAGER':
      return isAr ? 'مدير قسم' : 'Department manager';
    case 'HOSPITAL_ADMIN':
      return isAr ? 'مدير مستشفى' : 'Hospital admin';
    case 'SYSTEM_ADMIN':
      return isAr ? 'مدير نظام' : 'System admin';
    case 'PATIENT':
      return isAr ? 'مريض' : 'Patient';
    default:
      return isAr ? 'عضو' : 'Member';
  }
}

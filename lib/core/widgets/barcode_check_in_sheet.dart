import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../constants/app_colors.dart';
import '../../features/patient_identity/models/patient_barcode.dart';
import '../../features/patient_identity/providers/patient_identity_provider.dart';

class BarcodeCheckInSheet extends ConsumerStatefulWidget {
  final bool isAr;

  const BarcodeCheckInSheet({super.key, required this.isAr});

  @override
  ConsumerState<BarcodeCheckInSheet> createState() =>
      _BarcodeCheckInSheetState();
}

class _BarcodeCheckInSheetState extends ConsumerState<BarcodeCheckInSheet> {
  final _controller = TextEditingController();
  BarcodeLookup? _lookup;
  String? _error;
  bool _loading = false;
  bool _confirmed = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _message(Object error, String fallback) {
    if (error is DioException && error.response?.data is Map) {
      final body = Map<String, dynamic>.from(error.response!.data as Map);
      final nested = body['error'];
      if (nested is Map && nested['message'] != null) {
        return nested['message'].toString();
      }
    }
    return fallback;
  }

  Future<void> _lookupBarcode() async {
    final barcode = _controller.text.trim();
    if (barcode.isEmpty || _loading) return;
    setState(() {
      _loading = true;
      _error = null;
      _lookup = null;
      _confirmed = false;
    });
    try {
      final result = await ref
          .read(patientIdentityApiProvider)
          .lookupBarcode(barcode);
      if (mounted) {
        setState(() {
          _lookup = result;
          _loading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = _message(
            error,
            widget.isAr
                ? 'تعذر التحقق من رمز QR.'
                : 'Could not verify this QR pass.',
          );
        });
      }
    }
  }

  Future<void> _confirm() async {
    final lookup = _lookup;
    if (lookup == null || _loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final receipt = await ref
          .read(patientIdentityApiProvider)
          .checkIn(
            barcode: lookup.patientIdentifier,
            appointmentId: lookup.appointmentId,
          );
      if (!mounted) return;
      setState(() {
        _loading = false;
        _confirmed = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.emerald,
          content: Text(
            receipt.ticketNumber == null
                ? (widget.isAr ? 'تم تسجيل الحضور.' : 'Arrival confirmed.')
                : (widget.isAr
                      ? 'تم تسجيل الحضور — التذكرة #${receipt.ticketNumber}'
                      : 'Arrival confirmed — ticket #${receipt.ticketNumber}'),
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = _message(
            error,
            widget.isAr
                ? 'تعذر تسجيل الحضور.'
                : 'Check-in could not be completed.',
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.isAr;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          24 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.teal.withAlpha(24),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      LucideIcons.scanLine,
                      color: AppColors.teal,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? 'مسح QR المريض' : 'Scan patient QR',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          isAr
                              ? 'قارئ QR USB/Bluetooth أو إدخال القيمة يدوياً'
                              : 'USB/Bluetooth QR scanner or manual value entry',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _controller,
                autofocus: true,
                textDirection: TextDirection.ltr,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _lookupBarcode(),
                decoration: InputDecoration(
                  labelText: isAr
                      ? 'قيمة QR أو الباركود'
                      : 'QR / barcode value',
                  hintText: 'PO-A1B2C3D4E5F6',
                  prefixIcon: const Icon(LucideIcons.scanLine),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _loading ? null : _lookupBarcode,
                icon: _loading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(LucideIcons.search, size: 18),
                label: Text(isAr ? 'التحقق من رمز QR' : 'Verify QR'),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 12,
                    ),
                  ),
                ),
              if (_lookup != null)
                _LookupConfirmation(
                  lookup: _lookup!,
                  isAr: isAr,
                  confirmed: _confirmed,
                  loading: _loading,
                  onConfirm: _confirm,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LookupConfirmation extends StatelessWidget {
  final BarcodeLookup lookup;
  final bool isAr;
  final bool confirmed;
  final bool loading;
  final VoidCallback onConfirm;

  const _LookupConfirmation({
    required this.lookup,
    required this.isAr,
    required this.confirmed,
    required this.loading,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final ready = lookup.canCheckIn && !confirmed;
    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? AppColors.darkCard
            : AppColors.softIce,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.lightBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lookup.patientName,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      lookup.patientIdentifier,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              _EligibilityPill(
                text: _statusText(lookup, isAr),
                ready: ready || confirmed,
              ),
            ],
          ),
          const Divider(height: 24),
          Text(
            '${isAr ? 'الطبيب' : 'Doctor'}: ${lookup.doctorName.isEmpty ? '—' : lookup.doctorName}',
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 5),
          Text(
            '${isAr ? 'الموعد' : 'Appointment'}: ${lookup.appointmentDate} · ${lookup.startTime}',
            style: const TextStyle(fontSize: 12),
          ),
          if (ready)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: FilledButton.icon(
                onPressed: loading ? null : onConfirm,
                icon: const Icon(LucideIcons.userCheck, size: 17),
                label: Text(isAr ? 'تأكيد تسجيل الحضور' : 'Confirm check-in'),
              ),
            ),
          if (confirmed)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    LucideIcons.checkCircle2,
                    color: AppColors.emerald,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isAr
                        ? 'تمت إضافة المريض إلى الطابور.'
                        : 'Patient added to queue.',
                    style: const TextStyle(
                      color: AppColors.emerald,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _statusText(BarcodeLookup lookup, bool isAr) {
    switch (lookup.eligibility) {
      case 'ELIGIBLE':
        return isAr ? 'جاهز للتأكيد' : 'Ready to confirm';
      case 'ALREADY_CHECKED_IN':
        return isAr ? 'تم تسجيله مسبقاً' : 'Already checked in';
      case 'CANCELLED':
        return isAr ? 'موعد ملغي' : 'Cancelled';
      default:
        return isAr ? 'غير مؤهل حالياً' : 'Not eligible';
    }
  }
}

class _EligibilityPill extends StatelessWidget {
  final String text;
  final bool ready;
  const _EligibilityPill({required this.text, required this.ready});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: (ready ? AppColors.emerald : AppColors.amber).withAlpha(24),
      borderRadius: BorderRadius.circular(100),
    ),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        color: ready ? AppColors.emerald : AppColors.amber,
      ),
    ),
  );
}

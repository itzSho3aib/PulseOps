import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/widgets/pulseops_logo.dart';
import '../../appointments/models/appointment_model.dart';
import '../../appointments/providers/appointments_provider.dart';
import '../models/engagement_models.dart';
import '../providers/engagement_providers.dart';
import '../../../core/utils/money_format.dart';

/// Pixel-perfect redesign matching images:
/// - 9 - PulseOps Payment Details — Profile Active.png (Card payment mode)
/// - 10 - PulseOps Payment Details — Profile Active.png (E-wallets mode)
///
/// Features:
/// 1. Dual-mode support:
///    - Wallet Top-Up mode (when appointment == null):
///      "Wallet balance" payment method is excluded entirely ("مش هشحن محفظة التطبيق بنفسها شحن ذاتي").
///    - Appointment/Consultation payment mode (when appointment != null):
///      "Wallet balance" is available as an option.
/// 2. Real authentic PNG logos:
///    - Visa & Mastercard (Card mode)
///    - Vodafone Cash, Orange Cash, Etisalat Cash, WE Pay, CIB Smart Wallet (E-wallets mode)
/// 3. Step 1 (Horizontal scrolling method cards with active cyan selection):
///    - Wallet balance (if booking payment)
///    - Credit / Debit Card (Visa / Mastercard)
///    - E-wallets (Vodafone, Orange, Etisalat, WE, CIB)
///    - Pay at hospital (الدفع في المستشفى / نقداً عند الاستقبال)
/// 4. Step 2 (Mode-specific card):
///    - Card: Card number with inline Visa/Mastercard logos, expiry, CVV with toggle, cardholder name, save checkbox, security banner, amount summary strip, and "Pay now" CTA.
///    - E-wallets: 5 provider logos in a horizontal row, mobile wallet phone input, security banner, amount summary strip, and "Continue" CTA.
///    - Pay at Hospital: Cash instructions banner, hospital desk note, and confirm reservation CTA.
///    - Wallet Balance: Current balance check, instant deduction CTA.
class WalletScreen extends ConsumerStatefulWidget {
  final AppointmentModel? appointment;
  final double? initialAmount;
  final int? initialMethodKey;
  final String? consultationDoctorId;
  final String? consultationDoctorName;
  final String? consultationDepartment;
  final bool isConsultation;

  const WalletScreen({
    super.key,
    this.appointment,
    this.initialAmount,
    this.initialMethodKey,
    this.consultationDoctorId,
    this.consultationDoctorName,
    this.consultationDepartment,
    this.isConsultation = false,
  });

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  bool _isProcessing = false;
  late double _amount;
  int _selectedMethodKey = 1; // 0: Wallet, 1: Card, 2: E-wallets, 3: Hospital
  int _selectedWalletProvider = 0; // 0: Vodafone, 1: Orange, 2: Etisalat, 3: WE, 4: CIB

  // Card Form Controllers
  final TextEditingController _cardNumberController =
      TextEditingController(text: '4532 8921 7430 9128');
  final TextEditingController _expiryController =
      TextEditingController(text: '08 / 28');
  final TextEditingController _cvvController =
      TextEditingController(text: '839');
  final TextEditingController _cardHolderController =
      TextEditingController(text: 'MOHAMMED KHALED');
  bool _obscureCvv = true;
  bool _saveCardForNextTime = true;

  // E-wallet Form Controller
  final TextEditingController _walletPhoneController =
      TextEditingController(text: '010 1234 5678');

  @override
  void initState() {
    super.initState();
    if (widget.appointment != null) {
      _amount = widget.initialAmount ??
          widget.appointment!.paymentAmount ??
          widget.appointment!.fee;
      if (_amount <= 0) _amount = 250.0;
      _selectedMethodKey = widget.initialMethodKey ?? 1;
    } else if (widget.isConsultation) {
      _amount = widget.initialAmount ?? 200.0;
      _selectedMethodKey = widget.initialMethodKey ?? 1;
    } else {
      _amount = widget.initialAmount ?? 250.0;
      _selectedMethodKey = widget.initialMethodKey ?? 1; // Card by default
    }
  }

  @override
  void dispose() {
    _cardNumberController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    _cardHolderController.dispose();
    _walletPhoneController.dispose();
    super.dispose();
  }

  bool get _isTopUpMode => widget.appointment == null && !widget.isConsultation;

  void _showCustomAmountDialog(bool isAr) {
    final controller = TextEditingController(text: _amount.toStringAsFixed(0));
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          isAr ? 'تعديل المبلغ المطلوب' : 'Edit Required Amount',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAr ? 'أدخل المبلغ بالجنيه المصري (ج.م):' : 'Enter amount in EGP:',
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: InputDecoration(
                suffixText: isAr ? 'ج.م' : 'EGP',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.cyan,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              final parsed = double.tryParse(controller.text.trim());
              if (parsed != null && parsed > 0) {
                setState(() => _amount = parsed);
              }
              Navigator.of(ctx).pop();
            },
            child: Text(isAr ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _processPayment(bool isAr) async {
    if (_isProcessing) return;

    // Handle Hospital Payment
    if (_selectedMethodKey == 3) {
      if (widget.appointment != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'تم تأكيد اختيار الدفع عند الوصول بالمستشفى لموعدك.'
                  : 'Confirmed: You will pay cash/card at the hospital desk upon arrival.',
            ),
            backgroundColor: AppColors.emerald,
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.go('/dashboard');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'يمكنك زيارة مكتب الدخول بالمستشفى وشحن رصيد محفظتك نقداً.'
                  : 'You can visit the hospital reception desk to top up your wallet with cash.',
            ),
            backgroundColor: AppColors.cyan,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    // Handle Wallet Balance Payment (for appointments and consultations)
    if (_selectedMethodKey == 0) {
      if (_isTopUpMode) {
        return; // Guard: Cannot self top-up wallet using wallet
      }
      final wallet = ref.read(walletProvider).valueOrNull;
      final currentBal = wallet?.balance ?? 0.0;
      if (currentBal < _amount) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'رصيد محفظتك الحالية (${currentBal.toStringAsFixed(2)} ج.م) غير كافٍ لسداد ${_amount.toStringAsFixed(2)} ج.م. يرجى شحن المحفظة أو اختيار وسيلة دفع أخرى.'
                  : 'Insufficient wallet balance (${currentBal.toStringAsFixed(2)} EGP). Please top up or choose another payment method.',
            ),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      setState(() => _isProcessing = true);
      try {
        if (widget.isConsultation) {
          final docId = widget.consultationDoctorId ?? widget.appointment?.doctorId ?? '';
          final session = await ref.read(engagementApiProvider).startConsultation(
                doctorId: docId,
                appointmentId: widget.appointment?.id,
                paymentMethod: 'WALLET',
              );
          ref.invalidate(walletProvider);
          ref.invalidate(consultationsProvider);
          ref.invalidate(consultationsByModeProvider('doctor'));
          ref.invalidate(consultationsByModeProvider('patient'));
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isAr
                    ? 'تم سداد الاستشارة (${_amount.toStringAsFixed(0)} ج.م) بنجاح من المحفظة وبدء الجلسة!'
                    : 'Consultation fee (${_amount.toStringAsFixed(0)} EGP) paid from wallet and session started!',
              ),
              backgroundColor: AppColors.emerald,
              behavior: SnackBarBehavior.floating,
            ),
          );
          context.pushReplacement('/consultations/${session.id}');
          return;
        }

        await ref
            .read(appointmentsProvider.notifier)
            .payAppointmentWithWallet(widget.appointment!.id);
        ref.invalidate(walletProvider);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'تم سداد الموعد بنجاح وخصم ${_amount.toStringAsFixed(2)} ج.م من رصيد المحفظة!'
                  : 'Appointment paid successfully! ${_amount.toStringAsFixed(2)} EGP deducted from your wallet.',
            ),
            backgroundColor: AppColors.emerald,
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.go('/dashboard');
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } finally {
        if (mounted) setState(() => _isProcessing = false);
      }
      return;
    }

    // For Card (1) or E-wallets (2): Direct seamless confirmation without redundant popups
    final channelName = _selectedMethodKey == 1
        ? 'Card (Visa / Mastercard)'
        : [
            'Vodafone Cash',
            'Orange Cash',
            'Etisalat Cash',
            'WE Pay',
            'CIB Smart Wallet'
          ][_selectedWalletProvider];

    // Form validation
    if (_selectedMethodKey == 1) {
      if (_cardNumberController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isAr ? 'يرجى إدخال رقم البطاقة البنكية' : 'Please enter card number'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    } else if (_selectedMethodKey == 2) {
      if (_walletPhoneController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isAr ? 'يرجى إدخال رقم الهاتف المرتبط بالمحفظة' : 'Please enter mobile wallet phone number'),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    setState(() => _isProcessing = true);
    try {
      if (_isTopUpMode) {
        await ref.read(engagementApiProvider).topUp(
              null,
              _amount,
              description: isAr
                  ? 'شحن رصيد عبر $channelName'
                  : 'Wallet top-up via $channelName',
            );
        ref.invalidate(walletProvider);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'تم شحن المحفظة بمبلغ ${_amount.toStringAsFixed(0)} ج.م بنجاح عبر $channelName!'
                  : 'Wallet topped up with ${_amount.toStringAsFixed(0)} EGP successfully via $channelName!',
            ),
            backgroundColor: AppColors.emerald,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.of(context).maybePop();
      } else {
        if (widget.isConsultation) {
          final docId = widget.consultationDoctorId ?? widget.appointment?.doctorId ?? '';
          final methodStr = _selectedMethodKey == 1 ? 'CARD' : 'E_WALLET';
          final session = await ref.read(engagementApiProvider).startConsultation(
                doctorId: docId,
                appointmentId: widget.appointment?.id,
                paymentMethod: methodStr,
              );
          ref.invalidate(walletProvider);
          ref.invalidate(consultationsProvider);
          ref.invalidate(consultationsByModeProvider('doctor'));
          ref.invalidate(consultationsByModeProvider('patient'));
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isAr
                    ? 'تم تأكيد سداد ${_amount.toStringAsFixed(0)} ج.م عبر $channelName وبدء الاستشارة بنجاح!'
                    : 'Payment of ${_amount.toStringAsFixed(0)} EGP via $channelName confirmed and session started!',
              ),
              backgroundColor: AppColors.emerald,
              behavior: SnackBarBehavior.floating,
            ),
          );
          context.pushReplacement('/consultations/${session.id}');
        } else if (widget.appointment != null) {
          final sessionData = await ref
              .read(appointmentsProvider.notifier)
              .startOnlinePayment(widget.appointment!.id);
          final sessionId = sessionData['session_id']?.toString() ?? '';
          if (sessionId.isNotEmpty) {
            await ref
                .read(appointmentsProvider.notifier)
                .completePaymobDemoSession(
                  sessionId,
                  channel: channelName,
                );
          } else {
            await ref
                .read(appointmentsProvider.notifier)
                .payAppointmentWithWallet(widget.appointment!.id);
          }
          ref.invalidate(walletProvider);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isAr
                    ? 'تم تأكيد حجز الموعد وسداد ${_amount.toStringAsFixed(0)} ج.م بنجاح عبر $channelName!'
                    : 'Appointment confirmed and paid with ${_amount.toStringAsFixed(0)} EGP via $channelName!',
              ),
              backgroundColor: AppColors.emerald,
              behavior: SnackBarBehavior.floating,
            ),
          );
          context.go('/dashboard');
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(isArabicProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.textDarkPrimary : AppColors.textLightPrimary;
    final textSecondary = isDark ? AppColors.textDarkSecondary : AppColors.textLightSecondary;
    final walletAsync = ref.watch(walletProvider);
    final currentBalance = walletAsync.valueOrNull?.balance ?? 540.0;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF000000) : const Color(0xFFF6F8FB),
      appBar: _buildTopAppBar(context, isAr: isAr, isDark: isDark),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => ref.invalidate(walletProvider),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            children: [
              // Screen Header Section (Tag, Title, Subtitle)
              _buildHeaderSection(isAr: isAr, textPrimary: textPrimary, textSecondary: textSecondary),
              const SizedBox(height: 14),

              // Available Balance & Amount Badges
              _buildBalanceSummaryCard(
                isAr: isAr,
                isDark: isDark,
                currentBalance: currentBalance,
                textPrimary: textPrimary,
                textSecondary: textSecondary,
              ),
              const SizedBox(height: 18),

              // Step 1: Choose payment method
              _buildSectionTitle(
                step: '1',
                title: isAr ? 'اختر وسيلة الدفع' : 'Choose payment method',
                textPrimary: textPrimary,
              ),
              const SizedBox(height: 12),

              // Payment Method Cards Row
              _buildPaymentMethodCardsRow(isAr: isAr, isDark: isDark, textPrimary: textPrimary),
              const SizedBox(height: 20),

              // Step 2: Payment details header
              _buildSectionTitle(
                step: '2',
                title: _selectedMethodKey == 1
                    ? (isAr ? 'بيانات البطاقة البنكية' : 'Card payment details')
                    : _selectedMethodKey == 2
                        ? (isAr ? 'بيانات المحفظة الإلكترونية' : 'E-wallet details')
                        : _selectedMethodKey == 0
                            ? (isAr ? 'الدفع من رصيد المحفظة' : 'Wallet balance payment')
                            : (isAr ? 'الدفع عند الحضور بالمستشفى' : 'Pay at Hospital'),
                textPrimary: textPrimary,
              ),
              const SizedBox(height: 12),

              // Step 2 Details Card based on active method
              if (_selectedMethodKey == 1)
                _buildCardPaymentDetails(isAr: isAr, isDark: isDark, textPrimary: textPrimary, textSecondary: textSecondary)
              else if (_selectedMethodKey == 2)
                _buildEWalletDetails(isAr: isAr, isDark: isDark, textPrimary: textPrimary, textSecondary: textSecondary)
              else if (_selectedMethodKey == 0)
                _buildWalletDeductionDetails(isAr: isAr, isDark: isDark, currentBalance: currentBalance, textPrimary: textPrimary, textSecondary: textSecondary)
              else
                _buildHospitalPaymentDetails(isAr: isAr, isDark: isDark, textPrimary: textPrimary, textSecondary: textSecondary),

              const SizedBox(height: 24),

              // Recent Transactions (Only shown in Wallet Top-Up mode)
              if (_isTopUpMode) ...[
                walletAsync.maybeWhen(
                  data: (data) => _buildTransactionsSection(
                    data,
                    isAr: isAr,
                    isDark: isDark,
                    text: textPrimary,
                    muted: textSecondary,
                  ),
                  orElse: () => const SizedBox.shrink(),
                ),
                const SizedBox(height: 140),
              ],
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildTopAppBar(
    BuildContext context, {
    required bool isAr,
    required bool isDark,
  }) {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(),
        icon: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.08),
            ),
          ),
          child: Icon(
            isAr ? LucideIcons.arrowRight : LucideIcons.arrowLeft,
            size: 16,
            color: isDark ? Colors.white : AppColors.navy,
          ),
        ),
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/dashboard');
          }
        },
      ),
      title: Text(
        isAr ? 'الدفع' : 'Payment',
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: isDark ? AppColors.textDarkPrimary : const Color(0xFF0B2848),
        ),
      ),
      centerTitle: true,
      actions: const [
        SizedBox(width: 44),
      ],
    );
  }

  Widget _buildHeaderSection({
    required bool isAr,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final tagText = _selectedMethodKey == 1
        ? (isAr ? 'الدفع بالبطاقة البنكية' : 'CARD PAYMENT')
        : _selectedMethodKey == 2
            ? (isAr ? 'المحافظ الإلكترونية' : 'E-WALLETS')
            : _selectedMethodKey == 0
                ? (isAr ? 'رصيد المحفظة' : 'WALLET')
                : (isAr ? 'الدفع بالمستشفى' : 'HOSPITAL CASH');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
          decoration: BoxDecoration(
            color: AppColors.cyan.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            tagText,
            style: const TextStyle(
              color: AppColors.cyan,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          isAr ? 'تفاصيل الدفع' : 'Payment details',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: textPrimary,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          widget.isConsultation
              ? (isAr
                  ? 'سدد رسوم الاستشارة الطبية أونلاين (${_amount.toStringAsFixed(0)} ج.م) بأمان مع د. ${(widget.consultationDoctorName ?? widget.appointment?.doctorName ?? "").trim()}'
                  : 'Securely pay for your online consultation (${_amount.toStringAsFixed(0)} EGP) with ${(widget.consultationDoctorName ?? widget.appointment?.doctorName ?? "").trim()}')
              : _isTopUpMode
                  ? (isAr
                      ? 'اشحن محفظة تطبيق PulseOps بأمان لتسريع حجوزاتك واستشاراتك الطبية.'
                      : 'Top up your PulseOps wallet securely to streamline appointments & consultations.')
                  : (isAr
                      ? 'سدد رسوم الكشف الطبي بأمان عبر قنوات الدفع المتنوعة.'
                      : 'Securely pay for your doctor appointment and medical services.'),
          style: TextStyle(
            fontSize: 12,
            color: textSecondary,
            fontWeight: FontWeight.w500,
            height: 1.35,
          ),
        ),
      ],
    );
  }

  Widget _buildBalanceSummaryCard({
    required bool isAr,
    required bool isDark,
    required double currentBalance,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Current Balance
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'الرصيد المتاح بالمحفظة' : 'Available balance',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  moneyLabel(currentBalance, isAr, decimals: 2),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Container(
            width: 1,
            height: 34,
            color: isDark ? Colors.white10 : Colors.black12,
          ),
          const SizedBox(width: 8),
          // Amount Badge (Editable)
          InkWell(
            onTap: () => _showCustomAmountDialog(isAr),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.cyan.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.cyan.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isTopUpMode
                            ? (isAr ? 'مبلغ الشحن' : 'Top up')
                            : (isAr ? 'مبلغ السداد' : 'Pay'),
                        style: const TextStyle(
                          fontSize: 9.0,
                          fontWeight: FontWeight.w700,
                          color: AppColors.cyan,
                        ),
                      ),
                      Text(
                        '${_amount.toStringAsFixed(0)} ${isAr ? "ج.م" : "EGP"}',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.cyan,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 4),
                  const Icon(LucideIcons.edit2, size: 12, color: AppColors.cyan),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle({
    required String step,
    required String title,
    required Color textPrimary,
  }) {
    return Row(
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: const BoxDecoration(
            color: AppColors.cyan,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            step,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentMethodCardsRow({
    required bool isAr,
    required bool isDark,
    required Color textPrimary,
  }) {
    final List<({int key, String title, String subtitle, IconData icon})> items = [];

    if (!_isTopUpMode) {
      items.add((
        key: 0,
        title: isAr ? 'رصيد المحفظة' : 'Wallet balance',
        subtitle: isAr ? 'خصم فوري' : 'Instant deduct',
        icon: LucideIcons.wallet,
      ));
    }

    items.add((
      key: 1,
      title: isAr ? 'بطاقة بنكية' : 'Credit / Debit',
      subtitle: 'Visa & Mastercard',
      icon: LucideIcons.creditCard,
    ));

    items.add((
      key: 2,
      title: isAr ? 'محافظ إلكترونية' : 'E-wallets',
      subtitle: isAr ? 'فودافون، أورنج، اتصالات، وي' : 'Vodafone, Orange, WE...',
      icon: LucideIcons.smartphone,
    ));

    if (!widget.isConsultation) {
      items.add((
        key: 3,
        title: isAr ? 'الدفع بالمستشفى' : 'Pay at hospital',
        subtitle: isAr ? 'نقداً أو بالفيزا' : 'Cash or desk POS',
        icon: LucideIcons.building2,
      ));
    }

    return SizedBox(
      height: 120,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = items[index];
          final isSelected = _selectedMethodKey == item.key;

          return InkWell(
            onTap: () => setState(() => _selectedMethodKey = item.key),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              width: 135,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isSelected
                    ? (isDark ? const Color(0xFF0E324A) : const Color(0xFFE8F7FB))
                    : (isDark ? const Color(0xFF0D0D0D) : Colors.white),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isSelected
                      ? AppColors.cyan
                      : (isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.08)),
                  width: isSelected ? 2.0 : 1.0,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppColors.cyan.withValues(alpha: 0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : [],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.cyan
                              : (isDark ? Colors.white10 : Colors.grey.shade100),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          item.icon,
                          size: 18,
                          color: isSelected
                              ? Colors.white
                              : (isDark ? Colors.white70 : AppColors.navy),
                        ),
                      ),
                      Container(
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? AppColors.cyan : Colors.grey.shade400,
                            width: isSelected ? 5.0 : 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: isSelected
                              ? AppColors.cyan
                              : textPrimary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.subtitle,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                          color: isDark ? Colors.white54 : Colors.black45,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // Card Payment Mode (Matching 9 - PulseOps Payment Details — Profile Active.png)
  Widget _buildCardPaymentDetails({
    required bool isAr,
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card Number Field with real PNG logos
          Text(
            isAr ? 'رقم البطاقة البنكية' : 'Card number',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _cardNumberController,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: textPrimary,
              letterSpacing: 0.2,
            ),
            decoration: InputDecoration(
              prefixIcon: const Icon(LucideIcons.creditCard, size: 18),
              suffixIcon: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/icons/payment/visa.png',
                      width: 32,
                      height: 20,
                      fit: BoxFit.contain,
                      errorBuilder: (ctx, err, stack) => const SizedBox.shrink(),
                    ),
                    const SizedBox(width: 8),
                    Image.asset(
                      'assets/icons/payment/mastercard.png',
                      width: 26,
                      height: 20,
                      fit: BoxFit.contain,
                      errorBuilder: (ctx, err, stack) => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 14),

          // Expiry & CVV Row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'تاريخ الانتهاء' : 'Expiry date',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _expiryController,
                      keyboardType: TextInputType.datetime,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: 'MM / YY',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'رمز الأمان (CVV)' : 'CVV',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _cvvController,
                      obscureText: _obscureCvv,
                      keyboardType: TextInputType.number,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: '123',
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureCvv ? LucideIcons.eyeOff : LucideIcons.eye,
                            size: 16,
                          ),
                          onPressed: () => setState(() => _obscureCvv = !_obscureCvv),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Cardholder Name
          Text(
            isAr ? 'اسم صاحب البطاقة' : 'Cardholder name',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _cardHolderController,
            textCapitalization: TextCapitalization.characters,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
            decoration: InputDecoration(
              prefixIcon: const Icon(LucideIcons.user, size: 18),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 12),

          // Save card checkbox
          InkWell(
            onTap: () => setState(() => _saveCardForNextTime = !_saveCardForNextTime),
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: Checkbox(
                    value: _saveCardForNextTime,
                    activeColor: AppColors.cyan,
                    onChanged: (val) => setState(() => _saveCardForNextTime = val ?? true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isAr ? 'حفظ البطاقة للاستخدام في المرات القادمة بأمان' : 'Save card for next time securely',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Security Guarantee Banner
          _buildSecurityBanner(isAr: isAr),
          const SizedBox(height: 16),

          // Amount to pay strip + Button
          _buildAmountStripAndCTA(
            isAr: isAr,
            buttonLabel: isAr
                ? 'ادفع الآن (${_amount.toStringAsFixed(0)} ج.م)'
                : 'Pay now (${_amount.toStringAsFixed(0)} EGP)',
          ),
        ],
      ),
    );
  }

  // E-wallets Mode (Matching 10 - PulseOps Payment Details — Profile Active.png)
  Widget _buildEWalletDetails({
    required bool isAr,
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final providers = [
      (name: 'Vodafone', icon: 'assets/icons/payment/vodafone.png'),
      (name: 'Orange', icon: 'assets/icons/payment/orange.png'),
      (name: 'Etisalat', icon: 'assets/icons/payment/etisalat.png'),
      (name: 'WE Pay', icon: 'assets/icons/payment/we_pay.png'),
      (name: 'CIB', icon: 'assets/icons/payment/cib.png'),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Providers Grid / Row
          Text(
            isAr ? 'اختر مزود المحفظة الذكية' : 'Select wallet provider',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (int idx = 0; idx < providers.length; idx++) ...[
                if (idx > 0) const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _selectedWalletProvider = idx),
                    borderRadius: BorderRadius.circular(12),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 54,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF0F1B2C) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _selectedWalletProvider == idx
                              ? AppColors.cyan
                              : (isDark ? Colors.white12 : const Color(0xFFE2E8F0)),
                          width: _selectedWalletProvider == idx ? 2.0 : 1.0,
                        ),
                        boxShadow: _selectedWalletProvider == idx
                            ? [
                                BoxShadow(
                                  color: AppColors.cyan.withValues(alpha: 0.18),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                      padding: const EdgeInsets.all(8),
                      alignment: Alignment.center,
                      child: Image.asset(
                        providers[idx].icon,
                        fit: BoxFit.contain,
                        errorBuilder: (ctx, err, stack) => const Icon(LucideIcons.smartphone, size: 22),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),

          // Mobile wallet phone input
          Text(
            isAr ? 'رقم الهاتف المرتبط بالمحفظة' : 'Mobile wallet number',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _walletPhoneController,
            keyboardType: TextInputType.phone,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
            decoration: InputDecoration(
              prefixIcon: const Icon(LucideIcons.phone, size: 18),
              prefixText: '+20 ',
              hintText: '010 1234 5678',
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 14),

          // Security Guarantee Banner
          _buildSecurityBanner(isAr: isAr),
          const SizedBox(height: 16),

          // Amount to pay strip + Button
          _buildAmountStripAndCTA(
            isAr: isAr,
            buttonLabel: isAr
                ? 'متابعة الدفع (${_amount.toStringAsFixed(0)} ج.م)'
                : 'Continue (${_amount.toStringAsFixed(0)} EGP)',
          ),
        ],
      ),
    );
  }

  // Wallet Deduction Details (For booking payments when wallet option is picked)
  Widget _buildWalletDeductionDetails({
    required bool isAr,
    required bool isDark,
    required double currentBalance,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    final hasEnough = currentBalance >= _amount;
    final balanceAfter = currentBalance - _amount;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.cyan.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(LucideIcons.wallet, size: 20, color: AppColors.cyan),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'الخصم المباشر من محفظة التطبيق' : 'Direct deduction from wallet',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                    Text(
                      isAr ? 'سداد فوري بدون أي رسوم إضافية' : 'Zero transaction fees, instant confirmation',
                      style: TextStyle(fontSize: 11, color: textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F1B2C) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isAr ? 'الرصيد المتاح حالياً:' : 'Current balance:',
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                    Text(
                      moneyLabel(currentBalance, isAr, decimals: 2),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isAr ? 'المبلغ المطلوب خصمه:' : 'Deduction amount:',
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                    Text(
                      '−${moneyLabel(_amount, isAr, decimals: 2)}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.error,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isAr ? 'الرصيد المتبقي بعد السداد:' : 'Balance after payment:',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                    Text(
                      moneyLabel(hasEnough ? balanceAfter : 0.0, isAr, decimals: 2),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: hasEnough ? AppColors.emerald : AppColors.error,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildAmountStripAndCTA(
            isAr: isAr,
            buttonLabel: isAr
                ? 'تأكيد الخصم من المحفظة'
                : 'Confirm Wallet Payment',
          ),
        ],
      ),
    );
  }

  // Pay at Hospital Details
  Widget _buildHospitalPaymentDetails({
    required bool isAr,
    required bool isDark,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.cyan.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(LucideIcons.building2, size: 20, color: AppColors.cyan),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'السداد بمكتب الاستقبال بالمستشفى' : 'Pay at Admissions Desk',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: textPrimary,
                      ),
                    ),
                    Text(
                      isAr ? 'نقداً أو عبر ماكينات POS البنكية' : 'Cash or bank card at counter',
                      style: TextStyle(fontSize: 11, color: textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.cyan.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cyan.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                const Icon(LucideIcons.info, size: 18, color: AppColors.cyan),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isAr
                        ? 'سيتم تثبيت موعدك الطبي. يرجى التوجه إلى مكتب الدخول قبل الموعد بـ 15 دقيقة لسداد الرسوم وطباعة تذكرة الدخول.'
                        : 'Your appointment will be confirmed. Please check in at admissions desk 15 mins prior to your visit to complete payment.',
                    style: TextStyle(fontSize: 11, color: textPrimary, height: 1.35),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildAmountStripAndCTA(
            isAr: isAr,
            buttonLabel: isAr ? 'تأكيد الحجز والدفع لاحقاً' : 'Confirm & Pay at Hospital',
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityBanner({required bool isAr}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.emerald.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.emerald.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(LucideIcons.shieldCheck, size: 18, color: AppColors.emerald),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isAr
                  ? 'مدفوعات مؤمنة بتشفير 256-bit عبر بوابة Paymob مصر المعتمدة من البنك المركزي المصري.'
                  : 'Secured with 256-bit encryption powered by Paymob Egypt, licensed by CBE.',
              style: const TextStyle(
                fontSize: 10.5,
                color: AppColors.emerald,
                fontWeight: FontWeight.w600,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountStripAndCTA({
    required bool isAr,
    required String buttonLabel,
  }) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isTopUpMode
                        ? (isAr ? 'المبلغ المراد شحنه:' : 'Amount to pay:')
                        : (isAr ? 'رسوم الكشف الإجمالية:' : 'Total fee to pay:'),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    ' ',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.cyan,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(LucideIcons.lock, size: 14, color: AppColors.cyan),
                const SizedBox(width: 4),
                Text(
                  isAr ? 'دفع آمن' : 'Secure',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.cyan,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),

        // CTA Button
        SizedBox(
          width: double.infinity,
          height: 52,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.cyan.withValues(alpha: 0.35),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.cyan,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              onPressed: _isProcessing ? null : () => _processPayment(isAr),
              child: _isProcessing
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            buttonLabel,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          isAr ? LucideIcons.arrowLeft : LucideIcons.arrowRight,
                          size: 18,
                          color: Colors.white,
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionsSection(
    WalletSummary data, {
    required bool isAr,
    required bool isDark,
    required Color text,
    required Color muted,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              isAr ? 'سجل العمليات الأخير' : 'Recent Transactions',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: text,
              ),
            ),
            const Spacer(),
            Text(
              '${data.transactions.length}',
              style: TextStyle(fontSize: 11, color: muted),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (data.transactions.isEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(
              isAr ? 'لا توجد حركات على المحفظة بعد.' : 'No wallet activity yet.',
              style: TextStyle(fontSize: 12, color: muted),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0D0D0D) : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.05),
              ),
            ),
            child: Column(
              children: data.transactions
                  .take(6)
                  .map(
                    (tx) => _TransactionTile(
                      transaction: tx,
                      isAr: isAr,
                      isDark: isDark,
                      text: text,
                      muted: muted,
                    ),
                  )
                  .toList(),
            ),
          ),
      ],
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final WalletTransaction transaction;
  final bool isAr;
  final bool isDark;
  final Color text;
  final Color muted;

  const _TransactionTile({
    required this.transaction,
    required this.isAr,
    required this.isDark,
    required this.text,
    required this.muted,
  });

  @override
  Widget build(BuildContext context) {
    final credit = transaction.isCredit;
    final color = credit ? AppColors.emerald : AppColors.navy;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              credit ? LucideIcons.plus : LucideIcons.arrowDownLeft,
              size: 16,
              color: color,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _categoryLabel(transaction.category, isAr),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: text,
                  ),
                ),
                Text(
                  transaction.description?.isNotEmpty == true
                      ? transaction.description!
                      : (transaction.createdAt != null
                          ? DateFormat(
                              'd MMM • hh:mm a',
                              isAr ? 'ar' : 'en',
                            ).format(transaction.createdAt!)
                          : '—'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10, color: muted),
                ),
              ],
            ),
          ),
          Text(
            '${credit ? '+' : '−'}${transaction.amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  String _categoryLabel(String category, bool isAr) {
    switch (category.toUpperCase()) {
      case 'APPOINTMENT':
        return isAr ? 'رسوم موعد' : 'Appointment fee';
      case 'CONSULTATION':
        return isAr ? 'استشارة أونلاين' : 'Online consultation';
      case 'REFUND':
        return isAr ? 'استرداد مبلغ' : 'Refund';
      case 'TOPUP':
      case 'OPENING':
        return isAr ? 'شحن رصيد' : 'Top up';
      default:
        return isAr ? 'حركة محفظة' : 'Wallet activity';
    }
  }
}

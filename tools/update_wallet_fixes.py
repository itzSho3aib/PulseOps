import re

path = 'lib/features/engagement/screens/wallet_screen.dart'
with open(path, 'r', encoding='utf-8') as f:
    code = f.read()

# 1. Add PulseOpsLogo import if not present
if "pulseops_logo.dart" not in code:
    code = code.replace(
        "import '../../../core/utils/currency.dart';",
        "import '../../../core/utils/currency.dart';\nimport '../../../core/widgets/pulseops_logo.dart';"
    )

# 2. Replace _buildTopAppBar
old_appbar = """  PreferredSizeWidget _buildTopAppBar(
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
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF132238) : Colors.white,
            borderRadius: BorderRadius.circular(8),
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
      title: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.cyan, Color(0xFF0284C7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(7),
              ),
              child: const Icon(LucideIcons.activity, size: 14, color: Colors.white),
            ),
            const SizedBox(width: 6),
            Text(
              'PulseOps',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.white : AppColors.navy,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
      ),
      centerTitle: true,
      actions: [
        IconButton(
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(4),
          icon: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF132238) : Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.08),
              ),
            ),
            child: const Icon(LucideIcons.bell, size: 16, color: AppColors.cyan),
          ),
          onPressed: () {},
        ),
        const SizedBox(width: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.cyan, width: 1.5),
              image: const DecorationImage(
                image: AssetImage('assets/images/doctors/dr-khaled.jpg'),
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
      ],
    );
  }"""

new_appbar = """  PreferredSizeWidget _buildTopAppBar(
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
            color: isDark ? const Color(0xFF132238) : Colors.white,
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
      title: PulseOpsLogo(
        size: 28,
        showText: true,
        isDark: isDark,
        subtitle: '',
      ),
      centerTitle: true,
      actions: const [
        SizedBox(width: 44),
      ],
    );
  }"""

code = code.replace(old_appbar.replace('\r\n', '\n'), new_appbar.replace('\r\n', '\n'))
code = code.replace(old_appbar, new_appbar)

# 3. Fix E-Wallet row symmetry and centering
old_ewallet_row = """          Row(
            children: List.generate(providers.length, (idx) {
              final p = providers[idx];
              final isSelected = _selectedWalletProvider == idx;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: idx < providers.length - 1 ? 8 : 0,
                  ),
                  child: InkWell(
                    onTap: () => setState(() => _selectedWalletProvider = idx),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF0F1B2C) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? AppColors.cyan : (isDark ? Colors.white10 : Colors.black12),
                          width: isSelected ? 2.0 : 1.0,
                        ),
                      ),
                      padding: const EdgeInsets.all(6),
                      child: Center(
                        child: Image.asset(
                          p.icon,
                          width: 38,
                          height: 38,
                          fit: BoxFit.contain,
                          errorBuilder: (ctx, err, stack) => const Icon(LucideIcons.smartphone, size: 22),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),"""

new_ewallet_row = """          Row(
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
          ),"""

code = code.replace(old_ewallet_row.replace('\r\n', '\n'), new_ewallet_row.replace('\r\n', '\n'))
code = code.replace(old_ewallet_row, new_ewallet_row)

# 4. Fix Card inputs to be LTR and show high-res icons
old_card_field = """          TextField(
            controller: _cardNumberController,
            keyboardType: TextInputType.number,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: textPrimary,
              letterSpacing: 1.0,
            ),
            decoration: InputDecoration(
              prefixIcon: const Icon(LucideIcons.creditCard, size: 18),
              suffixIcon: Padding(
                padding: const EdgeInsets.only(right: 6, left: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/icons/payment/visa.png',
                      width: 28,
                      height: 16,
                      fit: BoxFit.contain,
                      errorBuilder: (ctx, err, stack) => const Icon(LucideIcons.creditCard, size: 18),
                    ),
                    const SizedBox(width: 6),
                    Image.asset(
                      'assets/icons/payment/mastercard.png',
                      width: 22,
                      height: 16,
                      fit: BoxFit.contain,
                      errorBuilder: (ctx, err, stack) => const Icon(LucideIcons.creditCard, size: 18),
                    ),
                  ],
                ),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),"""

new_card_field = """          TextField(
            controller: _cardNumberController,
            keyboardType: TextInputType.number,
            textDirection: TextDirection.ltr,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: textPrimary,
              letterSpacing: 1.2,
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
          ),"""

code = code.replace(old_card_field.replace('\r\n', '\n'), new_card_field.replace('\r\n', '\n'))
code = code.replace(old_card_field, new_card_field)

with open(path, 'w', encoding='utf-8') as f:
    f.write(code)

print('wallet_screen.dart successfully updated!')

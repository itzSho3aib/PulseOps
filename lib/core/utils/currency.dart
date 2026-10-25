/// Localized currency labels for Arabic-first UI.
///
/// Amounts can keep their numeric form; only the currency suffix changes so an
/// Arabic screen never shows an English-only label such as `EGP`.
String currencyLabel(String currency, bool isArabic) {
  if (!isArabic) return currency;
  switch (currency.toUpperCase()) {
    case 'EGP':
      return 'جنيه';
    case 'USD':
      return 'دولار';
    case 'SAR':
      return 'ريال';
    default:
      return currency;
  }
}

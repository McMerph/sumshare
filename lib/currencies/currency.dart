import '../domain/group_currency.dart';

class Currency {
  const Currency(
    this.code, {
    required this.symbol,
    required this.decimalPlaces,
    required this.nameByLanguage,
  });

  final String code;
  final String symbol;
  final int decimalPlaces;
  final Map<String, String> nameByLanguage;

  String get symbolAndCode => symbol == code ? code : '$symbol $code';

  GroupCurrency get forGroup => (code: code, decimalPlaces: decimalPlaces);

  String nameIn(String language) => nameByLanguage[language]!;
}

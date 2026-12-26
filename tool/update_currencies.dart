import 'dart:convert';
import 'dart:io';

const cldrVersion = '49.1.0';
const languages = ['en', 'ru'];
const outputPath = 'lib/currencies/currency_data.dart';

Future<void> main() async {
  final supplemental = await _download('cldr-core/supplemental/currencyData');
  final currencyData =
      (supplemental['supplemental'] as Map)['currencyData'] as Map;
  final detailsByLanguage = {
    for (final language in languages)
      language: _detailsIn(
        await _download('cldr-numbers-full/main/$language/currencies'),
        language,
      ),
  };

  final codes = <String>{};
  final codeByRegion = <String, String>{};
  for (final MapEntry(key: region, value: history)
      in (currencyData['region'] as Map).entries) {
    final current = [
      for (final entry in history as List)
        for (final MapEntry(key: code, value: use) in (entry as Map).entries)
          if (_isCurrent(use as Map)) code as String,
    ];
    if (current.isEmpty) continue;
    codes.addAll(current);
    codeByRegion[region as String] = current.first;
  }

  final likely = await _download('cldr-core/supplemental/likelySubtags');
  final likelySubtags = (likely['supplemental'] as Map)['likelySubtags'] as Map;

  final fractions = currencyData['fractions'] as Map;
  int decimalPlacesOf(String code) =>
      int.parse((fractions[code] ?? fractions['DEFAULT'])['_digits'] as String);

  final output = StringBuffer('''
// Generated file. Do not edit.
// Create it again with: dart run tool/update_currencies.dart
//
// Data from Unicode CLDR $cldrVersion.
// Copyright © 1991-2026 Unicode, Inc.
// SPDX-License-Identifier: Unicode-3.0
// https://www.unicode.org/license.txt

import 'currency.dart';

const currencies = [
''');
  for (final code in codes.toList()..sort()) {
    final english = detailsByLanguage['en']![code] as Map;
    final names = [
      for (final language in languages)
        '${_quoted(language)}: '
            '${_quoted(_capitalized(detailsByLanguage[language]![code]['displayName'] as String))}',
    ];
    output.writeln(
      'Currency(${_quoted(code)}, '
      'symbol: ${_quoted(english['symbol-alt-narrow'] as String? ?? english['symbol'] as String)}, '
      'decimalPlaces: ${decimalPlacesOf(code)}, '
      'nameByLanguage: {${names.join(', ')}},),',
    );
  }
  output.writeln('];\n\nconst currencyCodeByRegion = {');
  for (final region in codeByRegion.keys.toList()..sort()) {
    output.writeln('${_quoted(region)}: ${_quoted(codeByRegion[region]!)},');
  }
  output.writeln('};\n\nconst languageByRegion = {');
  for (final region in codeByRegion.keys.toList()..sort()) {
    // CLDR leaves out regions where its default, English, is most likely.
    final locale =
        (likelySubtags['und-$region'] ?? likelySubtags['und']) as String;
    output.writeln('${_quoted(region)}: ${_quoted(locale.split('-').first)},');
  }
  output.writeln('};');

  await File(outputPath).writeAsString(output.toString());
  await Process.run(Platform.resolvedExecutable, ['format', outputPath]);
  stdout.writeln('Saved ${codes.length} currencies to $outputPath');
}

Future<Map<String, dynamic>> _download(String path) async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(
      Uri.https(
        'raw.githubusercontent.com',
        'unicode-org/cldr-json/$cldrVersion/cldr-json/$path.json',
      ),
    );
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('$path: status ${response.statusCode}');
    }
    final body = await response.transform(utf8.decoder).join();
    return jsonDecode(body) as Map<String, dynamic>;
  } finally {
    client.close();
  }
}

Map<dynamic, dynamic> _detailsIn(Map<String, dynamic> file, String language) =>
    ((file['main'] as Map)[language] as Map)['numbers']['currencies'] as Map;

bool _isCurrent(Map<dynamic, dynamic> use) {
  final today = DateTime.now().toIso8601String().substring(0, 10);
  final from = use['_from'] as String?;
  final to = use['_to'] as String?;
  return use['_tender'] != 'false' &&
      from != null &&
      from.compareTo(today) <= 0 &&
      (to == null || to.compareTo(today) >= 0);
}

String _capitalized(String name) => name[0].toUpperCase() + name.substring(1);

String _quoted(String text) =>
    "'${text.replaceAll(r'\', r'\\').replaceAll(r'$', r'\$').replaceAll("'", r"\'")}'";

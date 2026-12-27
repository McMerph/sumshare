import 'package:flutter/widgets.dart';

import '../currencies/currency.dart';
import '../currencies/find_currency.dart';

Currency? get regionCurrency => currencyUsedIn(
  WidgetsBinding.instance.platformDispatcher.locale.countryCode,
);

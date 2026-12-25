typedef GroupCurrency = ({String? code, int decimalPlaces});

const GroupCurrency noCurrency = (code: null, decimalPlaces: 2);

GroupCurrency unlistedCurrency(String code) =>
    (code: code, decimalPlaces: noCurrency.decimalPlaces);

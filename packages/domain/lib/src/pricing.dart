/// Which price applies to a line: customer price, then quantity tier, then list.
/// The phone uses it when selling and the desktop again when reviewing.
library;

typedef PriceRow = ({String kind, String? customerId, int amount, int minQuantity});

typedef Price = ({int amount, int list, int minimum, String source});

/// Null when the product unit has no sale price.
Price? resolvePrice(Iterable<PriceRow> rows, {required String customerId, required int quantity}) {
  int? list, tier, own;
  var tierFrom = 1;
  var minimum = 0;
  for (final row in rows) {
    switch (row.kind) {
      case 'sale' when row.minQuantity <= 1:
        list = row.amount;
      case 'sale' when row.minQuantity <= quantity && row.minQuantity > tierFrom:
        tier = row.amount;
        tierFrom = row.minQuantity;
      case 'customer' when row.customerId == customerId:
        own = row.amount;
      case 'min_sale':
        minimum = row.amount;
    }
  }
  final amount = own ?? tier ?? list;
  if (amount == null) return null;
  return (
    amount: amount,
    list: list ?? amount,
    minimum: minimum,
    source: own != null ? 'customer' : (tier != null ? 'quantity' : 'list'),
  );
}

/// Quantities are integers in a product's base unit. Every other unit holds a
/// whole number of base units.
library;

int toBaseQuantity(int unitQuantity, int factor) {
  if (factor <= 0) throw ArgumentError.value(factor, 'factor');
  return unitQuantity * factor;
}

/// Splits a base quantity into whole units and the loose remainder,
/// e.g. 50 pieces with a carton of 24 is 2 cartons and 2 pieces.
({int whole, int remainder}) splitBaseQuantity(int baseQuantity, int factor) {
  if (factor <= 0) throw ArgumentError.value(factor, 'factor');
  if (baseQuantity < 0) throw ArgumentError.value(baseQuantity, 'baseQuantity');
  return (whole: baseQuantity ~/ factor, remainder: baseQuantity % factor);
}

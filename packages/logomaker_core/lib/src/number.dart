/// Formats a coordinate with at most four decimals and no trailing zeros.
String formatNumber(double value) {
  var text = value.toStringAsFixed(4);
  if (text.contains('.')) {
    text = text.replaceFirst(RegExp(r'\.?0+$'), '');
  }
  return text == '-0' ? '0' : text;
}

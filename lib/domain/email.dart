// Accept common unquoted email addresses, including plus tags and subdomains.
final _localPart = RegExp(r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+$");
final _domainLabel = RegExp(r'^[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$');
final _suffix = RegExp(r'^(?:[a-zA-Z]{2,63}|xn--[a-zA-Z0-9-]+)$');

String? validateEmail(String? input) {
  final email = input?.trim() ?? '';
  if (email.isEmpty) return 'Enter your email address.';
  const invalid = 'Enter a valid email address.';
  final parts = email.split('@');
  if (email.length > 254 || parts.length != 2) return invalid;

  final local = parts.first;
  if (local.length > 64 ||
      !_localPart.hasMatch(local) ||
      local.startsWith('.') ||
      local.endsWith('.') ||
      local.contains('..')) {
    return invalid;
  }

  final labels = parts.last.split('.');
  if (labels.length < 2 ||
      !labels.every(_domainLabel.hasMatch) ||
      !_suffix.hasMatch(labels.last)) {
    return invalid;
  }
  return null;
}

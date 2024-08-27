// Contains validator functions for [TextFormField] or [TextField].

/// Validates a given phone number.
String? phoneValidator(String? phoneInput) {
  if (phoneInput == null || phoneInput.isEmpty) {
    return 'Phone number is required';
  } else {
    final phoneRegex = RegExp(r'^[0-9]+$');
    if (!phoneRegex.hasMatch(phoneInput)) {
      return 'Enter a valid phone number';
    }
  }
  return null;
}

/// Validates a given email address.
String? emailValidator(String? emailInput) {
  if (emailInput == null || emailInput.isEmpty) {
    return 'Email address is required';
  } else {
    final emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(emailInput)) {
      return 'Enter a valid email address';
    }
  }
  return null;
}

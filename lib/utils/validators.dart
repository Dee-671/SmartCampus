class InputValidators {
  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your email';
    }
    final email = value.trim();
    
    // Check for dummy generic prefixes
    if (email.contains('@')) {
      final prefix = email.split('@')[0].toLowerCase();
      if (prefix == '123' || prefix == 'abc' || prefix == 'test' || prefix == 'dummy') {
        return 'Please enter a real, non-generic email address';
      }
    }

    // Strong email validation regex
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    if (!emailRegex.hasMatch(email)) {
      return 'Enter a valid email address';
    }
    
    return null;
  }

  static String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter a name';
    }
    final name = value.trim();
    
    // Allow alphabets, spaces, dots, apostrophes, and hyphens
    final nameRegex = RegExp(r"^[a-zA-Z\s\.\'\-]+$");
    if (!nameRegex.hasMatch(name)) {
      return 'Name contains invalid characters';
    }
    
    return null;
  }
  static String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your phone number';
    }
    final phone = value.trim();
    final phoneRegex = RegExp(r'^[0-9]{10}$');
    if (!phoneRegex.hasMatch(phone)) {
      return 'Enter a valid 10-digit phone number';
    }
    return null;
  }
}

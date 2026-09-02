class DocumentValidators {
  static bool isValidCpf(String value) {
    final digits = _onlyDigits(value);
    if (digits.length != 11) return false;
    if (RegExp(r'^(\d)\1{10}$').hasMatch(digits)) return false;

    final nums = digits.split('').map(int.parse).toList();
    final d1 = _checkDigit(nums.sublist(0, 9), 10);
    if (d1 != nums[9]) return false;
    final d2 = _checkDigit(nums.sublist(0, 10), 11);
    return d2 == nums[10];
  }

  static bool isValidCnpj(String value) {
    final digits = _onlyDigits(value);
    if (digits.length != 14) return false;
    if (RegExp(r'^(\d)\1{13}$').hasMatch(digits)) return false;

    final nums = digits.split('').map(int.parse).toList();
    const pesos1 = [5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2];
    const pesos2 = [6, 5, 4, 3, 2, 9, 8, 7, 6, 5, 4, 3, 2];

    final d1 = _checkDigitWeighted(nums.sublist(0, 12), pesos1);
    if (d1 != nums[12]) return false;
    final d2 = _checkDigitWeighted(nums.sublist(0, 13), pesos2);
    return d2 == nums[13];
  }

  static bool isValid(String value, String tipo) =>
      tipo == 'CNPJ' ? isValidCnpj(value) : isValidCpf(value);

  static String _onlyDigits(String value) =>
      value.replaceAll(RegExp(r'\D'), '');

  static int _checkDigit(List<int> base, int factor) {
    var soma = 0;
    for (var i = 0; i < base.length; i++) {
      soma += base[i] * (factor - i);
    }
    final resto = soma % 11;
    return resto < 2 ? 0 : 11 - resto;
  }

  static int _checkDigitWeighted(List<int> base, List<int> pesos) {
    var soma = 0;
    for (var i = 0; i < base.length; i++) {
      soma += base[i] * pesos[i];
    }
    final resto = soma % 11;
    return resto < 2 ? 0 : 11 - resto;
  }
}

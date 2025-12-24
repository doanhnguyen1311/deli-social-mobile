enum Gender {
  male('male'),
  female('female');

  final String value;
  const Gender(this.value);

  static Gender? fromValue(String? value) {
    if (value == null) return null;
    return Gender.values.firstWhere(
      (e) => e.value == value,
      orElse: () => Gender.male, // fallback
    );
  }
}

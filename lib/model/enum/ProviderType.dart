enum ProviderType {
  LOCAL,
  GOOGLE,
  FACEBOOK;

  static ProviderType? fromValue(String? value) {
    if (value == null) return null;

    return ProviderType.values.firstWhere(
      (e) => e.name.toUpperCase() == value.toUpperCase(),
      orElse: () => ProviderType.LOCAL,
    );
  }
}

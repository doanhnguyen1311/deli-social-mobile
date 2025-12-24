class Setting {
  final String? language;
  final String? theme;
  final bool? notificationsEnabled;
  final bool? soundOn;

  Setting({
    this.language,
    this.theme,
    this.notificationsEnabled,
    this.soundOn,
  });

  factory Setting.fromJson(Map<String, dynamic> json) {
    return Setting(
      language: json['language'],
      theme: json['theme'],
      notificationsEnabled: json['notificationsEnabled'],
      soundOn: json['soundOn'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'language': language,
      'theme': theme,
      'notificationsEnabled': notificationsEnabled,
      'soundOn': soundOn,
    };
  }
}

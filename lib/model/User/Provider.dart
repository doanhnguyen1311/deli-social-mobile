import 'package:deli_social_mobile/model/enum/ProviderType.dart';

class Provider {
  final String? providerId;
  final ProviderType? provider;

  Provider({
    this.providerId,
    this.provider,
  });

  factory Provider.fromJson(Map<String, dynamic> json) {
    return Provider(
      providerId: json['providerId'],
      provider: ProviderType.fromValue(json['provider']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'providerId': providerId,
      'provider': provider?.name,
    };
  }
}

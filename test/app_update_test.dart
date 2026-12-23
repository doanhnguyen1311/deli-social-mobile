import 'package:deli_social_mobile/service/update/app_update_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const tag = 'Deli-Social-v2.10';
  final asset = {
    'size': 100,
    'digest': 'sha256:${'a' * 64}',
    'browser_download_url':
        'https://github.com/doanhnguyen1311/deli-social-mobile/releases/download/$tag/$tag.apk',
  };
  final release = {
    'tag_name': tag,
    'assets': [asset],
  };
  test('compare numeric versions and ignore same/older releases', () {
    expect(AppUpdateService.parseRelease(release, '2.9.9')?.version, '2.10.0');
    expect(AppUpdateService.parseRelease(release, '2.10.0'), isNull);
    expect(AppUpdateService.parseRelease(release, '2.11.0'), isNull);
  });
  test('reject debug tags, external APKs and missing checksums', () {
    for (final invalid in [
      {...release, 'tag_name': 'mobile-debug-2026-12-23'},
      {
        ...release,
        'assets': [
          {...asset, 'browser_download_url': 'https://example.org/a.apk'},
        ],
      },
      {
        ...release,
        'assets': [
          {...asset, 'digest': null},
        ],
      },
    ]) {
      expect(
        () => AppUpdateService.parseRelease(invalid, '2.0.0'),
        throwsFormatException,
      );
    }
  });
}

import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:deli_social_mobile/service/dashboard/dashboard-service.dart';
import 'package:deli_social_mobile/model/User.dart';
import 'package:deli_social_mobile/service/social/social_api.dart';
import 'package:deli_social_mobile/service/update/app_update_service.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Settings extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  User? user;
  bool isLoading = true;
  String selectedLanguage = 'Tiếng Việt';
  bool notificationEnabled = true;
  bool soundOn = false;
  String themeMode = 'dark'; // 'dark' or 'light'
  String? _updateStatus;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
    _loadUserInfo();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      selectedLanguage =
          prefs.getString('settings.language') ?? selectedLanguage;
      notificationEnabled = prefs.getBool('settings.notifications') ?? true;
      soundOn = prefs.getBool('settings.sound') ?? soundOn;
      themeMode = prefs.getString('settings.theme') ?? themeMode;
    });
  }

  Future<void> _savePreference(String key, Object value) async {
    final prefs = await SharedPreferences.getInstance();
    if (value is bool) await prefs.setBool(key, value);
    if (value is String) await prefs.setString(key, value);
  }

  Future<void> _saveNotificationPreference(bool value) async {
    await _savePreference('settings.notifications', value);
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');
    if (userId == null || userId.isEmpty) return;
    try {
      await SocialApi.put(
        '/settings/$userId',
        body: {'notificationsEnabled': value},
      );
    } catch (_) {
      // Local preference still controls foreground notifications when offline.
    }
  }

  Future<void> _checkForUpdate() async {
    if (_updateStatus != null) return;
    setState(() => _updateStatus = 'Đang kiểm tra…');
    try {
      final update = await AppUpdateService.check();
      if (!mounted) return;
      if (update == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bạn đang dùng phiên bản mới nhất')),
        );
        return;
      }
      final install = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Có bản cập nhật mới'),
          content: Text(
            'Phiên bản ${update.version} (${(update.size / 1048576).ceil()} MB). Tải và cài đặt ngay?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Để sau'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Cập nhật'),
            ),
          ],
        ),
      );
      if (install != true || !mounted) return;
      setState(() => _updateStatus = 'Đang chuẩn bị tải…');
      await AppUpdateService.downloadAndInstall(update, (percent) {
        final status = percent >= 100
            ? 'Đang kiểm tra APK…'
            : 'Đang tải $percent%';
        if (mounted && _updateStatus != status)
          setState(() => _updateStatus = status);
      });
    } catch (error) {
      if (!mounted) return;
      final message = switch (error) {
        PlatformException(:final message?) => message,
        FormatException() => 'Bản cập nhật không hợp lệ. Vui lòng thử lại sau.',
        _ =>
          'Không thể cập nhật. Kiểm tra mạng và dung lượng trống rồi thử lại.',
      };
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _updateStatus = null);
    }
  }

  Future<void> _loadUserInfo() async {
    final result = await DashboardService.getInfo();

    if (!mounted) return;

    if (result.success) {
      setState(() {
        user = result.data;
        isLoading = false;
      });
    } else {
      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(result.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Cài đặt',
          style: TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // NGÔN NGỮ Section
              Text(
                'NGÔN NGỮ',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white.withOpacity(0.3)),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonFormField<String>(
                  value: selectedLanguage,
                  dropdownColor: Color(0xFF2A2B3E),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  style: TextStyle(color: Colors.white, fontSize: 16),
                  icon: Icon(Icons.keyboard_arrow_down, color: Colors.white),
                  items: ['Tiếng Việt', 'English'].map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (newValue) {
                    setState(() {
                      selectedLanguage = newValue!;
                    });
                    _savePreference('settings.language', newValue!);
                  },
                ),
              ),
              SizedBox(height: 32),

              // THÔNG BÁO Section
              Text(
                'THÔNG BÁO',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Thông báo (NotificationEnabled)',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ),
                  SizedBox(width: 8),
                  Switch(
                    value: notificationEnabled,
                    onChanged: (value) {
                      setState(() {
                        notificationEnabled = value;
                      });
                      _saveNotificationPreference(value);
                    },
                    activeColor: const Color(0xFF8224E3),
                    inactiveThumbColor: Colors.white,
                    inactiveTrackColor: Colors.grey.withOpacity(0.5),
                  ),
                ],
              ),
              SizedBox(height: 32),

              // ÂM THANH Section
              Text(
                'ÂM THANH',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Âm thanh (SoundOn)',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ),
                  SizedBox(width: 8),
                  Switch(
                    value: soundOn,
                    onChanged: (value) {
                      setState(() {
                        soundOn = value;
                      });
                      _savePreference('settings.sound', value);
                    },
                    activeColor: const Color(0xFF8224E3),
                    inactiveThumbColor: Colors.white,
                    inactiveTrackColor: Colors.grey.withOpacity(0.5),
                  ),
                ],
              ),
              SizedBox(height: 32),

              if (!kIsWeb &&
                  defaultTargetPlatform == TargetPlatform.android) ...[
                Text(
                  'CẬP NHẬT',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
                SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white.withOpacity(0.3)),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: ListTile(
                    leading: const Icon(
                      Icons.system_update_alt,
                      color: Colors.white,
                    ),
                    title: const Text(
                      'Kiểm tra cập nhật',
                      style: TextStyle(color: Colors.white),
                    ),
                    subtitle: Text(
                      _updateStatus ?? 'Tải bản mới từ GitHub',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    trailing: _updateStatus != null
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(
                            Icons.chevron_right,
                            color: Colors.white70,
                          ),
                    onTap: _updateStatus != null ? null : _checkForUpdate,
                  ),
                ),
                SizedBox(height: 32),
              ],
              // GIAO DIỆN Section
              Text(
                'GIAO DIỆN',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
              ),
              SizedBox(height: 12),
              InkWell(
                onTap: () {
                  setState(() {
                    themeMode = 'dark';
                  });
                  _savePreference('settings.theme', 'dark');
                },
                child: Container(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.nightlight_round,
                        color: Colors.white,
                        size: 28,
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          'Chế độ tối (DarkMode)',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ),
                      Radio<String>(
                        value: 'dark',
                        groupValue: themeMode,
                        onChanged: (value) {
                          setState(() {
                            themeMode = value!;
                          });
                          _savePreference('settings.theme', value!);
                        },
                        activeColor: const Color(0xFF8224E3),
                      ),
                    ],
                  ),
                ),
              ),
              InkWell(
                onTap: () {
                  setState(() {
                    themeMode = 'light';
                  });
                  _savePreference('settings.theme', 'light');
                },
                child: Container(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    children: [
                      Icon(Icons.wb_sunny, color: Colors.white, size: 28),
                      SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          'Chế độ sáng (LightMode)',
                          style: TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ),
                      Radio<String>(
                        value: 'light',
                        groupValue: themeMode,
                        onChanged: (value) {
                          setState(() {
                            themeMode = value!;
                          });
                          _savePreference('settings.theme', value!);
                        },
                        activeColor: const Color(0xFF8224E3),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

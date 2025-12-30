import 'dart:ui';
import 'package:deli_social_mobile/service/dashboard/dashboard-service.dart';
import 'package:deli_social_mobile/model/User.dart';
import 'package:flutter/material.dart';

class Settings extends StatefulWidget {
  @override
  State<StatefulWidget> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  User? user;
  bool isLoading = true;
  String selectedLanguage = 'Tiếng Việt';
  bool notificationEnabled = false;
  bool soundOn = false;
  String themeMode = 'dark'; // 'dark' or 'light'

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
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
                  Text(
                    'Thông báo (NotificationEnabled)',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                  Switch(
                    value: notificationEnabled,
                    onChanged: (value) {
                      setState(() {
                        notificationEnabled = value;
                      });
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
                  Text(
                    'Âm thanh (SoundOn)',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                  Switch(
                    value: soundOn,
                    onChanged: (value) {
                      setState(() {
                        soundOn = value;
                      });
                    },
                    activeColor: const Color(0xFF8224E3),
                    inactiveThumbColor: Colors.white,
                    inactiveTrackColor: Colors.grey.withOpacity(0.5),
                  ),
                ],
              ),
              SizedBox(height: 32),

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

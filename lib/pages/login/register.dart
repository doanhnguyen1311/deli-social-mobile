import 'package:deli_social_mobile/service/social/social_api.dart';
import 'package:flutter/material.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _fullName = TextEditingController();
  final _phone = TextEditingController();
  final _birthday = TextEditingController();
  final _code = TextEditingController();
  List<Map<String, dynamic>> _provinces = [];
  Map<String, dynamic>? _province;
  String _gender = 'MALE';
  String _channel = 'EMAIL';
  String? _verificationId;
  String? _destination;
  int _step = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadProvinces();
  }

  @override
  void dispose() {
    for (final c in [
      _username,
      _email,
      _password,
      _fullName,
      _phone,
      _birthday,
      _code,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadProvinces() async {
    try {
      final list = SocialApi.list(await SocialApi.get('/provinces'));
      if (mounted) setState(() => _provinces = list);
    } catch (_) {}
  }

  String? _required(String? value, String label) =>
      value == null || value.trim().isEmpty ? 'Nhập $label' : null;

  String? _validateAccount() {
    if (_username.text.trim().length < 3) return 'Username tối thiểu 3 ký tự';
    if (!RegExp(r'^[A-Za-z0-9._]+$').hasMatch(_username.text.trim())) {
      return 'Username chỉ gồm chữ, số, dấu chấm hoặc gạch dưới';
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_email.text.trim())) {
      return 'Email không hợp lệ';
    }
    final password = _password.text;
    if (password.length < 8 ||
        !RegExp(r'[A-Z]').hasMatch(password) ||
        !RegExp(r'[a-z]').hasMatch(password) ||
        !RegExp(r'\d').hasMatch(password)) {
      return 'Mật khẩu cần 8 ký tự, có chữ hoa, chữ thường và số';
    }
    return null;
  }

  Map<String, dynamic> _accountPayload() => {
    'username': _username.text.trim(),
    'email': _email.text.trim().toLowerCase(),
    'password': _password.text,
    'phoneNumber': _phone.text.trim(),
    'province': _province == null
        ? null
        : {
            'id': _province!['id'],
            'code': _province!['code'],
            'name': _province!['name'],
          },
    'profile': {
      'fullName': _fullName.text.trim(),
      'avatarUrl': null,
      'coverPhotoUrl': null,
      'bio': '',
      'gender': _gender,
      'birthday': _birthday.text.trim(),
      'location': _province?['name'] ?? '',
      'website': '',
      'address': _province?['name'] ?? '',
    },
    'provider': {'provider': 'LOCAL', 'providerId': ''},
    'settings': {
      'theme': 'dark',
      'language': 'vi',
      'soundOn': true,
      'notificationsEnabled': true,
      'emailNotificationSettings': '{}',
      'profileVisibilitySettings': '{}',
    },
  };

  Future<void> _requestCode() async {
    final accountError = _validateAccount();
    if (accountError != null) return _show(accountError);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_province == null) return _show('Chọn tỉnh/thành phố');
    setState(() => _busy = true);
    try {
      final decoded = await SocialApi.post(
        '/accounts/register/start',
        body: {'account': _accountPayload(), 'channel': _channel},
      );
      final data = SocialApi.map(decoded);
      _verificationId = data['verificationId']?.toString();
      _destination = data['destination']?.toString();
      if (_verificationId == null || _verificationId!.isEmpty) {
        throw Exception('Không nhận được mã xác thực');
      }
      if (mounted) setState(() => _step = 1);
    } catch (e) {
      _show(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    if (_code.text.trim().isEmpty) return _show('Nhập mã xác thực');
    setState(() => _busy = true);
    try {
      final decoded = await SocialApi.post(
        '/accounts/register/verify',
        body: {'verificationId': _verificationId, 'code': _code.text.trim()},
      );
      final data = decoded is Map ? decoded : <String, dynamic>{};
      if (data['success'] != true)
        throw Exception(data['message'] ?? 'Mã xác thực không đúng');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Đăng ký thành công. Hãy đăng nhập.')),
      );
      Navigator.pop(context);
    } catch (e) {
      _show(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickBirthday() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year - 13, now.month, now.day),
      initialDate: DateTime(now.year - 18, now.month, now.day),
    );
    if (picked != null) {
      _birthday.text =
          '${picked.day.toString().padLeft(2, '0')}/${picked.month.toString().padLeft(2, '0')}/${picked.year}';
      setState(() {});
    }
  }

  InputDecoration _decoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon),
    filled: true,
    fillColor: Colors.white.withValues(alpha: .08),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF171120),
    appBar: AppBar(
      title: Text(_step == 0 ? 'Đăng ký' : 'Xác thực tài khoản'),
      backgroundColor: const Color(0xFF21182F),
      foregroundColor: Colors.white,
    ),
    body: SafeArea(
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: _step == 0 ? _registrationForm() : _verificationForm(),
        ),
      ),
    ),
  );

  Widget _registrationForm() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text(
        'Tạo tài khoản DeliSocial',
        style: TextStyle(
          color: Colors.white,
          fontSize: 24,
          fontWeight: FontWeight.bold,
        ),
      ),
      const SizedBox(height: 18),
      TextFormField(
        controller: _username,
        style: const TextStyle(color: Colors.white),
        decoration: _decoration('Username', Icons.person_outline),
        validator: (v) => _required(v, 'username'),
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _email,
        keyboardType: TextInputType.emailAddress,
        style: const TextStyle(color: Colors.white),
        decoration: _decoration('Email', Icons.email_outlined),
        validator: (v) => _required(v, 'email'),
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _password,
        obscureText: true,
        style: const TextStyle(color: Colors.white),
        decoration: _decoration('Mật khẩu', Icons.lock_outline),
        validator: (v) => _required(v, 'mật khẩu'),
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _fullName,
        style: const TextStyle(color: Colors.white),
        decoration: _decoration('Họ và tên', Icons.badge_outlined),
        validator: (v) => _required(v, 'họ tên'),
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _phone,
        keyboardType: TextInputType.phone,
        style: const TextStyle(color: Colors.white),
        decoration: _decoration('Số điện thoại', Icons.phone_outlined),
        validator: (v) => _required(v, 'số điện thoại'),
      ),
      const SizedBox(height: 12),
      TextFormField(
        controller: _birthday,
        readOnly: true,
        onTap: _pickBirthday,
        style: const TextStyle(color: Colors.white),
        decoration: _decoration('Ngày sinh', Icons.calendar_month_outlined),
        validator: (v) => _required(v, 'ngày sinh'),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        value: _gender,
        dropdownColor: const Color(0xFF302342),
        style: const TextStyle(color: Colors.white),
        decoration: _decoration('Giới tính', Icons.wc_outlined),
        items: const [
          DropdownMenuItem(value: 'MALE', child: Text('Nam')),
          DropdownMenuItem(value: 'FEMALE', child: Text('Nữ')),
          DropdownMenuItem(value: 'OTHER', child: Text('Khác')),
        ],
        onChanged: (v) => setState(() => _gender = v ?? 'MALE'),
      ),
      const SizedBox(height: 12),
      DropdownButtonFormField<Map<String, dynamic>>(
        value: _province,
        isExpanded: true,
        dropdownColor: const Color(0xFF302342),
        style: const TextStyle(color: Colors.white),
        decoration: _decoration('Tỉnh/thành phố', Icons.location_on_outlined),
        items: _provinces
            .map(
              (p) => DropdownMenuItem(
                value: p,
                child: Text(
                  '${p['name'] ?? ''}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: (v) => setState(() => _province = v),
        validator: (_) => _province == null ? 'Chọn tỉnh/thành phố' : null,
      ),
      const SizedBox(height: 12),
      SegmentedButton<String>(
        segments: const [
          ButtonSegment(
            value: 'EMAIL',
            label: Text('Email'),
            icon: Icon(Icons.email),
          ),
          ButtonSegment(
            value: 'PHONE',
            label: Text('SMS'),
            icon: Icon(Icons.sms),
          ),
        ],
        selected: {_channel},
        onSelectionChanged: (v) => setState(() => _channel = v.first),
      ),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: _busy ? null : _requestCode,
        child: _busy
            ? const CircularProgressIndicator()
            : const Text('GỬI MÃ XÁC THỰC'),
      ),
    ],
  );

  Widget _verificationForm() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        'Mã đã gửi tới ${_destination ?? (_channel == 'EMAIL' ? _email.text : _phone.text)}',
        style: const TextStyle(color: Colors.white70),
      ),
      const SizedBox(height: 20),
      TextField(
        controller: _code,
        keyboardType: TextInputType.number,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 24,
          letterSpacing: 8,
        ),
        decoration: _decoration('Mã xác thực', Icons.verified_outlined),
      ),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: _busy ? null : _verify,
        child: _busy
            ? const CircularProgressIndicator()
            : const Text('XÁC NHẬN ĐĂNG KÝ'),
      ),
      TextButton(
        onPressed: _busy ? null : () => setState(() => _step = 0),
        child: const Text('Sửa thông tin'),
      ),
    ],
  );
}

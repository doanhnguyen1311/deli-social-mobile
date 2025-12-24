import 'dart:convert';
import 'package:deli_social_mobile/api/response/APIResponse.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:deli_social_mobile/api/baseAPI.dart';
import 'package:shared_preferences/shared_preferences.dart';


class AuthService {
  static Future<APIResponse<dynamic>> autoLogin() async{
    try{
      final token = await SharedPreferences.getInstance().then((prefs) => prefs.getString('token'));
      final res = await http.post(
        Uri.parse('$BASE_API/auth/auto-login'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        }
      );

      final resBody = jsonDecode(res.body);

      return APIResponse(
        message: resBody['message'],
        statusCode: res.statusCode,
        success: resBody['success']
      );
    }
    catch(e){
      return APIResponse(
        message: "Network error", 
        statusCode: 500, 
        success: false);
    }
  }
  
  static Future<APIResponse<dynamic>> login(
      String username,
      String password,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$BASE_API/auth/login'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'username': username,
          'password': password,
        }),
      );

      final responseBody = jsonDecode(response.body);

      if(responseBody['success']) {
        final localStorage = await SharedPreferences.getInstance();
        await localStorage.setString('token', responseBody['data']['token']);
      }

      return APIResponse(
        data: responseBody['data'],
        message: responseBody['message'] ?? '',
        statusCode: response.statusCode,
        success: response.statusCode == 200,
      );
    } catch (e) {
      return APIResponse(
        data: null,
        message: 'Network error',
        statusCode: 500,
        success: false,
      );
    }
  }
}

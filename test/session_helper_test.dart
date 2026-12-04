import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:medical_appointment_app/helpers/session_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';

String createFakeJwt(Map<String, dynamic> payload) {
  final headerBase64 = base64Url.encode(utf8.encode('{"alg":"HS256","typ":"JWT"}')).replaceAll('=', '');
  final payloadBase64 = base64Url.encode(utf8.encode(jsonEncode(payload))).replaceAll('=', '');
  return '$headerBase64.$payloadBase64.fake_signature';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SessionHepler Role & JWT Tests', () {
    test('decodeRoleFromToken giải mã claim "Role": "ADMIN" chính xác', () {
      final token = createFakeJwt({'Role': 'ADMIN', 'sub': '1'});
      final role = SessionHepler.decodeRoleFromToken(token);

      expect(role, 'ADMIN');
    });

    test('decodeRoleFromToken giải mã claim URI chuẩn Microsoft .NET của backend', () {
      final token = createFakeJwt({
        'http://schemas.microsoft.com/ws/2008/06/identity/claims/role': 'ADMIN',
        'sub': '1',
      });
      final role = SessionHepler.decodeRoleFromToken(token);

      expect(role, 'ADMIN');
    });

    test('decodeRoleFromToken giải mã claim "Role": "PATIENT" chính xác', () {
      final token = createFakeJwt({'Role': 'PATIENT', 'sub': '2'});
      final role = SessionHepler.decodeRoleFromToken(token);

      expect(role, 'PATIENT');
    });

    test('decodeRoleFromToken trả về null khi token hỏng hoặc không chứa claim role', () {
      expect(SessionHepler.decodeRoleFromToken('invalid_token_string'), isNull);

      expect(SessionHepler.decodeRoleFromToken(''), isNull);

      expect(SessionHepler.decodeRoleFromToken('header.invalid#base64.signature'), isNull);

      final tokenNoRole = createFakeJwt({'sub': '10', 'name': 'User'});
      expect(SessionHepler.decodeRoleFromToken(tokenNoRole), isNull);
    });

    test('saveToken lưu cả token và role; isAdmin() kiểm tra đúng vai trò', () async {
      final adminToken = createFakeJwt({'Role': 'ADMIN'});
      await SessionHepler.saveToken(adminToken);

      expect(await SessionHepler.getToken(), adminToken);
      expect(await SessionHepler.getRole(), 'ADMIN');
      expect(await SessionHepler.isAdmin(), isTrue);

      final patientToken = createFakeJwt({'Role': 'PATIENT'});
      await SessionHepler.saveToken(patientToken);

      expect(await SessionHepler.getRole(), 'PATIENT');
      expect(await SessionHepler.isAdmin(), isFalse);
    });

    test('clear() xóa sạch token, role và trạng thái đăng nhập', () async {
      final adminToken = createFakeJwt({'Role': 'ADMIN'});
      await SessionHepler.saveToken(adminToken);

      expect(await SessionHepler.isLoggedIn(), isTrue);
      expect(await SessionHepler.isAdmin(), isTrue);

      await SessionHepler.clear();

      expect(await SessionHepler.getToken(), isNull);
      expect(await SessionHepler.getRole(), isNull);
      expect(await SessionHepler.isLoggedIn(), isFalse);
      expect(await SessionHepler.isAdmin(), isFalse);
    });

    test('isAdmin() không tin user_role giả mạo và isLoggedIn() từ chối token hỏng', () async {
      SharedPreferences.setMockInitialValues({
        'user_role': 'ADMIN',
        'jwt_token': 'malformed_token',
      });

      expect(await SessionHepler.isAdmin(), isFalse);
      expect(await SessionHepler.isLoggedIn(), isFalse);
      expect(await SessionHepler.getToken(), isNull);
    });
  });
}

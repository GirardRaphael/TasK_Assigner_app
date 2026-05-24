import 'dart:convert';

import 'package:http/http.dart' as http;

import '../app_config.dart';

class AuthService {
  String? _idToken;

  String? get authorizationToken => _idToken;

  Future<void> signIn(String email, String password) async {
    final poolId = AppConfig.cognitoUserPoolId;
    final region = poolId.split('_').first; // e.g. "us-east-1"

    final response = await http.post(
      Uri.parse('https://cognito-idp.$region.amazonaws.com/'),
      headers: {
        'Content-Type': 'application/x-amz-json-1.1',
        'X-Amz-Target':
            'AWSCognitoIdentityProviderService.InitiateAuth',
      },
      body: jsonEncode({
        'AuthFlow': 'USER_PASSWORD_AUTH',
        'AuthParameters': {
          'USERNAME': email,
          'PASSWORD': password,
        },
        'ClientId': AppConfig.cognitoClientId,
      }),
    );

    final body = jsonDecode(response.body) as Map<String, dynamic>;

    if (response.statusCode != 200) {
      final type = body['__type'] as String? ?? 'AuthError';
      final message = body['message'] as String? ?? 'Échec de l\'authentification';
      throw Exception('$type: $message');
    }

    final authResult =
        body['AuthenticationResult'] as Map<String, dynamic>;
    _idToken = authResult['IdToken'] as String;
  }

  Future<void> signOut() async {
    _idToken = null;
  }
}

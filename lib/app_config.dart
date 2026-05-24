class AppConfig {
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://6qsf2fp0x1.execute-api.us-east-1.amazonaws.com/prod',
  );

  static const cognitoUserPoolId = String.fromEnvironment(
    'COGNITO_USER_POOL_ID',
    defaultValue: 'us-east-1_3mVb6QZrD',
  );

  static const cognitoClientId = String.fromEnvironment(
    'COGNITO_CLIENT_ID',
    defaultValue: 'qjcaedpuanrn6ku80h13d0ov1',
  );
}

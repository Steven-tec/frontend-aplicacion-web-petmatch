class AppConfig {
  // 🚀 CONFIGURACIÓN PARA PRODUCCIÓN - Backend en Render
  static const bool isDevelopment = false; // ✅ MODO PRODUCCIÓN ACTIVADO

  // URL base del backend
  static const String _developmentUrl =
      'http://localhost:3002'; // Para testing local
  static const String _productionUrl =
      'https://petmatch-backend-v2.onrender.com'; // ✅ Backend de Render

  static String get apiBaseUrl =>
      isDevelopment ? _developmentUrl : _productionUrl;

  // Endpoints específicos
  static String get authEndpoint => '$apiBaseUrl/api/auth';
  static String get chatEndpoint => '$apiBaseUrl/api/chat';
  static String get petEndpoint => '$apiBaseUrl/api/mascotas';
  static String get reportEndpoint => '$apiBaseUrl/api/reports';
  static String get notificationEndpoint => '$apiBaseUrl/api/notifications';

  // Configuraciones adicionales
  static const String appVersion = '1.0.0';
  static const String appName = 'PetMatch';

  // 🎯 IMAGEN POR DEFECTO PARA PERFILES
  static String get defaultProfileImageUrl =>
      '$apiBaseUrl/assets/images/logo.jpg';
  static const String localDefaultImage = 'assets/images/logo.jpg';

  // Configuraciones de Firebase
  static const String firebaseProjectId = 'pet-match-8132c';

  // Debug info
  static void printConfig() {
    print('🔧 Configuración de la App:');
    print('   Modo: ${isDevelopment ? 'DESARROLLO' : 'PRODUCCIÓN'}');
    print('   API URL: $apiBaseUrl');
    print('   Versión: $appVersion');
  }
}

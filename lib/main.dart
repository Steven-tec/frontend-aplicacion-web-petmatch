import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'auth_provider.dart';
import 'inactivity_wrapper.dart';
import 'login_page.dart';
import 'register_page.dart';
import 'home_page.dart';
import 'pet_register.dart';
import 'profile_page.dart';
import 'edit_profile_page.dart'; // Nueva importación
import 'my_pets_page.dart'; // Importa la página de mis mascotas
import 'recover_password_page.dart'; // Importa la página de recuperación
import 'verification_code_page.dart'; // Importa la página de verificación
import 'reset_password_page.dart'; // Importa la página de reset
import 'seguridad_pag.dart';
import 'help_page.dart'; // Importa la página de ayuda
import 'promo_page.dart'; // <-- Agrega esta línea
import 'statistics_page.dart'; // Panel de estadísticas
import 'chat_list_page.dart'; // Importa la página de lista de chats
import 'chat_page.dart'; // Importa la página de chat
import 'search_user_page.dart'; // Importa la página de búsqueda de usuarios
import 'edit_pet_page.dart'; // Importa la página de edición de mascotas
import 'report_user_page.dart'; // Importa la página de reportes
import 'admin_panel.dart'; // Importa el panel de administración

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final authProvider = AuthProvider();
  await authProvider.loadUserData(); // Cargar datos guardados

  runApp(
    ChangeNotifierProvider.value(value: authProvider, child: const MyApp()),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return InactivityWrapper(
      child: MaterialApp(
        title: 'Pet Match',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        ),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('es', ''), // Español
          Locale('en', ''), // Inglés (opcional)
        ],
        initialRoute: '/home',
        onGenerateRoute: (settings) {
          if (settings.name == '/home') {
            return MaterialPageRoute(builder: (_) => const HomePage());
          } else if (settings.name == '/login') {
            return MaterialPageRoute(builder: (_) => const LoginPage());
          } else if (settings.name == '/register') {
            return MaterialPageRoute(builder: (_) => const RegisterPage());
          } else if (settings.name == '/pet_register') {
            return MaterialPageRoute(builder: (_) => const PetRegisterPage());
          }
          if (settings.name == '/my_pets') {
            return MaterialPageRoute(builder: (_) => const MyPetsPage());
          }
          if (settings.name == '/perfil') {
            return MaterialPageRoute(builder: (_) => const ProfilePage());
          }
          if (settings.name == '/edit_profile') {
            return MaterialPageRoute(builder: (_) => const EditProfilePage());
          }
          if (settings.name == '/recover_password') {
            return MaterialPageRoute(builder: (_) => RecoverPasswordPage());
          }
          if (settings.name == '/verification_code') {
            final args = settings.arguments as Map<String, dynamic>?;
            final email = args?['email'] ?? '';
            return MaterialPageRoute(
              builder: (_) => VerificationCodePage(email: email),
            );
          }
          if (settings.name == '/reset_password') {
            final args = settings.arguments as Map<String, dynamic>?;
            final email = args?['email'] ?? '';
            return MaterialPageRoute(
              builder: (_) => ResetPasswordPage(email: email),
            );
          }
          if (settings.name == '/seguridad') {
            return MaterialPageRoute(builder: (_) => SeguridadPag());
          }
          if (settings.name == '/help') {
            return MaterialPageRoute(builder: (_) => const HelpPage());
          }
          if (settings.name == '/promo') {
            // <-- Agrega esta condición
            return MaterialPageRoute(builder: (_) => const PromoPage());
          }
          if (settings.name == '/profile') {
            return MaterialPageRoute(builder: (_) => const ProfilePage());
          }
          if (settings.name == '/statistics') {
            return MaterialPageRoute(builder: (_) => const StatisticsPage());
          }
          if (settings.name == '/chat_list') {
            return MaterialPageRoute(builder: (_) => const ChatListPage());
          }
          if (settings.name == '/chat') {
            // Super robusto: manejar tanto entero directo como mapa de argumentos
            int userId = 0;
            String? userName;
            int? chatId;

            if (settings.arguments is int) {
              // Compatibilidad con código antiguo que pasa solo el userId
              userId = settings.arguments as int;
              userName = null;
              chatId = null;
              print(
                '📱 ADVERTENCIA: Navegando a chat con formato antiguo (solo userId): $userId',
              );
            } else if (settings.arguments is Map<String, dynamic>) {
              final args = settings.arguments as Map<String, dynamic>;

              // Manejar userId que puede ser int o String
              if (args['userId'] is int) {
                userId = args['userId'];
              } else if (args['userId'] is String) {
                userId = int.tryParse(args['userId']) ?? 0;
              }

              userName = args['userName']?.toString();

              // Manejar chatId que puede ser int o String o null
              if (args['chatId'] is int) {
                chatId = args['chatId'];
              } else if (args['chatId'] is String) {
                chatId = int.tryParse(args['chatId']);
              }
            } else {
              print(
                '📱 ERROR: Formato de argumentos inválido para /chat: ${settings.arguments}',
              );
            }

            print(
              '📱 Navegando a chat con userId: $userId, userName: $userName, chatId: $chatId',
            );

            return MaterialPageRoute(
              builder: (_) =>
                  ChatPage(userId: userId, userName: userName, chatId: chatId),
            );
          }
          if (settings.name == '/search_user') {
            return MaterialPageRoute(builder: (_) => const SearchUserPage());
          }
          if (settings.name == '/edit_pet') {
            final args = settings.arguments as Map<String, dynamic>?;
            final pet = args?['pet'] ?? {};
            return MaterialPageRoute(builder: (_) => EditPetPage(pet: pet));
          }
          if (settings.name == '/report_user') {
            final args = settings.arguments as Map<String, dynamic>?;
            final reportedUserId = args?['reportedUserId'] ?? 0;
            final reportedUserName = args?['reportedUserName'] ?? '';
            final reportedPetId = args?['reportedPetId'];
            final reportedPetName = args?['reportedPetName'];
            return MaterialPageRoute(
              builder: (_) => ReportUserPage(
                reportedUserId: reportedUserId,
                reportedUserName: reportedUserName,
                reportedPetId: reportedPetId,
                reportedPetName: reportedPetName,
              ),
            );
          }
          if (settings.name == '/admin_panel') {
            return MaterialPageRoute(builder: (_) => const AdminPanel());
          }
          if (settings.name == '/crud_new') {
            return MaterialPageRoute(builder: (_) => const AdminPanel());
          }
          if (settings.name == '/crud') {
            return MaterialPageRoute(builder: (_) => const AdminPanel());
          }
          // Ruta no encontrada
          return MaterialPageRoute(
            builder: (_) =>
                const Scaffold(body: Center(child: Text('Ruta no encontrada'))),
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'auth_provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert' as json;
import 'dart:async';
import 'config.dart';

class CommonNavBar extends StatelessWidget {
  final String currentPage;
  final VoidCallback? onNotificationTap;

  const CommonNavBar({
    Key? key,
    required this.currentPage,
    this.onNotificationTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final isLoggedIn = authProvider.isLoggedIn;
    final fotoPerfilUrl = authProvider.fotoPerfilUrl;

    // Detectar breakpoints responsive
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;
    final isTablet = screenWidth >= 768 && screenWidth < 1024;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFB200D6), Color(0xFF800080)],
        ),
      ),
      child: SafeArea(
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 12 : 16,
            vertical: isMobile ? 8 : 12,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Logo responsive
              _buildLogo(context, isMobile, isTablet),

              // Navegación desktop
              if (!isMobile) ...[
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildNavigationButton(
                        'Inicio',
                        Icons.home_outlined,
                        isActive: currentPage == 'home',
                        onTap: () => _navigateToPage(context, 'home'),
                      ),
                      const SizedBox(width: 8),
                      _buildNavigationButton(
                        'Ayuda',
                        Icons.help_outline,
                        isActive: currentPage == 'help',
                        onTap: () => _navigateToPage(context, 'help'),
                      ),
                      const SizedBox(width: 8),
                      _buildNavigationButton(
                        'Seguridad',
                        Icons.security_outlined,
                        isActive: currentPage == 'security',
                        onTap: () => _navigateToPage(context, 'security'),
                      ),
                      const SizedBox(width: 8),
                      _buildNavigationButton(
                        'Promo',
                        Icons.star_outline,
                        isActive: currentPage == 'promo',
                        onTap: () => _navigateToPage(context, 'promo'),
                      ),
                    ],
                  ),
                ),
              ],

              // Menú móvil o perfil/auth
              if (isMobile)
                _buildMobileMenuButton(context)
              else if (isLoggedIn)
                _buildUserProfile(context, fotoPerfilUrl)
              else
                _buildAuthButtons(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogo(BuildContext context, bool isMobile, bool isTablet) {
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(isMobile ? 6 : 8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.15),
            borderRadius: BorderRadius.circular(isMobile ? 8 : 12),
          ),
          child: Icon(
            Icons.pets,
            color: Colors.white,
            size: isMobile ? 20 : 28,
          ),
        ),
        SizedBox(width: isMobile ? 8 : 12),
        if (!isMobile || MediaQuery.of(context).size.width > 400)
          Text(
            'PetMatch',
            style: TextStyle(
              color: Colors.white,
              fontSize: isMobile ? 18 : 24,
              fontWeight: FontWeight.bold,
              letterSpacing: isMobile ? 0.8 : 1.2,
            ),
          ),
      ],
    );
  }

  Widget _buildMobileMenuButton(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final isLoggedIn = authProvider.isLoggedIn;

    return PopupMenuButton<String>(
      icon: const Icon(Icons.menu, color: Colors.white),
      offset: const Offset(0, 40),
      color: const Color(0xFF424242),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      itemBuilder: (context) {
        List<PopupMenuEntry<String>> items = [
          // Navegación principal
          const PopupMenuItem(
            value: 'home',
            child: ListTile(
              leading: Icon(Icons.home_outlined, color: Colors.white),
              title: Text('Inicio', style: TextStyle(color: Colors.white)),
              dense: true,
            ),
          ),
          const PopupMenuItem(
            value: 'help',
            child: ListTile(
              leading: Icon(Icons.help_outline, color: Colors.white),
              title: Text('Ayuda', style: TextStyle(color: Colors.white)),
              dense: true,
            ),
          ),
          const PopupMenuItem(
            value: 'security',
            child: ListTile(
              leading: Icon(Icons.security_outlined, color: Colors.white),
              title: Text('Seguridad', style: TextStyle(color: Colors.white)),
              dense: true,
            ),
          ),
          const PopupMenuItem(
            value: 'promo',
            child: ListTile(
              leading: Icon(Icons.star_outline, color: Colors.white),
              title: Text('Promo', style: TextStyle(color: Colors.white)),
              dense: true,
            ),
          ),
        ];

        // Opciones de usuario autenticado
        if (isLoggedIn) {
          items.addAll([
            PopupMenuItem(
              enabled: false,
              child: Container(height: 1, color: Colors.grey.shade600),
            ),
            const PopupMenuItem(
              value: 'profile',
              child: ListTile(
                leading: Icon(Icons.person, color: Colors.blue),
                title: Text('Mi Perfil', style: TextStyle(color: Colors.white)),
                dense: true,
              ),
            ),
            const PopupMenuItem(
              value: 'chat',
              child: ListTile(
                leading: Icon(Icons.message, color: Colors.green),
                title: Text('Mensajes', style: TextStyle(color: Colors.white)),
                dense: true,
              ),
            ),
          ]);

          // Opciones de admin
          if (authProvider.esAdmin || authProvider.esModerador) {
            items.addAll([
              PopupMenuItem(
                enabled: false,
                child: Container(height: 1, color: Colors.grey.shade600),
              ),
              const PopupMenuItem(
                value: 'crud',
                child: ListTile(
                  leading: Icon(
                    Icons.admin_panel_settings,
                    color: Colors.orange,
                  ),
                  title: Text(
                    'Panel Admin',
                    style: TextStyle(color: Colors.white),
                  ),
                  dense: true,
                ),
              ),
            ]);
          }

          items.addAll([
            PopupMenuItem(
              enabled: false,
              child: Container(height: 1, color: Colors.grey.shade600),
            ),
            const PopupMenuItem(
              value: 'logout',
              child: ListTile(
                leading: Icon(Icons.logout, color: Colors.red),
                title: Text(
                  'Cerrar Sesión',
                  style: TextStyle(color: Colors.white),
                ),
                dense: true,
              ),
            ),
          ]);
        } else {
          // Opciones para usuarios no autenticados
          items.addAll([
            PopupMenuItem(
              enabled: false,
              child: Container(height: 1, color: Colors.grey.shade600),
            ),
            const PopupMenuItem(
              value: 'login',
              child: ListTile(
                leading: Icon(Icons.login, color: Colors.blue),
                title: Text(
                  'Iniciar Sesión',
                  style: TextStyle(color: Colors.white),
                ),
                dense: true,
              ),
            ),
            const PopupMenuItem(
              value: 'register',
              child: ListTile(
                leading: Icon(Icons.person_add, color: Colors.green),
                title: Text(
                  'Registrarse',
                  style: TextStyle(color: Colors.white),
                ),
                dense: true,
              ),
            ),
          ]);
        }

        return items;
      },
      onSelected: (value) {
        switch (value) {
          case 'home':
          case 'help':
          case 'security':
          case 'promo':
          case 'profile':
          case 'chat':
          case 'crud':
            _navigateToPage(context, value);
            break;
          case 'login':
            Navigator.pushNamed(context, '/login');
            break;
          case 'register':
            Navigator.pushNamed(context, '/register');
            break;
          case 'logout':
            _logout(context);
            break;
        }
      },
    );
  }

  Widget _buildUserProfile(BuildContext context, String? fotoPerfilUrl) {
    final authProvider = Provider.of<AuthProvider>(context);

    return PopupMenuButton<int>(
      offset: const Offset(0, 56),
      color: const Color(0xFF424242),
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.grey.shade600, width: 0.5),
      ),
      itemBuilder: (context) {
        List<PopupMenuEntry<int>> menuItems = [
          PopupMenuItem<int>(
            enabled: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundImage:
                      (fotoPerfilUrl != null && fotoPerfilUrl.isNotEmpty)
                      ? NetworkImage(fotoPerfilUrl)
                      : const AssetImage('assets/images/logo.jpg')
                            as ImageProvider,
                ),
                const SizedBox(height: 12),
                Text(
                  authProvider.nombre ?? 'Usuario',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  authProvider.correo ?? 'usuario@petmatch.com',
                  style: TextStyle(color: Colors.grey.shade300, fontSize: 14),
                ),
                const SizedBox(height: 16),
                Container(height: 1, color: Colors.grey.shade600),
              ],
            ),
          ),
          const PopupMenuItem<int>(
            value: 1,
            child: Row(
              children: [
                Icon(Icons.person, color: Colors.blue, size: 20),
                SizedBox(width: 12),
                Text('Mi Perfil', style: TextStyle(color: Colors.white)),
              ],
            ),
          ),
          const PopupMenuItem<int>(
            value: 7,
            child: Row(
              children: [
                Icon(Icons.message, color: Colors.green, size: 20),
                SizedBox(width: 12),
                Text('Mensajes', style: TextStyle(color: Colors.white)),
              ],
            ),
          ),
        ];

        // Opciones de admin
        bool isAdmin = authProvider.esAdmin || authProvider.esModerador;
        if (isAdmin) {
          menuItems.addAll([
            PopupMenuItem<int>(
              enabled: false,
              child: Container(height: 1, color: Colors.grey.shade600),
            ),
            const PopupMenuItem<int>(
              value: 2,
              child: Row(
                children: [
                  Icon(
                    Icons.admin_panel_settings,
                    color: Colors.orange,
                    size: 20,
                  ),
                  SizedBox(width: 12),
                  Text(
                    'Panel de Moderación',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ]);
        }

        menuItems.addAll([
          PopupMenuItem<int>(
            enabled: false,
            child: Container(height: 1, color: Colors.grey.shade600),
          ),
          const PopupMenuItem<int>(
            value: 4,
            child: Row(
              children: [
                Icon(Icons.settings, color: Colors.blue, size: 20),
                SizedBox(width: 12),
                Text('Cuenta', style: TextStyle(color: Colors.white)),
              ],
            ),
          ),
          const PopupMenuItem<int>(
            value: 5,
            child: Row(
              children: [
                Icon(Icons.support, color: Colors.green, size: 20),
                SizedBox(width: 12),
                Text('Reportes y Ayuda', style: TextStyle(color: Colors.white)),
              ],
            ),
          ),
          PopupMenuItem<int>(
            enabled: false,
            child: Container(height: 1, color: Colors.grey.shade600),
          ),
          const PopupMenuItem<int>(
            value: 6,
            child: Row(
              children: [
                Icon(Icons.logout, color: Colors.red, size: 20),
                SizedBox(width: 12),
                Text('Cerrar Sesión', style: TextStyle(color: Colors.white)),
              ],
            ),
          ),
        ]);

        return menuItems;
      },
      onSelected: (value) {
        switch (value) {
          case 1:
            _navigateToPage(context, 'profile');
            break;
          case 7:
            _navigateToPage(context, 'chat');
            break;
          case 2:
            _navigateToPage(context, 'crud');
            break;
          case 4:
            _showAccountManagement(context);
            break;
          case 5:
            _showReportsAndHelp(context);
            break;
          case 6:
            _logout(context);
            break;
        }
      },
      child: CircleAvatar(
        radius: 30,
        backgroundImage: (fotoPerfilUrl != null && fotoPerfilUrl.isNotEmpty)
            ? NetworkImage(fotoPerfilUrl)
            : const AssetImage('assets/images/logo.jpg') as ImageProvider,
      ),
    );
  }

  Widget _buildAuthButtons(BuildContext context) {
    return Row(
      children: [
        TextButton(
          onPressed: () => Navigator.pushNamed(context, '/login'),
          child: const Text(
            'Iniciar Sesión',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
          ),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          onPressed: () => Navigator.pushNamed(context, '/register'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.white,
            foregroundColor: const Color(0xFF800080),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          child: const Text('Registrarse'),
        ),
      ],
    );
  }

  Widget _buildNavigationButton(
    String text,
    IconData icon, {
    bool isActive = false,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? Colors.white.withOpacity(0.2) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: isActive
              ? Border.all(color: Colors.white.withOpacity(0.3), width: 1)
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(
              text,
              style: TextStyle(
                color: Colors.white,
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToPage(BuildContext context, String page) {
    if (currentPage == page) return;

    String routeName;
    switch (page) {
      case 'home':
        routeName = '/home';
        break;
      case 'help':
        routeName = '/help';
        break;
      case 'security':
        routeName = '/seguridad';
        break;
      case 'promo':
        routeName = '/promo';
        break;
      case 'profile':
        routeName = '/profile';
        break;
      case 'chat':
        routeName = '/chat_list';
        break;
      case 'crud':
        routeName = '/crud';
        break;
      default:
        routeName = '/home';
    }

    try {
      Navigator.pushReplacementNamed(context, routeName);
    } catch (e) {
      Navigator.pushReplacementNamed(context, '/home');
    }
  }

  void _logout(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF2D2D2D),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: const Text(
            '¿Cerrar sesión?',
            style: TextStyle(color: Colors.white),
          ),
          content: const Text(
            '¿Estás seguro de que quieres cerrar sesión?',
            style: TextStyle(color: Colors.grey),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Cancelar',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Provider.of<AuthProvider>(context, listen: false).logout();
                Navigator.of(context).pop();
                Navigator.pushReplacementNamed(context, '/home');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB200D6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: const Text(
                'Cerrar sesión',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showAccountManagement(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF2D2D2D),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: const Text(
            'Configuración de Cuenta',
            style: TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.security, color: Colors.orange),
                title: const Text(
                  'Recuperación de Contraseña',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  Navigator.pushNamed(context, '/recover_password');
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_forever, color: Colors.red),
                title: const Text(
                  'Eliminar Cuenta',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  _showDeleteAccountConfirmation(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showReportsAndHelp(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF2D2D2D),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: const Text(
            'Ayuda y Reportes',
            style: TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.help_outline, color: Colors.blue),
                title: const Text(
                  'Centro de Ayuda',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  _navigateToPage(context, 'help');
                },
              ),
              ListTile(
                leading: const Icon(Icons.report_problem, color: Colors.orange),
                title: const Text(
                  'Reportar Problema',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  _showReportProblemDialog(context);
                },
              ),
              ListTile(
                leading: const Icon(Icons.contact_support, color: Colors.green),
                title: const Text(
                  'Contactar Soporte',
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  _showSupportContactDialog(context);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showDeleteAccountConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF2A2A2A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange),
              SizedBox(width: 8),
              Text('¿Eliminar cuenta?', style: TextStyle(color: Colors.white)),
            ],
          ),
          content: const Text(
            'Esta acción eliminará permanentemente tu cuenta y todos tus datos. Esta acción no se puede deshacer.',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'Cancelar',
                style: TextStyle(color: Colors.grey),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(context).pop();
                await _deleteAccount(context);
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text(
                'Eliminar',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteAccount(BuildContext context) async {
    bool isLoadingDialogOpen = false;

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final userId = authProvider.id;

      if (userId == null) {
        if (context.mounted) {
          _showErrorDialog(
            context,
            'Error',
            'No se pudo identificar al usuario',
          );
        }
        return;
      }

      // Mostrar indicador de carga
      if (context.mounted) {
        isLoadingDialogOpen = true;
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext context) {
            return const AlertDialog(
              backgroundColor: Color(0xFF2A2A2A),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Colors.red),
                  SizedBox(height: 16),
                  Text(
                    'Eliminando cuenta...\nEsto puede tomar unos momentos.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            );
          },
        );
      }

      // Llamar al endpoint de eliminación
      final response = await http.delete(
        Uri.parse('${AppConfig.apiBaseUrl}/api/account/delete-account/$userId'),
        headers: authProvider.headers,
      );

      // Cerrar el diálogo de carga de forma segura
      if (isLoadingDialogOpen && context.mounted) {
        try {
          Navigator.of(context).pop();
          isLoadingDialogOpen = false;
        } catch (_) {
          // Si hay error cerrando el diálogo, continuar
        }
      }

      if (response.statusCode == 200) {
        final data = json.jsonDecode(response.body);

        if (data['success'] == true) {
          // Limpiar datos locales
          authProvider.logout();

          // Mostrar mensaje de éxito y redirigir
          if (context.mounted) {
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (BuildContext context) {
                return AlertDialog(
                  backgroundColor: const Color(0xFF2A2A2A),
                  title: const Row(
                    children: [
                      Icon(Icons.check_circle, color: Colors.green, size: 28),
                      SizedBox(width: 12),
                      Text(
                        '✅ Cuenta eliminada con éxito',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  content: const Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Su cuenta ha sido eliminada completamente con éxito.',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        '• Todos sus datos han sido borrados\n• La eliminación es permanente e irreversible',
                        style: TextStyle(color: Colors.white60, fontSize: 14),
                      ),
                    ],
                  ),
                  actions: [
                    ElevatedButton(
                      onPressed: () {
                        if (context.mounted) {
                          Navigator.of(context).pop();
                          Navigator.of(
                            context,
                          ).pushNamedAndRemoveUntil('/home', (route) => false);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                      ),
                      child: const Text(
                        'Ir al Inicio',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                );
              },
            );

            // Auto-redirigir después de 5 segundos
            Timer(Duration(seconds: 5), () {
              if (context.mounted) {
                Navigator.of(context).pop();
                Navigator.of(
                  context,
                ).pushNamedAndRemoveUntil('/home', (route) => false);
              }
            });
          }
        } else {
          if (context.mounted) {
            _showErrorDialog(
              context,
              'Error',
              data['message'] ?? 'Error desconocido',
            );
          }
        }
      } else {
        final errorData = json.jsonDecode(response.body);
        if (context.mounted) {
          _showErrorDialog(
            context,
            'Error',
            errorData['message'] ?? 'Error al eliminar la cuenta',
          );
        }
      }
    } catch (e) {
      // Cerrar el diálogo de carga si está abierto
      if (isLoadingDialogOpen && context.mounted) {
        try {
          Navigator.of(context).pop();
        } catch (_) {}
      }

      if (context.mounted) {
        _showErrorDialog(context, 'Error', 'Error de conexión: $e');
      }
    }
  }

  void _showErrorDialog(BuildContext context, String title, String message) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF2A2A2A),
          title: Row(
            children: [
              const Icon(Icons.error, color: Colors.red),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(color: Colors.white)),
            ],
          ),
          content: Text(message, style: const TextStyle(color: Colors.white70)),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB200D6),
              ),
              child: const Text('OK', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  // Función para mostrar el diálogo de reportar problema
  void _showReportProblemDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF2D2D2D),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Row(
            children: [
              const Icon(Icons.report_problem, color: Colors.orange),
              const SizedBox(width: 8),
              const Text(
                'Reportar Problema',
                style: TextStyle(color: Colors.white, fontSize: 20),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Para reportar un problema, por favor envíanos un correo con los detalles:',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.email,
                            color: Colors.orange,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Correo de Reportes:',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'reportes@petmatch.com',
                        style: TextStyle(
                          color: Colors.orange,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Incluye en tu mensaje:',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        '• Descripción detallada del problema\n• Pasos para reproducir el error\n• Capturas de pantalla (si es posible)\n• Tu información de usuario',
                        style: TextStyle(color: Colors.white70, height: 1.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              child: const Text(
                'Entendido',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }

  // Función para mostrar el diálogo de contactar soporte
  void _showSupportContactDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF2D2D2D),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          title: Row(
            children: [
              const Icon(Icons.contact_support, color: Colors.green),
              const SizedBox(width: 8),
              const Text(
                'Contactar Soporte',
                style: TextStyle(color: Colors.white, fontSize: 20),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Ponte en contacto con nuestro equipo de soporte:',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
                const SizedBox(height: 16),
                // Correo de soporte
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.email,
                            color: Colors.green,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Correo de Soporte:',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'soporte@petmatch.com',
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // WhatsApp
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.phone,
                            color: Colors.green,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'WhatsApp Soporte:',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '+1 (555) 123-PETS',
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Horario: Lun-Vie 9:00-18:00',
                        style: TextStyle(color: Colors.white60, fontSize: 14),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  '💡 Tip: Para una respuesta más rápida, incluye tu ID de usuario y describe claramente tu consulta.',
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 14,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              child: const Text(
                'Perfecto',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );
  }
}

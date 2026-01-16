import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:provider/provider.dart';
import 'auth_provider.dart';
import 'config.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _correoController = TextEditingController();
  final TextEditingController _contrasenaController = TextEditingController();
  bool loading = false;
  String mensaje = '';
  bool _obscurePassword = true;

  Future<void> handleLogin() async {
    setState(() {
      mensaje = '';
      loading = true;
    });

    if (!_formKey.currentState!.validate()) {
      setState(() {
        mensaje = '❌ Faltan campos por llenar';
        loading = false;
      });
      return;
    }

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.authEndpoint}/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'correo': _correoController.text.trim(),
          'contraseña': _contrasenaController.text,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        final user = data['user'];
        final token = data['token']; // Obtener el token

        // Parsear información de rol
        UserRole? userRole;
        if (user['rol'] != null) {
          userRole = UserRole.fromJson(user['rol']);
        }

        // DEBUG: Verificar qué foto está devolviendo el servidor
        print('🔍 DEBUG login: Datos del usuario desde servidor:');
        print('   - id: ${user['id']}');
        print('   - nombres: ${user['nombres']}');
        print('   - foto_perfil_url: "${user['foto_perfil_url']}"');
        print('   - foto final a usar: "${user['foto_perfil_url'] ?? ''}"');

        Provider.of<AuthProvider>(context, listen: false).login(
          id: user['id'],
          nombres: user['nombres'] ?? 'Usuario',
          apellidos: user['apellidos'] ?? '',
          correo: user['correo'] ?? _correoController.text,
          genero: user['genero'] ?? '',
          ubicacion: user['ubicacion'] ?? '',
          edad: user['edad'],
          fechaNacimiento:
              DateTime.tryParse(user['fecha_nacimiento'] ?? '') ??
              DateTime(2000, 1, 1),
          fotoPerfilUrl: user['foto_perfil_url'] ?? '',
          latitud: user['latitud']?.toDouble(),
          longitud: user['longitud']?.toDouble(),
          rol: userRole,
          token: token, // Pasar el token
        );
        Navigator.pushReplacementNamed(context, '/home');
      } else {
        setState(() {
          mensaje = data['message'] ?? '❌ Error al iniciar sesión';
        });
      }
    } catch (e) {
      setState(() {
        mensaje = '❌ No se pudo conectar al servidor';
      });
    } finally {
      setState(() {
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWideScreen = constraints.maxWidth > 900;

          if (isWideScreen) {
            // Diseño horizontal para pantallas anchas
            return Row(
              children: [
                // Lado izquierdo - Imagen del gato
                Expanded(
                  flex: 3,
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Color(0xFFB388D6),
                      image: DecorationImage(
                        image: AssetImage('assets/images/cat-1274094_1280.jpg'),
                        fit: BoxFit.cover,
                      ),
                    ),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            Colors.transparent,
                            const Color(0xFFB388D6).withOpacity(0.3),
                          ],
                        ),
                      ),
                      child: Stack(
                        children: [
                          // Texto cerca de la pata del gato "apuntando" al login
                          Positioned(
                            top: 280,
                            right: 40,
                            child: const Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.pets,
                                  size: 40,
                                  color: Colors.white,
                                  shadows: [
                                    Shadow(
                                      blurRadius: 20,
                                      color: Colors.black,
                                      offset: Offset(2, 2),
                                    ),
                                    Shadow(
                                      blurRadius: 10,
                                      color: Colors.black,
                                      offset: Offset(1, 1),
                                    ),
                                  ],
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Encuentra tu\ncompañero perfecto',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    shadows: [
                                      Shadow(
                                        blurRadius: 20,
                                        color: Colors.black,
                                        offset: Offset(2, 2),
                                      ),
                                      Shadow(
                                        blurRadius: 10,
                                        color: Colors.black,
                                        offset: Offset(1, 1),
                                      ),
                                      Shadow(
                                        blurRadius: 5,
                                        color: Colors.black,
                                        offset: Offset(0, 0),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Lado derecho - Formulario de login
                Expanded(
                  flex: 2,
                  child: Container(
                    color: const Color(0xFFB388D6),
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(40),
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 400),
                          padding: const EdgeInsets.symmetric(
                            vertical: 40,
                            horizontal: 32,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.95),
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.15),
                                blurRadius: 20,
                                offset: const Offset(-5, 5),
                              ),
                            ],
                          ),
                          child: _buildLoginForm(),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          } else {
            // Diseño vertical para móviles/tablets (diseño original)
            return Stack(
              children: [
                // Fondo lila
                Container(color: const Color(0xFFB388D6)),
                // Imagen del gato
                Container(
                  decoration: const BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage('assets/images/cat-1274094_1280.jpg'),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                // Contenido centrado
                Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 400),
                      padding: const EdgeInsets.symmetric(
                        vertical: 36,
                        horizontal: 28,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.95),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.12),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: _buildLoginForm(),
                    ),
                  ),
                ),
              ],
            );
          }
        },
      ),
    );
  }

  Widget _buildLoginForm() {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icono circular con huella
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFB266FF),
              boxShadow: [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            padding: const EdgeInsets.all(18),
            child: const Icon(Icons.pets, size: 40, color: Colors.white),
          ),
          const SizedBox(height: 18),
          const Text(
            'Pet Match',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Color(0xFF800080),
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 28),
          TextFormField(
            controller: _correoController,
            decoration: InputDecoration(
              labelText: 'Correo',
              labelStyle: const TextStyle(color: Color(0xFF800080)),
              filled: true,
              fillColor: const Color(0xFFF9F9F9),
              prefixIcon: const Icon(Icons.email, color: Color(0xFFB266FF)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: Color(0xFF800080),
                  width: 2,
                ),
              ),
            ),
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(color: Color(0xFF800080)),
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Campo requerido';
              }
              if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(v)) {
                return 'Correo inválido';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _contrasenaController,
            decoration: InputDecoration(
              labelText: 'Contraseña',
              labelStyle: const TextStyle(color: Color(0xFF800080)),
              filled: true,
              fillColor: const Color(0xFFF9F9F9),
              prefixIcon: const Icon(Icons.lock, color: Color(0xFFB266FF)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: Color(0xFF800080),
                  width: 2,
                ),
              ),
              suffixIcon: Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: IconButton(
                  icon: Icon(
                    _obscurePassword ? Icons.visibility_off : Icons.visibility,
                    color: const Color(0xFFB266FF),
                  ),
                  onPressed: () {
                    setState(() {
                      _obscurePassword = !_obscurePassword;
                    });
                  },
                ),
              ),
            ),
            obscureText: _obscurePassword,
            style: const TextStyle(color: Color(0xFF800080)),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Campo requerido' : null,
          ),
          const SizedBox(height: 24),
          if (mensaje.isNotEmpty) ...[
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              child: Padding(
                key: ValueKey(mensaje),
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  mensaje,
                  style: const TextStyle(
                    color: Colors.purple,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: loading ? null : handleLogin,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF800080),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 4,
              ),
              child: loading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text(
                      'Login',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () {
                Navigator.pushNamed(context, '/register');
              },
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF800080),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              child: const Text('Registrarse'),
            ),
          ),
          const SizedBox(height: 8),
          // Botón para recuperar contraseña
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFB266FF), width: 1.5),
            ),
            child: TextButton.icon(
              onPressed: () {
                Navigator.pushNamed(context, '/recover_password');
              },
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFB266FF),
                padding: const EdgeInsets.symmetric(vertical: 12),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              icon: const Icon(
                Icons.lock_reset,
                size: 20,
                color: Color(0xFFB266FF),
              ),
              label: const Text('¿Olvidaste tu contraseña?'),
            ),
          ),
        ],
      ),
    );
  }
}

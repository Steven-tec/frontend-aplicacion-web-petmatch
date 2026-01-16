import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'config.dart';
import 'verify_code_page.dart';

class RecoverPasswordPage extends StatefulWidget {
  @override
  _RecoverPasswordPageState createState() => _RecoverPasswordPageState();
}

class _RecoverPasswordPageState extends State<RecoverPasswordPage>
    with TickerProviderStateMixin {
  final TextEditingController _emailController = TextEditingController();
  String? _errorText;
  String _message = '';
  bool _loading = false;
  bool _showMessage = false;
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: Duration(milliseconds: 800),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );
    _slideAnimation = Tween<Offset>(begin: Offset(0.0, 0.3), end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _slideController, curve: Curves.easeOutBack),
        );

    // Iniciar animaciones
    _fadeController.forward();
    Future.delayed(Duration(milliseconds: 200), () {
      _slideController.forward();
    });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _sendRecoveryCode() async {
    // Validar que el campo no esté vacío
    if (_emailController.text.trim().isEmpty) {
      setState(() {
        _errorText = 'Por favor, ingresa tu email';
      });
      return;
    }

    // Validar formato de email básico
    if (!RegExp(
      r'^[^@]+@[^@]+\.[^@]+',
    ).hasMatch(_emailController.text.trim())) {
      setState(() {
        _errorText = 'Por favor, ingresa un email válido';
      });
      return;
    }

    setState(() {
      _loading = true;
      _errorText = null;
      _showMessage = false;
    });

    try {
      print('📤 ========================================');
      print('📤 ENVIANDO SOLICITUD DE RECUPERACIÓN');
      print('📤 ========================================');
      print('📧 Email: ${_emailController.text.trim()}');
      print('🌐 Endpoint: ${AppConfig.authEndpoint}/forgot-password');
      print('⏱️ Timeout: 30 segundos');
      print('📤 ========================================');

      // Hacer la petición al backend usando Config
      final response = await http
          .post(
            Uri.parse('${AppConfig.authEndpoint}/forgot-password'),
            headers: {'Content-Type': 'application/json'},
            body: json.encode({'correo': _emailController.text.trim()}),
          )
          .timeout(
            Duration(seconds: 30),
            onTimeout: () {
              print('❌ TIMEOUT: La solicitud tardó más de 30 segundos');
              throw Exception('TIMEOUT: La solicitud tardó más de 30 segundos');
            },
          );

      print('📥 ========================================');
      print('📥 RESPUESTA RECIBIDA');
      print('📥 ========================================');
      print('📥 Status Code: ${response.statusCode}');
      print('📥 Headers: ${response.headers}');
      print('📥 Body: ${response.body}');
      print('📥 ========================================');

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        print('✅ Respuesta decodificada: $responseData');

        // Verificar si el correo se envió correctamente
        if (responseData['success'] == true) {
          print('✅ ========================================');
          print('✅ CÓDIGO ENVIADO EXITOSAMENTE');
          print('✅ ========================================');
          // Éxito - navegar a la página de verificación de código
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) =>
                  VerifyCodePage(email: _emailController.text.trim()),
            ),
          );
        } else {
          // La respuesta fue 200 pero success es false
          print('⚠️ ========================================');
          print('⚠️ Success es false en respuesta 200');
          print('⚠️ ========================================');
          print('⚠️ Mensaje: ${responseData['message']}');
          print('⚠️ Error: ${responseData['error']}');
          print('⚠️ Detalles: ${responseData['details']}');
          print('⚠️ ========================================');

          setState(() {
            _errorText = responseData['message'] ?? 'Error al enviar el código';
            if (responseData['error'] != null) {
              _errorText = '$_errorText\n\nTipo: ${responseData['error']}';
            }
            if (responseData['details'] != null) {
              if (responseData['details'] is Map) {
                String detailsStr = '';
                final details = responseData['details'] as Map;
                details.forEach((key, value) {
                  detailsStr += '\n$key: $value';
                });
                _errorText = '$_errorText\n\nDetalles:$detailsStr';
              } else {
                _errorText =
                    '$_errorText\n\nDetalles: ${responseData['details']}';
              }
            }
          });
        }
      } else {
        // Error del servidor
        print('❌ ========================================');
        print('❌ ERROR DEL SERVIDOR');
        print('❌ ========================================');
        print('❌ Status Code: ${response.statusCode}');

        try {
          final responseData = json.decode(response.body);
          print('❌ Datos del error: $responseData');

          setState(() {
            String errorMsg =
                responseData['message'] ?? 'Error al enviar el código';
            String errorCode = responseData['error'] ?? 'UNKNOWN_ERROR';
            String errorType = responseData['errorType'] ?? '';

            _errorText = '$errorMsg\n\nCódigo de error: $errorCode';

            if (errorType.isNotEmpty) {
              _errorText = '$_errorText\nTipo: $errorType';
            }

            if (responseData['details'] != null) {
              _errorText = '$_errorText\n\nDetalles técnicos:';
              if (responseData['details'] is Map) {
                final details = responseData['details'] as Map;
                details.forEach((key, value) {
                  if (value != null && value.toString().isNotEmpty) {
                    _errorText = '$_errorText\n• $key: $value';
                  }
                });
              } else {
                _errorText = '$_errorText\n${responseData['details']}';
              }
            }

            // Información de debug si está disponible
            if (responseData['debugInfo'] != null) {
              final debug = responseData['debugInfo'];
              _errorText = '$_errorText\n\n🔧 Info de debug:';
              _errorText =
                  '$_errorText\n• Email configurado: ${debug['emailConfigured']}';
              _errorText =
                  '$_errorText\n• Password configurado: ${debug['passwordConfigured']}';
            }

            // Log completo para debugging
            print('❌ Error mostrado al usuario:');
            print(_errorText);
            print('❌ ========================================');
          });
        } catch (parseError) {
          print('❌ Error al parsear respuesta JSON: $parseError');
          setState(() {
            _errorText =
                'Error del servidor (${response.statusCode})\nNo se pudo leer la respuesta';
          });
        }
      }
    } catch (e) {
      // Error de conexión o timeout
      print('❌ ========================================');
      print('❌ EXCEPCIÓN CAPTURADA EN CLIENTE');
      print('❌ ========================================');
      print('❌ Tipo: ${e.runtimeType}');
      print('❌ Mensaje: $e');
      print('❌ Stack trace:');
      print(StackTrace.current);
      print('❌ ========================================');

      setState(() {
        if (e.toString().contains('TIMEOUT')) {
          _errorText =
              '⏱️ La solicitud tardó demasiado tiempo.\n\n'
              'Posibles causas:\n'
              '• Conexión a internet lenta\n'
              '• Servidor sobrecargado\n'
              '• Problema con el servidor de correo\n\n'
              'Intenta nuevamente en unos momentos.';
        } else if (e.toString().contains('SocketException') ||
            e.toString().contains('NetworkException')) {
          _errorText =
              '📡 No se pudo conectar al servidor.\n\n'
              'Verifica:\n'
              '• Tu conexión a internet\n'
              '• Que el servidor esté activo\n'
              '• Configuración de firewall/VPN';
        } else if (e.toString().contains('HandshakeException') ||
            e.toString().contains('CertificateException')) {
          _errorText =
              '🔒 Error de certificado SSL.\n\n'
              'Puede ser un problema temporal del servidor.\n'
              'Intenta nuevamente.';
        } else {
          _errorText =
              '❌ Error inesperado:\n\n${e.toString()}\n\n'
              'Si el problema persiste, contacta a soporte.';
        }
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = constraints.maxWidth <= 768;

          return FadeTransition(
            opacity: _fadeAnimation,
            child: isMobile ? _buildMobileLayout() : _buildDesktopLayout(),
          );
        },
      ),
    );
  }

  Widget _buildMobileLayout() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFB266FF), Color(0xFF800080)],
        ),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Column(
            children: [
              // Logo y título móvil
              _buildMobileHeader(),
              SizedBox(height: 40),
              // Formulario adaptado para móvil
              _buildMobileForm(),
              SizedBox(height: 30),
              // Elementos decorativos móviles
              _buildMobileDecorations(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDesktopLayout() {
    return Row(
      children: [
        // Lado izquierdo: Formulario de recuperación
        Expanded(
          flex: 1,
          child: Container(
            color: Colors.grey[50],
            child: Stack(
              children: [
                // Título superior "Pet Match"
                Positioned(
                  top: 40,
                  left: 0,
                  right: 0,
                  child: Text(
                    'Pet Match',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF800080),
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                // Formulario centrado
                Center(
                  child: SlideTransition(
                    position: _slideAnimation,
                    child: Container(
                      constraints: BoxConstraints(maxWidth: 400),
                      margin: EdgeInsets.symmetric(horizontal: 24),
                      padding: EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 20,
                            offset: Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Icono y título
                          Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Color(0xFFB266FF).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.lock_reset,
                                  color: Color(0xFF800080),
                                  size: 24,
                                ),
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Recuperar Contraseña',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 24),
                          // Descripción
                          Text(
                            'Ingresa tu dirección de correo electrónico y te enviaremos instrucciones para restablecer tu contraseña.',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[600],
                              height: 1.5,
                            ),
                          ),
                          SizedBox(height: 32),
                          // Campo de email
                          _buildEmailField(),
                          SizedBox(height: 24),
                          // Mostrar mensaje si existe
                          if (_showMessage) ...[
                            _buildMessageCard(),
                            SizedBox(height: 24),
                          ],
                          // Botón de envío
                          _buildSendButton(),
                          SizedBox(height: 24),
                          // Link para volver
                          _buildBackToLoginLink(),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Lado derecho: Imagen decorativa
        Expanded(flex: 1, child: _buildDesktopRightPanel()),
      ],
    );
  }

  Widget _buildMobileHeader() {
    return Column(
      children: [
        // Logo animado para móvil
        TweenAnimationBuilder<double>(
          duration: Duration(milliseconds: 1000),
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, value, child) {
            return Transform.scale(
              scale: value,
              child: Container(
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.pets, size: 60, color: Colors.white),
              ),
            );
          },
        ),
        SizedBox(height: 20),
        // Título móvil
        Text(
          'PET MATCH',
          style: TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: 4,
          ),
        ),
        SizedBox(height: 10),
        Text(
          'Recuperar Contraseña',
          style: TextStyle(
            fontSize: 18,
            color: Colors.white.withOpacity(0.9),
            fontWeight: FontWeight.w300,
          ),
        ),
      ],
    );
  }

  Widget _buildMobileForm() {
    return Container(
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icono y título móvil
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Color(0xFFB266FF).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.lock_reset,
                  color: Color(0xFF800080),
                  size: 20,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Recuperar Contraseña',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 20),
          // Descripción móvil
          Text(
            'Ingresa tu correo electrónico y te enviaremos instrucciones para restablecer tu contraseña.',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
              height: 1.5,
            ),
          ),
          SizedBox(height: 24),
          // Campo de email
          _buildEmailField(),
          SizedBox(height: 20),
          // Mostrar mensaje si existe
          if (_showMessage) ...[_buildMessageCard(), SizedBox(height: 20)],
          // Botón de envío
          _buildSendButton(),
          SizedBox(height: 20),
          // Link para volver
          _buildBackToLoginLink(),
        ],
      ),
    );
  }

  Widget _buildMobileDecorations() {
    return Column(
      children: [
        Text(
          'Encuentra el compañero perfecto para tu mascota',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            color: Colors.white.withOpacity(0.8),
            fontWeight: FontWeight.w300,
          ),
        ),
        SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
            ),
            SizedBox(width: 20),
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
            ),
            SizedBox(width: 20),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDesktopRightPanel() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFB266FF), Color(0xFF800080)],
        ),
      ),
      child: Stack(
        children: [
          // Imagen de fondo
          Positioned.fill(
            child: Opacity(
              opacity: 0.67,
              child: Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()..scale(-1.0, 1.0, 1.0),
                child: Image.asset(
                  'assets/images/cat-recover.png',
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
          // Contenido principal
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo animado
                TweenAnimationBuilder<double>(
                  duration: Duration(milliseconds: 1000),
                  tween: Tween(begin: 0.0, end: 1.0),
                  builder: (context, value, child) {
                    return Transform.scale(
                      scale: value,
                      child: Container(
                        padding: EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.pets, size: 80, color: Colors.white),
                      ),
                    );
                  },
                ),
                SizedBox(height: 32),
                // Texto principal
                Text(
                  'PET',
                  style: TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 8,
                  ),
                ),
                Text(
                  'MATCH',
                  style: TextStyle(
                    fontSize: 64,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 8,
                  ),
                ),
                SizedBox(height: 24),
                // Subtítulo
                Text(
                  'Encuentra el compañero perfecto para tu mascota',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.white.withOpacity(0.9),
                    fontWeight: FontWeight.w300,
                  ),
                ),
              ],
            ),
          ),
          // Elementos decorativos
          Positioned(
            top: 60,
            right: 60,
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            bottom: 80,
            left: 40,
            child: Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmailField() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _errorText != null ? Colors.purple[300]! : Colors.grey[300]!,
        ),
      ),
      child: TextField(
        controller: _emailController,
        keyboardType: TextInputType.emailAddress,
        decoration: InputDecoration(
          labelText: 'Correo electrónico',
          prefixIcon: Icon(Icons.email_outlined, color: Color(0xFF800080)),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          errorText: _errorText,
          labelStyle: TextStyle(color: Colors.grey[600]),
        ),
        onChanged: (value) {
          if (_errorText != null) {
            setState(() {
              _errorText = null;
            });
          }
        },
      ),
    );
  }

  Widget _buildSendButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _loading ? null : _sendRecoveryCode,
        style: ElevatedButton.styleFrom(
          backgroundColor: Color(0xFF800080),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 2,
        ),
        child: _loading
            ? SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.send, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Enviar código de verificación',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildMessageCard() {
    final bool isError =
        _message.contains('Error') || _message.contains('error');

    return AnimatedContainer(
      duration: Duration(milliseconds: 300),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isError ? Colors.purple[50] : Colors.purple[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isError ? Colors.purple[200]! : Colors.purple[200]!,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error : Icons.check_circle,
            color: isError ? Colors.purple[700] : Colors.deepPurple,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _message,
              style: TextStyle(
                color: isError ? Colors.purple[800] : Colors.purple[800],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackToLoginLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.arrow_back, size: 18, color: Colors.grey[600]),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Text(
            'Volver al inicio de sesión',
            style: TextStyle(
              color: Color(0xFF800080),
              fontSize: 16,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }
}

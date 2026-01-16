import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'config.dart';
import 'reset_password_pag.dart';

class VerifyCodePage extends StatefulWidget {
  final String email;

  const VerifyCodePage({super.key, required this.email});

  @override
  State<VerifyCodePage> createState() => _VerifyCodePageState();
}

class _VerifyCodePageState extends State<VerifyCodePage> {
  final TextEditingController _codeController = TextEditingController();
  String? _errorText;
  bool _loading = false;

  Future<void> _verifyCode() async {
    setState(() {
      _loading = true;
      _errorText = null;
    });

    final code = _codeController.text.trim();

    if (code.isEmpty) {
      setState(() {
        _errorText = 'Por favor, ingresa el código de verificación';
        _loading = false;
      });
      return;
    }

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.authEndpoint}/verify'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'correo': widget.email, 'codigo': code}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        // Código verificado correctamente, ir a cambiar contraseña
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => ResetPasswordPage(email: widget.email),
          ),
        );
      } else {
        setState(() {
          _errorText = data['message'] ?? 'Código incorrecto o expirado';
        });
      }
    } catch (e) {
      setState(() {
        _errorText = 'Error de conexión. Intenta nuevamente.';
      });
    }

    setState(() {
      _loading = false;
    });
  }

  Future<void> _resendCode() async {
    print('📤 Reenviando código de verificación...');
    print('📧 Email: ${widget.email}');

    try {
      final response = await http
          .post(
            Uri.parse('${AppConfig.authEndpoint}/forgot-password'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'correo': widget.email}),
          )
          .timeout(
            Duration(seconds: 30),
            onTimeout: () {
              throw Exception('TIMEOUT: La solicitud tardó más de 30 segundos');
            },
          );

      print('📥 Respuesta del reenvío:');
      print('   Status: ${response.statusCode}');
      print('   Body: ${response.body}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        print('✅ Código reenviado exitosamente');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Nuevo código enviado a tu email'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        print('⚠️ Error al reenviar código');
        print('   Mensaje: ${data['message']}');
        print('   Error: ${data['error']}');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ ${data['message'] ?? 'Error al reenviar código'}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('❌ Excepción al reenviar código: $e');

      String errorMsg = 'Error al reenviar código';
      if (e.toString().contains('TIMEOUT')) {
        errorMsg = '⏱️ La solicitud tardó demasiado';
      } else if (e.toString().contains('SocketException')) {
        errorMsg = '📡 Error de conexión';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('❌ $errorMsg'), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Responsive breakpoint
          bool isMobile = constraints.maxWidth < 768;

          if (isMobile) {
            return _buildMobileLayout();
          } else {
            return _buildDesktopLayout();
          }
        },
      ),
    );
  }

  Widget _buildDesktopLayout() {
    return Row(
      children: [
        // Lado izquierdo: Formulario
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
                                Icons.verified_user,
                                color: Color(0xFF800080),
                                size: 24,
                              ),
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Verificar Código',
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
                          'Hemos enviado un código de verificación a:',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                            height: 1.5,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          widget.email,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF800080),
                          ),
                        ),
                        SizedBox(height: 32),
                        // Campo código
                        _buildCodeField(),
                        SizedBox(height: 24),
                        // Mensaje de error si existe
                        if (_errorText != null) ...[
                          _buildErrorCard(),
                          SizedBox(height: 24),
                        ],
                        // Botón verificar
                        _buildVerifyButton(),
                        SizedBox(height: 16),
                        // Botón reenviar código
                        _buildResendButton(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        // Lado derecho: Imagen decorativa
        Expanded(
          flex: 1,
          child: Container(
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
                              child: Icon(
                                Icons.shield_outlined,
                                size: 80,
                                color: Colors.white,
                              ),
                            ),
                          );
                        },
                      ),
                      SizedBox(height: 32),
                      // Texto principal
                      Text(
                        'VERIFICACIÓN',
                        style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 4,
                        ),
                      ),
                      Text(
                        'SEGURA',
                        style: TextStyle(
                          fontSize: 48,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 4,
                        ),
                      ),
                      SizedBox(height: 24),
                      // Subtítulo
                      Text(
                        'Confirma tu identidad',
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
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFB266FF).withOpacity(0.1), Colors.white],
        ),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24),
          child: Column(
            children: [
              SizedBox(height: 20),
              // Logo móvil
              Text(
                'Pet Match',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF800080),
                  letterSpacing: 1.2,
                ),
              ),
              SizedBox(height: 40),
              // Icono central
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFB266FF), Color(0xFF800080)],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0xFF800080).withOpacity(0.3),
                      blurRadius: 20,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Icon(Icons.verified_user, color: Colors.white, size: 50),
              ),
              SizedBox(height: 32),
              // Título móvil
              Text(
                'Verificar Código',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 16),
              Text(
                'Hemos enviado un código de verificación a:',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[600],
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 8),
              Text(
                widget.email,
                style: TextStyle(
                  fontSize: 16,
                  color: Color(0xFF800080),
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 32),
              // Error message
              if (_errorText != null) ...[
                _buildErrorCard(),
                SizedBox(height: 24),
              ],
              // Formulario móvil
              Container(
                padding: EdgeInsets.all(24),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Campo de código
                    Text(
                      'Código de Verificación',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                    SizedBox(height: 8),
                    _buildCodeField(),
                    SizedBox(height: 24),
                    // Botón de verificar
                    _buildVerifyButton(),
                    SizedBox(height: 16),
                    // Botón de reenviar
                    _buildResendButton(),
                  ],
                ),
              ),
              SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCodeField() {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _errorText != null ? Colors.purple[300]! : Colors.grey[300]!,
        ),
      ),
      child: TextField(
        controller: _codeController,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          letterSpacing: 4,
        ),
        decoration: InputDecoration(
          labelText: 'Código de Verificación',
          hintText: '000000',
          prefixIcon: Icon(Icons.security, color: Color(0xFF800080)),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          labelStyle: TextStyle(color: Colors.grey[600]),
        ),
      ),
    );
  }

  Widget _buildVerifyButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _loading ? null : _verifyCode,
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
                  Icon(Icons.check_circle, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Verificar Código',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildResendButton() {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: TextButton(
        onPressed: _resendCode,
        child: Text(
          '¿No recibiste el código? Reenviar',
          style: TextStyle(
            color: Color(0xFF800080),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildErrorCard() {
    return AnimatedContainer(
      duration: Duration(milliseconds: 300),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.purple[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.purple[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.error, color: Colors.purple[700]),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _errorText!,
              style: TextStyle(
                color: Colors.purple[800],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

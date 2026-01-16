import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'config.dart';

class VerifyPage extends StatefulWidget {
  final String correo;
  const VerifyPage({required this.correo, super.key});

  @override
  State<VerifyPage> createState() => _VerifyPageState();
}

class _VerifyPageState extends State<VerifyPage> {
  final _formKey = GlobalKey<FormState>();
  String codigo = '';
  bool loading = false;
  String mensaje = '';

  Future<void> handleVerify() async {
    setState(() => mensaje = '');
    if (!_formKey.currentState!.validate()) return;

    setState(() => loading = true);

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.authEndpoint}/verify'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'correo': widget.correo, 'codigo': codigo}),
      );
      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        setState(() {
          mensaje = '✅ Código verificado correctamente';
          loading = false;
        });

        // Mostrar modal de éxito con animación profesional
        _showSuccessAnimation();
      } else {
        setState(() {
          mensaje = data['message'] ?? 'Código inválido';
          loading = false;
        });
      }
    } catch (e) {
      setState(() {
        mensaje = '❌ No se pudo conectar al servidor';
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(
        0xFFB57EDC,
      ), // Fondo morado pastel lila suave
      body: SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xFFB57EDC), // Fondo morado pastel lila suave
            // Patrón de patitas más visible como en el registro
            image: DecorationImage(
              image: NetworkImage(
                'data:image/svg+xml;charset=utf-8,%3Csvg xmlns="http://www.w3.org/2000/svg" width="120" height="120" viewBox="0 0 120 120"%3E%3Cg fill="%23800080" fill-opacity="0.08"%3E%3C!-- Patita 1 --%3E%3Cellipse cx="30" cy="45" rx="6" ry="10"/%3E%3Cellipse cx="22" cy="32" rx="3" ry="4"/%3E%3Cellipse cx="30" cy="28" rx="3" ry="4"/%3E%3Cellipse cx="38" cy="32" rx="3" ry="4"/%3E%3Cellipse cx="34" cy="25" rx="2.5" ry="3.5"/%3E%3C!-- Patita 2 --%3E%3Cellipse cx="90" cy="80" rx="5" ry="8"/%3E%3Cellipse cx="84" cy="70" rx="2.5" ry="3"/%3E%3Cellipse cx="90" cy="67" rx="2.5" ry="3"/%3E%3Cellipse cx="96" cy="70" rx="2.5" ry="3"/%3E%3Cellipse cx="92" cy="64" rx="2" ry="3"/%3E%3C/g%3E%3Cg fill="%23A020F0" fill-opacity="0.06"%3E%3C!-- Patita 3 --%3E%3Cellipse cx="70" cy="25" rx="4" ry="7"/%3E%3Cellipse cx="65" cy="16" rx="2" ry="3"/%3E%3Cellipse cx="70" cy="14" rx="2" ry="3"/%3E%3Cellipse cx="75" cy="16" rx="2" ry="3"/%3E%3Cellipse cx="72" cy="12" rx="1.5" ry="2.5"/%3E%3C!-- Patita 4 --%3E%3Cellipse cx="15" cy="95" rx="4.5" ry="8"/%3E%3Cellipse cx="10" cy="85" rx="2.2" ry="3.2"/%3E%3Cellipse cx="15" cy="83" rx="2.2" ry="3.2"/%3E%3Cellipse cx="20" cy="85" rx="2.2" ry="3.2"/%3E%3Cellipse cx="17" cy="81" rx="1.8" ry="2.8"/%3E%3C/g%3E%3Cg fill="%23800080" fill-opacity="0.05"%3E%3C!-- Patitas adicionales para más densidad --%3E%3Cellipse cx="105" cy="35" rx="3.5" ry="6"/%3E%3Cellipse cx="101" cy="28" rx="1.8" ry="2.5"/%3E%3Cellipse cx="105" cy="26" rx="1.8" ry="2.5"/%3E%3Cellipse cx="109" cy="28" rx="1.8" ry="2.5"/%3E%3Cellipse cx="50" cy="100" rx="3.8" ry="6.5"/%3E%3Cellipse cx="45" cy="92" rx="1.9" ry="2.8"/%3E%3Cellipse cx="50" cy="90" rx="1.9" ry="2.8"/%3E%3Cellipse cx="55" cy="92" rx="1.9" ry="2.8"/%3E%3C/g%3E%3C/svg%3E',
              ),
              repeat: ImageRepeat.repeat,
              opacity: 1.0,
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWideScreen = constraints.maxWidth > 800;

              return Center(
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: isWideScreen ? 600 : double.infinity,
                  ),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(isWideScreen ? 32 : 24),
                    child: Column(
                      children: [
                        // Header profesional
                        _buildProfessionalHeader(),
                        const SizedBox(height: 40),

                        // Contenedor principal del formulario
                        Container(
                          padding: EdgeInsets.all(isWideScreen ? 40 : 32),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(
                                  0xFF800080,
                                ).withOpacity(0.15), // Púrpura clásico
                                blurRadius: 30,
                                offset: const Offset(0, 10),
                                spreadRadius: 0,
                              ),
                              BoxShadow(
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                                spreadRadius: 0,
                              ),
                            ],
                            border: Border.all(
                              color: const Color(
                                0xFFE6E6FA,
                              ), // Lavanda para bordes
                              width: 2,
                            ),
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              children: [
                                // Icono de verificación profesional
                                _buildVerificationIcon(),
                                const SizedBox(height: 32),

                                // Información del usuario
                                _buildUserInfo(),
                                const SizedBox(height: 32),

                                // Campo de código
                                _buildCodeField(),
                                const SizedBox(height: 32),

                                // Botón de verificación
                                _buildVerifyButton(),

                                // Mensaje de estado
                                if (mensaje.isNotEmpty)
                                  Container(
                                    margin: const EdgeInsets.only(top: 24),
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: mensaje.contains('❌')
                                          ? Colors.red.shade50
                                          : Colors.green.shade50,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: mensaje.contains('❌')
                                            ? Colors.red.shade200
                                            : Colors.green.shade200,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Text(
                                      mensaje,
                                      style: TextStyle(
                                        color: mensaje.contains('❌')
                                            ? Colors.red.shade700
                                            : Colors.green.shade700,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildProfessionalHeader() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF800080), // Púrpura clásico
                Color(0xFFA020F0), // Violeta intenso (hover)
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF800080).withOpacity(0.4),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.pets, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PetMatch',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 1.2,
                    ),
                  ),
                  Text(
                    'Verificación de cuenta',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Confirma tu identidad',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Hemos enviado un código de verificación a tu correo',
          style: TextStyle(
            fontSize: 16,
            color: Colors.white.withOpacity(0.9),
            fontWeight: FontWeight.w400,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildVerificationIcon() {
    return Container(
      width: 100,
      height: 100,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF800080), // Púrpura clásico
            Color(0xFFA020F0), // Violeta intenso
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF800080).withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: const Icon(Icons.verified_user, size: 50, color: Colors.white),
    );
  }

  Widget _buildUserInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFB57EDC).withOpacity(0.1), // Fondo lila suave
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFFE6E6FA), // Lavanda para bordes
          width: 1,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.email_outlined,
            color: Color(0xFF800080), // Púrpura clásico
            size: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Código enviado a:',
                  style: TextStyle(
                    color: Color(0xFFD8BFD8), // Thistle para texto secundario
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.correo,
                  style: const TextStyle(
                    color: Color(0xFF800080), // Púrpura clásico
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCodeField() {
    return TextFormField(
      decoration: InputDecoration(
        labelText: 'Código de verificación',
        hintText: 'Ingresa el código de 6 dígitos',
        prefixIcon: const Icon(
          Icons.lock_outline,
          color: Color(0xFF800080),
        ), // Púrpura clásico
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFFE6E6FA),
          ), // Lavanda para bordes
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFFE6E6FA),
          ), // Lavanda para bordes
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFF800080),
            width: 2,
          ), // Púrpura clásico
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.red),
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        labelStyle: const TextStyle(
          color: Color(0xFFD8BFD8),
          fontWeight: FontWeight.w600,
        ), // Thistle para texto secundario
      ),
      style: const TextStyle(
        color: Color(0xFF800080), // Púrpura clásico para texto
        fontSize: 18,
        fontWeight: FontWeight.w600,
        letterSpacing: 2,
      ),
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      maxLength: 6,
      onChanged: (v) => codigo = v,
      validator: (v) =>
          v == null || v.isEmpty ? 'Ingresa el código de verificación' : null,
    );
  }

  Widget _buildVerifyButton() {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF800080), // Púrpura clásico
            Color(0xFFA020F0), // Violeta intenso (hover)
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF800080).withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: loading ? null : handleVerify,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: loading
            ? const CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 3,
              )
            : const Text(
                'Verificar código',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),
      ),
    );
  }

  // Función para mostrar animación de éxito profesional
  void _showSuccessAnimation() {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.7),
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (context, animation, secondaryAnimation) {
        return Container();
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return ScaleTransition(
          scale: Tween<double>(begin: 0.0, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: Curves.elasticOut),
          ),
          child: Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              constraints: const BoxConstraints(maxWidth: 400),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF800080).withOpacity(0.3),
                    blurRadius: 30,
                    offset: const Offset(0, 15),
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Animación del icono de éxito
                    TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 800),
                      tween: Tween(begin: 0.0, end: 1.0),
                      builder: (context, value, child) {
                        return Transform.scale(
                          scale: value,
                          child: Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF800080), // Púrpura clásico
                                  Color(0xFFA020F0), // Violeta intenso
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF800080,
                                  ).withOpacity(0.4),
                                  blurRadius: 25,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Transform.rotate(
                              angle: value * 6.28318, // Rotación completa
                              child: const Icon(
                                Icons.check_circle,
                                size: 60,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 32),

                    // Título animado
                    TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 600),
                      tween: Tween(begin: 0.0, end: 1.0),
                      builder: (context, value, child) {
                        return Opacity(
                          opacity: value,
                          child: Transform.translate(
                            offset: Offset(0, (1 - value) * 20),
                            child: const Text(
                              '¡Verificación Exitosa!',
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF800080), // Púrpura clásico
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 16),

                    // Mensaje animado
                    TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 800),
                      tween: Tween(begin: 0.0, end: 1.0),
                      builder: (context, value, child) {
                        return Opacity(
                          opacity: value,
                          child: Transform.translate(
                            offset: Offset(0, (1 - value) * 15),
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFFB57EDC,
                                ).withOpacity(0.1), // Fondo lila suave
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(
                                    0xFFE6E6FA,
                                  ), // Lavanda para bordes
                                  width: 1,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      const Icon(
                                        Icons.pets,
                                        color: Color(
                                          0xFF800080,
                                        ), // Púrpura clásico
                                        size: 24,
                                      ),
                                      const SizedBox(width: 8),
                                      const Text(
                                        'PetMatch',
                                        style: TextStyle(
                                          color: Color(
                                            0xFF800080,
                                          ), // Púrpura clásico
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'Tu cuenta ha sido verificada exitosamente.\n¡Ya puedes conectar con mascotas increíbles!',
                                    style: TextStyle(
                                      fontSize: 16,
                                      color: Color(
                                        0xFFD8BFD8,
                                      ), // Thistle para texto secundario
                                      fontWeight: FontWeight.w500,
                                      height: 1.4,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 32),

                    // Botón animado para continuar
                    TweenAnimationBuilder<double>(
                      duration: const Duration(milliseconds: 1000),
                      tween: Tween(begin: 0.0, end: 1.0),
                      builder: (context, value, child) {
                        return Transform.scale(
                          scale: value,
                          child: Container(
                            width: double.infinity,
                            height: 56,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF800080), // Púrpura clásico
                                  Color(0xFFA020F0), // Violeta intenso
                                ],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(
                                    0xFF800080,
                                  ).withOpacity(0.3),
                                  blurRadius: 15,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: ElevatedButton(
                              onPressed: () {
                                Navigator.of(context).pop();
                                Navigator.of(context).pushNamedAndRemoveUntil(
                                  '/login',
                                  (route) => false,
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text(
                                    'Ir al Login',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  TweenAnimationBuilder<double>(
                                    duration: const Duration(
                                      milliseconds: 1500,
                                    ),
                                    tween: Tween(begin: 0.0, end: 1.0),
                                    builder: (context, arrowValue, child) {
                                      return Transform.translate(
                                        offset: Offset(arrowValue * 5, 0),
                                        child: const Icon(
                                          Icons.arrow_forward,
                                          color: Colors.white,
                                          size: 24,
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

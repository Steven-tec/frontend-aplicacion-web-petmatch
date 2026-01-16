import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'common_navbar.dart';

class HelpPage extends StatefulWidget {
  const HelpPage({super.key});

  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage>
    with SingleTickerProviderStateMixin {
  final String _hint = 'Buscar...';
  String _displayedHint = '';
  int _charIndex = 0;
  bool _isTyping = true;
  late Ticker _ticker;

  // Chatbot FAQ
  final List<Map<String, String>> _faqOptions = [
    {
      'question': '¿Cómo funciona el registro de mascotas?',
      'answer':
          'Puedes registrar tu mascota completando el formulario con información básica como nombre, edad, tipo y subiendo una foto.',
    },
    {
      'question': '¿Cómo creo un perfil para mi mascota?',
      'answer':
          'Para crear un perfil, regístrate en la app, ve a la sección "Registrar Mascota" y agrega la información y fotos de tu animal.',
    },
    {
      'question': '¿Qué tipo de mascotas puedo registrar?',
      'answer':
          'Puedes registrar perros, gatos, conejos, aves y muchas otras especies.',
    },
    {
      'question': '¿Cómo funciona el sistema de "match" entre mascotas?',
      'answer':
          'El sistema de match utiliza ubicación, raza, intereses y preferencias para sugerir coincidencias entre mascotas.',
    },
    {
      'question': '¿Puedo gestionar múltiples mascotas?',
      'answer':
          'Sí, puedes registrar y gestionar múltiples mascotas desde tu perfil en la aplicación.',
    },
    {
      'question': '¿Es gratis usar Pet Match?',
      'answer':
          'Sí, Pet Match es completamente gratuito para registrar y gestionar tus mascotas.',
    },
    {
      'question': '¿Cómo puedo editar la información de mi mascota?',
      'answer':
          'Puedes editar la información de tu mascota desde la sección "Mis Mascotas" en tu perfil.',
    },
    {
      'question': '¿Qué hago si tengo problemas con mi cuenta?',
      'answer':
          'Puedes contactar al soporte técnico o usar la función de recuperación de contraseña desde la página de login.',
    },
    {
      'question':
          '¿Puedo buscar mascota para adopción o solo para compañía/paseo?',
      'answer':
          'Puedes buscar tanto para adopción como para compañía o paseo, según tus preferencias.',
    },
    {
      'question': '¿Cómo edito o elimino el perfil de mi mascota?',
      'answer':
          'Ve al perfil de tu mascota y selecciona la opción de editar o eliminar.',
    },
    {
      'question': '¿Qué debo hacer si olvidé mi contraseña?',
      'answer':
          'Haz clic en "¿Olvidaste tu contraseña?" en la pantalla de inicio de sesión y sigue los pasos para recuperarla.',
    },
  ];
  // Historial de chat
  final List<Map<String, String>> _chatHistory = [];

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    if (_isTyping) {
      if (_charIndex < _hint.length) {
        setState(() {
          _displayedHint = _hint.substring(0, _charIndex + 1);
          _charIndex++;
        });
        _ticker.muted = true;
        Future.delayed(const Duration(milliseconds: 170), () {
          if (mounted && _isTyping) _ticker.muted = false;
        });
      } else {
        _isTyping = false;
        _ticker.muted = true;
        Future.delayed(const Duration(milliseconds: 1100), () {
          if (mounted) {
            setState(() {
              _charIndex = 0;
              _displayedHint = '';
              _isTyping = true;
              _ticker.muted = false;
            });
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9C6F9),
      body: Stack(
        children: [
          // Enhanced decorative paw prints in the background
          Positioned(
            top: 60,
            left: 30,
            child: Opacity(
              opacity: 0.12,
              child: Transform.rotate(
                angle: -0.3,
                child: Icon(Icons.pets, size: 140, color: Color(0xFFB200E0)),
              ),
            ),
          ),
          Positioned(
            bottom: 100,
            right: 40,
            child: Opacity(
              opacity: 0.10,
              child: Transform.rotate(
                angle: 0.4,
                child: Icon(Icons.pets, size: 180, color: Color(0xFFB200E0)),
              ),
            ),
          ),
          Positioned(
            top: 180,
            right: 80,
            child: Opacity(
              opacity: 0.08,
              child: Transform.rotate(
                angle: -0.2,
                child: Icon(Icons.pets, size: 100, color: Color(0xFFB200E0)),
              ),
            ),
          ),
          Positioned(
            top: 300,
            left: 60,
            child: Opacity(
              opacity: 0.06,
              child: Transform.rotate(
                angle: 0.5,
                child: Icon(Icons.pets, size: 80, color: Color(0xFFB200E0)),
              ),
            ),
          ),
          Positioned(
            bottom: 300,
            left: 100,
            child: Opacity(
              opacity: 0.09,
              child: Transform.rotate(
                angle: -0.4,
                child: Icon(Icons.pets, size: 110, color: Color(0xFFB200E0)),
              ),
            ),
          ),
          // Main content
          Column(
            children: [
              // Common Navigation Bar
              const CommonNavBar(currentPage: 'help'),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const SizedBox(height: 40),
                        // Enhanced title with icon
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFFB200E0),
                                    Color(0xFF800080),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0xFFB200E0).withOpacity(0.3),
                                    blurRadius: 15,
                                    offset: Offset(0, 5),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.support_agent,
                                size: 40,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(width: 20),
                            Flexible(
                              child: Text(
                                'HOLA, ¿CÓMO PUEDO AYUDARTE?',
                                style: TextStyle(
                                  fontSize: 36,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFB200E0),
                                  shadows: [
                                    Shadow(
                                      offset: Offset(1, 1),
                                      blurRadius: 3,
                                      color: Colors.black.withOpacity(0.1),
                                    ),
                                  ],
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 40),
                        // Enhanced search box
                        Center(
                          child: Container(
                            width: 500,
                            height: 60,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xFFE5B8F4).withOpacity(0.8),
                                  Color(0xFFE5B8F4),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: Color(0xFFB200E0).withOpacity(0.3),
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0xFFB200E0).withOpacity(0.2),
                                  blurRadius: 20,
                                  offset: Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                const SizedBox(width: 20),
                                Icon(
                                  Icons.chat_bubble_outline,
                                  color: Color(0xFFB200E0),
                                  size: 24,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      isExpanded: true,
                                      hint: Text(
                                        _displayedHint,
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: Color(
                                            0xFFB200E0,
                                          ).withOpacity(0.7),
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      value: null,
                                      items: _faqOptions.map((option) {
                                        return DropdownMenuItem<String>(
                                          value: option['question'],
                                          child: Container(
                                            padding: EdgeInsets.symmetric(
                                              vertical: 8,
                                            ),
                                            child: Text(
                                              option['question']!,
                                              style: TextStyle(
                                                fontSize: 15,
                                                color: Color(0xFFB200E0),
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                      onChanged: (selected) {
                                        if (selected != null) {
                                          final option = _faqOptions.firstWhere(
                                            (o) => o['question'] == selected,
                                          );
                                          setState(() {
                                            _chatHistory.add({
                                              'question': option['question']!,
                                              'answer': option['answer']!,
                                            });
                                          });
                                        }
                                      },
                                      icon: Container(
                                        padding: EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: Color(
                                            0xFFB200E0,
                                          ).withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          color: Color(0xFFB200E0),
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 20),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 40),
                        // Enhanced chat history container
                        Container(
                          constraints: BoxConstraints(
                            maxHeight: 350,
                            maxWidth: 700,
                          ),
                          padding: EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.9),
                            borderRadius: BorderRadius.circular(25),
                            border: Border.all(
                              color: Color(0xFFB200E0).withOpacity(0.2),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Color(0xFFB200E0).withOpacity(0.15),
                                blurRadius: 25,
                                offset: Offset(0, 10),
                              ),
                            ],
                          ),
                          child: _chatHistory.isEmpty
                              ? Center(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.chat_bubble_outline,
                                        size: 60,
                                        color: Color(
                                          0xFFB200E0,
                                        ).withOpacity(0.3),
                                      ),
                                      SizedBox(height: 16),
                                      Text(
                                        'Selecciona una pregunta arriba para comenzar',
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: Color(
                                            0xFFB200E0,
                                          ).withOpacity(0.6),
                                          fontWeight: FontWeight.w500,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ],
                                  ),
                                )
                              : ListView.builder(
                                  shrinkWrap: true,
                                  itemCount: _chatHistory.length,
                                  itemBuilder: (context, index) {
                                    final entry = _chatHistory[index];
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        // User question bubble
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: Container(
                                            margin: EdgeInsets.only(
                                              bottom: 8,
                                              left: 40,
                                            ),
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 20,
                                              vertical: 14,
                                            ),
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [
                                                  Color(0xFFB200E0),
                                                  Color(0xFF800080),
                                                ],
                                              ),
                                              borderRadius: BorderRadius.only(
                                                topLeft: Radius.circular(20),
                                                topRight: Radius.circular(20),
                                                bottomLeft: Radius.circular(20),
                                                bottomRight: Radius.circular(4),
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Color(
                                                    0xFFB200E0,
                                                  ).withOpacity(0.3),
                                                  blurRadius: 8,
                                                  offset: Offset(0, 3),
                                                ),
                                              ],
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.person,
                                                  size: 16,
                                                  color: Colors.white,
                                                ),
                                                SizedBox(width: 8),
                                                Flexible(
                                                  child: Text(
                                                    entry['question']!,
                                                    style: TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        // Bot answer bubble
                                        Align(
                                          alignment: Alignment.centerLeft,
                                          child: Container(
                                            margin: EdgeInsets.only(
                                              bottom: 16,
                                              right: 40,
                                            ),
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 20,
                                              vertical: 14,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius: BorderRadius.only(
                                                topLeft: Radius.circular(4),
                                                topRight: Radius.circular(20),
                                                bottomLeft: Radius.circular(20),
                                                bottomRight: Radius.circular(
                                                  20,
                                                ),
                                              ),
                                              border: Border.all(
                                                color: Color(
                                                  0xFFB200E0,
                                                ).withOpacity(0.2),
                                                width: 1.5,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Color(
                                                    0xFFB200E0,
                                                  ).withOpacity(0.1),
                                                  blurRadius: 8,
                                                  offset: Offset(0, 3),
                                                ),
                                              ],
                                            ),
                                            child: Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Container(
                                                  padding: EdgeInsets.all(6),
                                                  decoration: BoxDecoration(
                                                    color: Color(
                                                      0xFFB200E0,
                                                    ).withOpacity(0.1),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          12,
                                                        ),
                                                  ),
                                                  child: Icon(
                                                    Icons.smart_toy,
                                                    size: 16,
                                                    color: Color(0xFFB200E0),
                                                  ),
                                                ),
                                                SizedBox(width: 12),
                                                Expanded(
                                                  child: Text(
                                                    entry['answer']!,
                                                    style: TextStyle(
                                                      color: Color(0xFFB200E0),
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                      height: 1.4,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                        ),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

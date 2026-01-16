import 'package:flutter/material.dart';
import 'common_navbar.dart';
import 'dart:async';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late AnimationController _slideController;
  late AnimationController _featuresController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // Variables para datos en tiempo real (eliminadas - ya no se usan)
  Timer? _statsTimer;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: Duration(milliseconds: 1200),
      vsync: this,
    );
    _slideController = AnimationController(
      duration: Duration(milliseconds: 800),
      vsync: this,
    );
    _featuresController = AnimationController(
      duration: Duration(milliseconds: 1500),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );
    _slideAnimation = Tween<Offset>(begin: Offset(0.0, 0.5), end: Offset.zero)
        .animate(
          CurvedAnimation(parent: _slideController, curve: Curves.easeOutBack),
        );

    // Iniciar animaciones
    _fadeController.forward();
    Future.delayed(Duration(milliseconds: 300), () {
      _slideController.forward();
    });
    Future.delayed(Duration(milliseconds: 800), () {
      _featuresController.forward();
    });

    // Cargar datos en tiempo real (eliminado - ya no se necesita)
    // _loadRealTimeData();

    // Configurar timer para actualizar datos cada 30 segundos (eliminado)
    // _statsTimer = Timer.periodic(Duration(seconds: 30), (timer) {
    //   _loadRealTimeData();
    // });
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _slideController.dispose();
    _featuresController.dispose();
    _statsTimer?.cancel();
    super.dispose();
  }

  // Método eliminado - ya no se necesita cargar estadísticas
  /*
  Future<void> _loadRealTimeData() async {
    try {
      // Cargar usuarios totales
      final usuariosResponse = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/usuarios/count'),
      );
      
      // Cargar mascotas totales
      final mascotasResponse = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/mascotas/count'),
      );

      if (usuariosResponse.statusCode == 200 && mascotasResponse.statusCode == 200) {
        final usuariosData = jsonDecode(usuariosResponse.body);
        final mascotasData = jsonDecode(mascotasResponse.body);
        
        setState(() {
          totalUsuarios = usuariosData['count'] ?? 0;
          totalMascotas = mascotasData['count'] ?? 0;
          usuariosConectados = (totalUsuarios * 0.15).round(); // Aproximado 15% conectados
          isLoadingStats = false;
        });
      } else {
        // Valores por defecto si falla la carga
        setState(() {
          totalUsuarios = 250;
          totalMascotas = 380;
          usuariosConectados = 38;
          isLoadingStats = false;
        });
      }
    } catch (e) {
      // Valores por defecto en caso de error
      setState(() {
        totalUsuarios = 250;
        totalMascotas = 380;
        usuariosConectados = 38;
        isLoadingStats = false;
      });
    }
  }
  */

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: null,
      body: Column(
        children: [
          const CommonNavBar(currentPage: 'home'),
          Expanded(
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // Hero Section mejorado
                    _buildHeroSection(),
                    // Sección de características con animación
                    _buildFeaturesSection(),
                    // Sección temática de mascotas
                    _buildPetThemeSection(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSection() {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;
    final isTablet = screenWidth >= 768 && screenWidth < 1024;

    return Container(
      height: isMobile
          ? MediaQuery.of(context).size.height * 0.9
          : MediaQuery.of(context).size.height * 0.85,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFC1E3), Color(0xFFB266FF), Color(0xFF800080)],
          stops: [0.0, 0.6, 1.0],
        ),
      ),
      child: Stack(
        children: [
          // Imágenes de fondo mejoradas - Responsive
          if (!isMobile) ...[
            Positioned(
              bottom: -80,
              left: -140,
              child: Opacity(
                opacity: 0.35,
                child: Transform.rotate(
                  angle: -0.05,
                  child: Image.asset(
                    'assets/images/pet-bc-1.png',
                    width: isTablet ? 600 : 900,
                    height: isTablet ? 600 : 900,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: 50,
              right: -50,
              child: Opacity(
                opacity: 0.3,
                child: Transform.rotate(
                  angle: 0.1,
                  child: Image.asset(
                    'assets/images/pet-bc-2.png',
                    width: isTablet ? 800 : 900,
                    height: isTablet ? 1000 : 900,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ],
          // Elementos decorativos - Responsive
          if (!isMobile) ...[
            Positioned(
              top: 100,
              right: 50,
              child: Container(
                width: isTablet ? 60 : 80,
                height: isTablet ? 60 : 80,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              bottom: 150,
              left: 30,
              child: Container(
                width: isTablet ? 40 : 60,
                height: isTablet ? 40 : 60,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
          // Contenido principal - Responsive
          SlideTransition(
            position: _slideAnimation,
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 16 : 24,
                  vertical: isMobile ? 20 : 0,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo animado - Responsive
                    TweenAnimationBuilder<double>(
                      duration: Duration(milliseconds: 1000),
                      tween: Tween(begin: 0.0, end: 1.0),
                      builder: (context, value, child) {
                        return Transform.scale(
                          scale: value,
                          child: Container(
                            padding: EdgeInsets.all(isMobile ? 12 : 20),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.white.withOpacity(0.3),
                                  blurRadius: isMobile ? 15 : 20,
                                  spreadRadius: isMobile ? 3 : 5,
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.pets,
                              size: isMobile
                                  ? 50
                                  : isTablet
                                  ? 65
                                  : 80,
                              color: Colors.white,
                            ),
                          ),
                        );
                      },
                    ),
                    SizedBox(height: isMobile ? 20 : 40),
                    // Título principal - Responsive
                    Text(
                      'PET MATCH',
                      style: TextStyle(
                        fontSize: isMobile
                            ? 36
                            : isTablet
                            ? 48
                            : 64,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        letterSpacing: isMobile ? 3 : 6,
                        shadows: [
                          Shadow(
                            offset: Offset(2, 2),
                            blurRadius: 10,
                            color: Colors.black.withOpacity(0.3),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: isMobile ? 8 : 16),
                    // Subtítulo - Responsive
                    Text(
                      'Conecta • Cuida • Comparte',
                      style: TextStyle(
                        fontSize: isMobile
                            ? 14
                            : isTablet
                            ? 16
                            : 20,
                        fontWeight: FontWeight.w300,
                        color: Colors.white.withOpacity(0.9),
                        letterSpacing: isMobile ? 1 : 2,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: isMobile ? 20 : 40),
                    // Container de descripción mejorado - Responsive
                    Container(
                      constraints: BoxConstraints(
                        maxWidth: isMobile ? screenWidth - 32 : 600,
                      ),
                      padding: EdgeInsets.all(isMobile ? 20 : 32),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.95),
                        borderRadius: BorderRadius.circular(isMobile ? 15 : 25),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: isMobile ? 15 : 25,
                            offset: Offset(0, isMobile ? 5 : 10),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(isMobile ? 8 : 12),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Color(0xFFB266FF),
                                      Color(0xFF800080),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    isMobile ? 8 : 12,
                                  ),
                                ),
                                child: Icon(
                                  Icons.favorite,
                                  color: Colors.white,
                                  size: isMobile ? 18 : 24,
                                ),
                              ),
                              SizedBox(width: isMobile ? 12 : 16),
                              Expanded(
                                child: Text(
                                  'Bienvenido a Pet Match',
                                  style: TextStyle(
                                    fontSize: isMobile
                                        ? 18
                                        : isTablet
                                        ? 20
                                        : 24,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF800080),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: isMobile ? 12 : 20),
                          Text(
                            'La plataforma donde puedes registrar a tus mascotas, crear perfiles únicos y conectarte con una comunidad de amantes de los animales.',
                            style: TextStyle(
                              fontSize: isMobile ? 14 : 16,
                              color: Colors.grey[700],
                              height: 1.6,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          SizedBox(height: isMobile ? 12 : 20),
                          Text(
                            'Gestiona, comparte y descubre el mundo de las mascotas de una manera completamente nueva.',
                            style: TextStyle(
                              fontSize: isMobile ? 14 : 16,
                              color: Colors.grey[700],
                              height: 1.6,
                              fontStyle: FontStyle.italic,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturesSection() {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;
    final isTablet = screenWidth >= 768 && screenWidth < 1024;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        vertical: isMobile
            ? 60
            : isTablet
            ? 80
            : 100,
        horizontal: isMobile ? 16 : 24,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Colors.grey[50]!, Colors.white],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: Offset(0, -10),
          ),
        ],
      ),
      child: Column(
        children: [
          // Icono temático de mascotas mejorado - Responsive
          TweenAnimationBuilder<double>(
            duration: Duration(milliseconds: 1200),
            tween: Tween(begin: 0.0, end: 1.0),
            builder: (context, value, child) {
              return Transform.scale(
                scale: 0.5 + (0.5 * value),
                child: Container(
                  width: isMobile
                      ? 80
                      : isTablet
                      ? 100
                      : 120,
                  height: isMobile
                      ? 80
                      : isTablet
                      ? 100
                      : 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Color(0xFF800080), Color(0xFFB266FF)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0xFF800080).withOpacity(0.4),
                        blurRadius: isMobile ? 15 : 25,
                        offset: Offset(0, isMobile ? 8 : 15),
                        spreadRadius: isMobile ? 2 : 5,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.pets,
                    size: isMobile
                        ? 40
                        : isTablet
                        ? 50
                        : 60,
                    color: Colors.white,
                  ),
                ),
              );
            },
          ),
          SizedBox(height: isMobile ? 20 : 40),
          Text(
            '🐾 Funciones Especiales para tu Mascota',
            style: TextStyle(
              fontSize: isMobile
                  ? 20
                  : isTablet
                  ? 28
                  : 36,
              fontWeight: FontWeight.bold,
              color: Color(0xFF800080),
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
          SizedBox(height: isMobile ? 12 : 20),
          Text(
            'Todo lo que necesitas para cuidar y conectar con tu compañero peludo',
            style: TextStyle(
              fontSize: isMobile
                  ? 16
                  : isTablet
                  ? 18
                  : 20,
              color: Colors.grey[700],
              fontStyle: FontStyle.italic,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: isMobile ? 40 : 80),
          AnimatedBuilder(
            animation: _featuresController,
            builder: (context, child) {
              return Wrap(
                spacing: isMobile ? 20 : 40,
                runSpacing: isMobile ? 20 : 40,
                alignment: WrapAlignment.center,
                children: [
                  _buildAnimatedFeatureCard(
                    icon: Icons.pets,
                    title: '🐕 Registro de Mascotas',
                    description:
                        'Crea perfiles únicos para tus mascotas con fotos, información y datos importantes.',
                    color: Colors.purple,
                    delay: 0,
                  ),
                  _buildAnimatedFeatureCard(
                    icon: Icons.person,
                    title: '👤 Perfil de Usuario',
                    description:
                        'Gestiona tu información personal y configura tus preferencias de cuenta.',
                    color: Colors.blue,
                    delay: 200,
                  ),
                  _buildAnimatedFeatureCard(
                    icon: Icons.security,
                    title: '🔒 Centro de Ayuda',
                    description:
                        'Accede a soporte técnico, preguntas frecuentes y asistencia personalizada.',
                    color: Colors.green,
                    delay: 400,
                  ),
                  _buildAnimatedFeatureCard(
                    icon: Icons.local_offer,
                    title: '🎁 Promociones',
                    description: 'Descubre nuestra aplicacion y mas productos.',
                    color: Colors.orange,
                    delay: 600,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedFeatureCard({
    required IconData icon,
    required String title,
    required String description,
    required Color color,
    required int delay,
  }) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;
    final isTablet = screenWidth >= 768 && screenWidth < 1024;

    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 800),
      tween: Tween(begin: 0.0, end: _featuresController.value),
      builder: (context, value, child) {
        final delayedValue = (value - (delay / 1000)).clamp(0.0, 1.0);
        return Transform.translate(
          offset: Offset(0, (isMobile ? 30 : 50) * (1 - delayedValue)),
          child: Opacity(
            opacity: delayedValue,
            child: Transform.scale(
              scale: 0.8 + (0.2 * delayedValue),
              child: Container(
                width: isMobile
                    ? screenWidth - 40
                    : isTablet
                    ? 280
                    : 320,
                padding: EdgeInsets.all(
                  isMobile
                      ? 20
                      : isTablet
                      ? 25
                      : 35,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(isMobile ? 15 : 25),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Colors.white, color.withOpacity(0.18)],
                  ),
                  border: Border.all(color: color.withOpacity(0.5), width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: color.withOpacity(0.4),
                      blurRadius: isMobile ? 15 : 25,
                      offset: Offset(0, isMobile ? 8 : 15),
                      spreadRadius: isMobile ? 1 : 3,
                    ),
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: isMobile ? 8 : 15,
                      offset: Offset(0, isMobile ? 3 : 5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    TweenAnimationBuilder<double>(
                      duration: Duration(milliseconds: 600),
                      tween: Tween(begin: 0.0, end: delayedValue),
                      builder: (context, iconValue, child) {
                        return Container(
                          width: isMobile
                              ? 60
                              : isTablet
                              ? 75
                              : 90,
                          height: isMobile
                              ? 60
                              : isTablet
                              ? 75
                              : 90,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [color, color.withOpacity(0.7)],
                            ),
                            borderRadius: BorderRadius.circular(
                              isMobile ? 30 : 45,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: color.withOpacity(0.7),
                                blurRadius: isMobile ? 10 : 20,
                                offset: Offset(0, isMobile ? 4 : 8),
                              ),
                            ],
                          ),
                          child: Transform.scale(
                            scale: 0.7 + (0.3 * iconValue),
                            child: Icon(
                              icon,
                              size: isMobile
                                  ? 30
                                  : isTablet
                                  ? 35
                                  : 45,
                              color: Colors.white,
                              shadows: [
                                Shadow(
                                  offset: Offset(1, 1),
                                  blurRadius: 3,
                                  color: Colors.black.withOpacity(0.3),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    SizedBox(height: isMobile ? 15 : 30),
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: isMobile
                            ? 18
                            : isTablet
                            ? 20
                            : 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2D3748),
                        shadows: [
                          Shadow(
                            offset: Offset(0.5, 0.5),
                            blurRadius: 2,
                            color: Colors.black.withOpacity(0.1),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: isMobile ? 12 : 18),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: isMobile
                            ? 14
                            : isTablet
                            ? 15
                            : 17,
                        color: Colors.grey[700],
                        height: 1.7,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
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

  Widget _buildPetThemeSection() {
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 768;
    final isTablet = screenWidth >= 768 && screenWidth < 1024;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        vertical: isMobile
            ? 50
            : isTablet
            ? 65
            : 80,
        horizontal: isMobile ? 16 : 24,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF800080).withOpacity(0.9),
            Color(0xFFB266FF).withOpacity(0.7),
            Color(0xFFFFC1E3).withOpacity(0.5),
          ],
        ),
      ),
      child: Column(
        children: [
          // Título con emoji animado - Responsive
          TweenAnimationBuilder<double>(
            duration: Duration(milliseconds: 1500),
            tween: Tween(begin: 0.0, end: 1.0),
            builder: (context, value, child) {
              return Transform.scale(
                scale: 0.8 + (0.2 * value),
                child: Column(
                  children: [
                    Text(
                      '🐾 ¡Tu Mascota es Especial! 🐾',
                      style: TextStyle(
                        fontSize: isMobile
                            ? 22
                            : isTablet
                            ? 28
                            : 36,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: isMobile ? 12 : 20),
                    Text(
                      'En Pet Match creemos que cada mascota merece amor, cuidado y atención especial',
                      style: TextStyle(
                        fontSize: isMobile
                            ? 14
                            : isTablet
                            ? 16
                            : 18,
                        color: Colors.white.withOpacity(0.9),
                        fontStyle: FontStyle.italic,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            },
          ),
          SizedBox(height: isMobile ? 30 : 60),
          // Tarjetas temáticas - Responsive
          Wrap(
            spacing: isMobile ? 15 : 30,
            runSpacing: isMobile ? 15 : 30,
            alignment: WrapAlignment.center,
            children: [
              _buildThemeCard(
                emoji: '🐕',
                title: 'Perros Felices',
                subtitle: 'Compañeros leales y juguetones',
                color: Colors.orange,
              ),
              _buildThemeCard(
                emoji: '🐱',
                title: 'Gatos Adorables',
                subtitle: 'Independientes y cariñosos',
                color: Colors.purple,
              ),
              _buildThemeCard(
                emoji: '🐰',
                title: 'Mascotas Únicas',
                subtitle: 'Cada una con su personalidad',
                color: Colors.pink,
              ),
              _buildThemeCard(
                emoji: '❤️',
                title: 'Amor Incondicional',
                subtitle: 'La magia de tener una mascota',
                color: Colors.red,
              ),
            ],
          ),
          SizedBox(height: 50),
          // Call to action temático
          Container(
            padding: EdgeInsets.all(30),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
                width: 2,
              ),
            ),
            child: Column(
              children: [
                Text(
                  '🌟 ¿Listo para darle a tu mascota la mejor experiencia? 🌟',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 15),
                Text(
                  'Únete a nuestra comunidad de amantes de las mascotas y descubre un mundo lleno de amor, cuidado y diversión para tu compañero peludo.',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withOpacity(0.9),
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeCard({
    required String emoji,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: 1200),
      tween: Tween(begin: 0.0, end: 1.0),
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 30 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: Container(
              width: 200,
              padding: EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withOpacity(0.4),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.3 * value),
                    blurRadius: 15,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Text(emoji, style: TextStyle(fontSize: 50 * value)),
                  SizedBox(height: 15),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.8),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

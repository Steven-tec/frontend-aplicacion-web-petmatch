import 'package:flutter/material.dart';
import 'common_navbar.dart';

class SeguridadPag extends StatefulWidget {
  const SeguridadPag({super.key});

  @override
  State<SeguridadPag> createState() => _SeguridadPagState();
}

class _SeguridadPagState extends State<SeguridadPag>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: Duration(milliseconds: 1000),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9C6F9),
      appBar: null,
      body: Stack(
        children: [
          // Decorative background elements
          Positioned(
            top: 60,
            right: 40,
            child: Opacity(
              opacity: 0.08,
              child: Transform.rotate(
                angle: 0.3,
                child: Icon(
                  Icons.security,
                  size: 150,
                  color: Color(0xFFB200E0),
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 80,
            left: 30,
            child: Opacity(
              opacity: 0.06,
              child: Transform.rotate(
                angle: -0.2,
                child: Icon(Icons.shield, size: 120, color: Color(0xFFB200E0)),
              ),
            ),
          ),
          Positioned(
            top: 250,
            left: 50,
            child: Opacity(
              opacity: 0.05,
              child: Transform.rotate(
                angle: 0.4,
                child: Icon(Icons.lock, size: 100, color: Color(0xFFB200E0)),
              ),
            ),
          ),
          Column(
            children: [
              const CommonNavBar(currentPage: 'security'),
              Expanded(
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: SingleChildScrollView(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        children: [
                          const SizedBox(height: 20),
                          // Hero section
                          _buildHeroSection(),
                          const SizedBox(height: 40),
                          // Security features
                          _buildSecurityFeatures(),
                          const SizedBox(height: 40),
                          // Privacy controls
                          _buildPrivacyControls(),
                          const SizedBox(height: 40),
                          // Safety tips
                          _buildSafetyTips(),
                          const SizedBox(height: 40),
                          // Contact security
                          _buildContactSecurity(),
                          const SizedBox(height: 20),
                        ],
                      ),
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

  Widget _buildHeroSection() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFB200E0).withOpacity(0.9),
            Color(0xFF800080).withOpacity(0.9),
          ],
        ),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Color(0xFFB200E0).withOpacity(0.3),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(Icons.verified_user, size: 50, color: Colors.white),
              ),
              SizedBox(width: 20),
              Flexible(
                child: Text(
                  'Seguridad y Privacidad',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    shadows: [
                      Shadow(
                        offset: Offset(1, 1),
                        blurRadius: 3,
                        color: Colors.black.withOpacity(0.3),
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
          SizedBox(height: 20),
          Text(
            'Tu seguridad y la de tus mascotas es nuestra prioridad principal. Conoce todas las medidas que tomamos para protegerte.',
            style: TextStyle(
              fontSize: 18,
              color: Colors.white.withOpacity(0.9),
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityFeatures() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Características de Seguridad',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Color(0xFF800080),
          ),
        ),
        SizedBox(height: 20),
        Wrap(
          spacing: 20,
          runSpacing: 20,
          children: [
            _buildSecurityCard(
              icon: Icons.lock,
              title: 'Cifrado de Extremo a Extremo',
              description:
                  'Todos tus datos están cifrados con tecnología de última generación para máxima protección.',
              color: Colors.green,
            ),
            _buildSecurityCard(
              icon: Icons.verified_user,
              title: 'Verificación de Usuarios',
              description:
                  'Sistema de verificación por email y número telefónico para usuarios auténticos.',
              color: Colors.blue,
            ),
            _buildSecurityCard(
              icon: Icons.storage,
              title: 'Servidores Seguros',
              description:
                  'Infraestructura protegida con certificaciones internacionales de seguridad.',
              color: Colors.orange,
            ),
            _buildSecurityCard(
              icon: Icons.monitor_heart,
              title: 'Monitoreo 24/7',
              description:
                  'Supervisión continua para detectar y prevenir actividades sospechosas.',
              color: Colors.red,
            ),
            _buildSecurityCard(
              icon: Icons.backup,
              title: 'Respaldos Automáticos',
              description:
                  'Tus datos se respaldan automáticamente para evitar pérdidas de información.',
              color: Colors.purple,
            ),
            _buildSecurityCard(
              icon: Icons.update,
              title: 'Actualizaciones de Seguridad',
              description:
                  'Parches y mejoras de seguridad implementados de forma regular.',
              color: Colors.teal,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPrivacyControls() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Color(0xFFB200E0).withOpacity(0.3), width: 2),
        boxShadow: [
          BoxShadow(
            color: Color(0xFFB200E0).withOpacity(0.1),
            blurRadius: 15,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.privacy_tip, size: 32, color: Color(0xFF800080)),
              SizedBox(width: 12),
              Text(
                'Controles de Privacidad',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF800080),
                ),
              ),
            ],
          ),
          SizedBox(height: 20),
          _buildPrivacyOption(
            'Perfil Público/Privado',
            'Controla quien puede ver el perfil de tu mascota',
            Icons.visibility,
          ),
          _buildPrivacyOption(
            'Ubicación Precisa',
            'Decide si compartir tu ubicación exacta o solo la ciudad',
            Icons.location_on,
          ),
          _buildPrivacyOption(
            'Información de Contacto',
            'Maneja qué información personal es visible para otros',
            Icons.contact_page,
          ),
          _buildPrivacyOption(
            'Fotos y Videos',
            'Controla quien puede ver las imágenes de tu mascota',
            Icons.photo_library,
          ),
          _buildPrivacyOption(
            'Estado de Conexión',
            'Decide si mostrar cuando estás en línea',
            Icons.circle,
          ),
        ],
      ),
    );
  }

  Widget _buildSafetyTips() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Consejos de Seguridad',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Color(0xFF800080),
          ),
        ),
        SizedBox(height: 20),
        Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFFF9C6F9).withOpacity(0.3),
                Colors.white.withOpacity(0.8),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Color(0xFFB200E0).withOpacity(0.2),
              width: 1,
            ),
          ),
          child: Column(
            children: [
              _buildSafetyTip(
                Icons.meeting_room,
                'Encuentros Seguros',
                'Siempre reúnete en lugares públicos para el primer encuentro con otras personas.',
              ),
              _buildSafetyTip(
                Icons.phone,
                'Verifica Identidad',
                'Confirma la identidad de otros usuarios antes de compartir información personal.',
              ),
              _buildSafetyTip(
                Icons.report,
                'Reporta Actividad Sospechosa',
                'Si algo no se siente bien, reporta inmediatamente a través de la aplicación.',
              ),
              _buildSafetyTip(
                Icons.password,
                'Contraseña Segura',
                'Usa contraseñas únicas y activa la autenticación de dos factores.',
              ),
              _buildSafetyTip(
                Icons.family_restroom,
                'Supervisión Parental',
                'Los menores de edad deben usar la aplicación bajo supervisión de adultos.',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildContactSecurity() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF800080), Color(0xFFB200E0)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Color(0xFF800080).withOpacity(0.3),
            blurRadius: 15,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(Icons.support_agent, size: 50, color: Colors.white),
          SizedBox(height: 16),
          Text(
            '¿Necesitas Ayuda con Seguridad?',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 12),
          Text(
            'Nuestro equipo de seguridad está disponible 24/7 para atender cualquier problema o pregunta.',
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withOpacity(0.9),
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildContactButton(
                Icons.email,
                'Email',
                'security@petmatch.com',
              ),
              _buildContactButton(Icons.phone, 'Teléfono', '+1 800 PETMATCH'),
              _buildContactButton(Icons.chat, 'Chat', 'Chat en vivo'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityCard({
    required IconData icon,
    required String title,
    required String description,
    required Color color,
  }) {
    return Container(
      width: 320,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2), width: 2),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, color: color, size: 32),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: Color(0xFF800080),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(
              color: Colors.black87,
              fontSize: 14,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyOption(String title, String description, IconData icon) {
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color(0xFFF9C6F9).withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Color(0xFFB200E0).withOpacity(0.2), width: 1),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Color(0xFFB200E0).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Color(0xFFB200E0), size: 20),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF800080),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    color: Colors.black87,
                    fontSize: 13,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_ios, size: 16, color: Color(0xFFB200E0)),
        ],
      ),
    );
  }

  Widget _buildSafetyTip(IconData icon, String title, String description) {
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Color(0xFFB200E0).withOpacity(0.2), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Color(0xFFB200E0).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Color(0xFFB200E0), size: 20),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF800080),
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  description,
                  style: TextStyle(
                    color: Colors.black87,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactButton(IconData icon, String title, String subtitle) {
    return Column(
      children: [
        Container(
          padding: EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: Colors.white, size: 24),
        ),
        SizedBox(height: 8),
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
            fontSize: 14,
          ),
        ),
        Text(
          subtitle,
          style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

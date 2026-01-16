import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'verify_page.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as latlng;
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:image_picker/image_picker.dart';
import 'config.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();

  // Controladores de texto
  final _nombresController = TextEditingController();
  final _apellidosController = TextEditingController();
  final _correoController = TextEditingController();
  final _contrasenaController = TextEditingController();
  final _confirmarContrasenaController = TextEditingController();
  final _edadController = TextEditingController();
  final _ubicacionController = TextEditingController();
  final _searchController = TextEditingController();

  // Variables de estado
  String genero = 'Masculino';
  DateTime? fechaNacimiento;
  bool loading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  XFile? _selectedImage;
  String mensaje = '';

  // Variables para el mapa
  latlng.LatLng? selectedLatLng;
  String selectedAddress = '';

  @override
  void dispose() {
    _nombresController.dispose();
    _apellidosController.dispose();
    _correoController.dispose();
    _contrasenaController.dispose();
    _confirmarContrasenaController.dispose();
    _edadController.dispose();
    _ubicacionController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // Función para seleccionar imagen
  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 85,
    );

    if (image != null) {
      setState(() {
        _selectedImage = image;
      });
    }
  }

  // Función para seleccionar fecha
  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().subtract(
        const Duration(days: 6570),
      ), // 18 años
      firstDate: DateTime(1950),
      lastDate: DateTime.now().subtract(const Duration(days: 4745)), // 13 años
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF800080), // Púrpura clásico
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        fechaNacimiento = picked;
        _edadController.text = _calculateAge(picked).toString();
      });
    }
  }

  // Calcular edad
  int _calculateAge(DateTime birthDate) {
    DateTime today = DateTime.now();
    int age = today.year - birthDate.year;
    if (today.month < birthDate.month ||
        (today.month == birthDate.month && today.day < birthDate.day)) {
      age--;
    }
    return age;
  }

  // Función para abrir selector de mapa
  Future<void> _openMapSelector() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => const MapSelectorDialog(),
    );

    if (result != null) {
      setState(() {
        selectedLatLng = latlng.LatLng(result['latitude'], result['longitude']);
        selectedAddress = result['address'] ?? '';
        _ubicacionController.text = selectedAddress;
      });
    }
  }

  // Función de registro
  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      mensaje = '';
    });

    // Validaciones adicionales
    if (fechaNacimiento == null) {
      setState(() => mensaje = '❌ Por favor selecciona tu fecha de nacimiento');
      return;
    }

    if (_ubicacionController.text.isEmpty) {
      setState(() => mensaje = '❌ Por favor selecciona tu ubicación');
      return;
    }

    // Validación de nombres (solo letras y espacios)
    if (!RegExp(
      r'^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s]+$',
    ).hasMatch(_nombresController.text.trim())) {
      setState(
        () => mensaje = '❌ Los nombres solo pueden contener letras y espacios',
      );
      return;
    }

    if (!RegExp(
      r'^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s]+$',
    ).hasMatch(_apellidosController.text.trim())) {
      setState(
        () =>
            mensaje = '❌ Los apellidos solo pueden contener letras y espacios',
      );
      return;
    }

    // Verificar nombres de prueba
    final nombresProhibidos = [
      'test',
      'prueba',
      'testing',
      'demo',
      'ejemplo',
      'admin',
      'root',
      'user',
    ];
    final nombreCompleto =
        '${_nombresController.text.trim()} ${_apellidosController.text.trim()}'
            .toLowerCase();

    for (String prohibido in nombresProhibidos) {
      if (nombreCompleto.contains(prohibido)) {
        setState(
          () => mensaje = '❌ No se permiten nombres de prueba o genéricos',
        );
        return;
      }
    }

    setState(() {
      loading = true;
    });

    try {
      String? imageUrl;

      // Paso 1: Subir imagen si está seleccionada (OPCIONAL)
      if (_selectedImage != null) {
        setState(() => mensaje = '📤 Subiendo imagen...');

        var uploadRequest = http.MultipartRequest(
          'POST',
          Uri.parse('${AppConfig.authEndpoint}/upload'),
        );

        if (kIsWeb) {
          var bytes = await _selectedImage!.readAsBytes();
          uploadRequest.files.add(
            http.MultipartFile.fromBytes(
              'file', // El endpoint /upload espera 'file', no 'foto'
              bytes,
              filename: 'profile.jpg',
            ),
          );
        } else {
          uploadRequest.files.add(
            await http.MultipartFile.fromPath('file', _selectedImage!.path),
          );
        }

        final uploadResponse = await uploadRequest.send();
        var uploadResponseBody = await uploadResponse.stream.bytesToString();

        if (uploadResponse.statusCode == 200) {
          var uploadData = json.decode(uploadResponseBody);
          imageUrl = uploadData['url']; // URL de la imagen subida
          print('✅ Imagen subida: $imageUrl');
        } else {
          print('❌ Error subiendo imagen: $uploadResponseBody');
          // Continuar sin imagen (es opcional)
        }
      }

      // Paso 2: Preparar datos para registro como JSON
      Map<String, dynamic> userData = {
        'nombres': _nombresController.text.trim(),
        'apellidos': _apellidosController.text.trim(),
        'correo': _correoController.text.trim(),
        'contraseña': _contrasenaController.text,
        'genero': genero,
        'edad': int.parse(_edadController.text),
        'ubicacion': _ubicacionController.text,
        'fecha_nacimiento': fechaNacimiento!.toIso8601String(),
      };

      // Agregar coordenadas si están disponibles
      if (selectedLatLng != null) {
        userData['latitud'] = selectedLatLng!.latitude;
        userData['longitud'] = selectedLatLng!.longitude;
      }

      // Agregar URL de imagen si se subió
      if (imageUrl != null) {
        userData['foto_perfil'] = imageUrl;
      }

      setState(() => mensaje = '📝 Creando cuenta...');

      // Paso 3: Enviar solicitud de registro como JSON
      var response = await http.post(
        Uri.parse('${AppConfig.authEndpoint}/register'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(userData),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        setState(
          () => mensaje =
              '✅ Registro exitoso. Revisa tu correo para verificar tu cuenta.',
        );

        // Esperar un poco para que el usuario vea el mensaje de éxito
        await Future.delayed(const Duration(seconds: 2));

        // Navegar a página de verificación
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  VerifyPage(correo: _correoController.text.trim()),
            ),
          );
        }
      } else {
        print('❌ Status code: ${response.statusCode}');
        print('❌ Response body: ${response.body}');
        var errorData = jsonDecode(response.body);
        setState(
          () => mensaje = '❌ ${errorData['message'] ?? 'Error en el registro'}',
        );
      }
    } catch (e) {
      setState(() => mensaje = '❌ Error de conexión. Intenta nuevamente.');
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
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
            // Patrón de patitas más visible como en el logo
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
                    maxWidth: isWideScreen ? 1000 : double.infinity,
                  ),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(isWideScreen ? 32 : 16),
                    child: Column(
                      children: [
                        // Header profesional
                        _buildProfessionalHeader(),
                        const SizedBox(height: 32),

                        // Contenedor principal del formulario
                        Container(
                          padding: EdgeInsets.all(isWideScreen ? 40 : 24),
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
                                // Foto de perfil profesional
                                _buildProfilePhotoSection(),
                                const SizedBox(height: 32),

                                // Campos del formulario
                                if (isWideScreen)
                                  _buildWideScreenForm()
                                else
                                  _buildMobileForm(),

                                const SizedBox(height: 32),

                                // Botón de registro
                                _buildRegisterButton(),

                                const SizedBox(height: 16),

                                // Link de login
                                _buildLoginLink(),

                                // Mensaje de estado
                                if (mensaje.isNotEmpty)
                                  Container(
                                    margin: const EdgeInsets.only(top: 16),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: mensaje.contains('❌')
                                          ? Colors.red.shade50
                                          : Colors.green.shade50,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: mensaje.contains('❌')
                                            ? Colors.red.shade200
                                            : Colors.green.shade200,
                                      ),
                                    ),
                                    child: Text(
                                      mensaje,
                                      style: TextStyle(
                                        color: mensaje.contains('❌')
                                            ? Colors.red.shade700
                                            : Colors.green.shade700,
                                        fontWeight: FontWeight.w500,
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
                child: const Icon(Icons.pets, color: Colors.white, size: 32),
              ),
              const SizedBox(width: 16),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'PetMatch',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 1.2,
                    ),
                  ),
                  Text(
                    'Conectando corazones peludos',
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
        const SizedBox(height: 20),
        const Text(
          'Únete a nuestra comunidad',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Crea tu perfil y encuentra a tu compañero ideal',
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

  Widget _buildProfilePhotoSection() {
    return Column(
      children: [
        GestureDetector(
          onTap: loading ? null : _pickImage,
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: _selectedImage != null
                    ? const Color(0xFF800080)
                    : const Color(0xFFE6E6FA), // Púrpura o lavanda
                width: 3,
              ),
              color: Colors.grey.shade50,
            ),
            child: _selectedImage != null
                ? ClipOval(
                    child: kIsWeb
                        ? FutureBuilder<Uint8List>(
                            future: _selectedImage!.readAsBytes(),
                            builder: (context, snapshot) {
                              if (snapshot.hasData) {
                                return Image.memory(
                                  snapshot.data!,
                                  fit: BoxFit.cover,
                                  width: 120,
                                  height: 120,
                                );
                              }
                              return const CircularProgressIndicator(
                                color: Color(0xFF800080), // Púrpura clásico
                              );
                            },
                          )
                        : Image.network(
                            _selectedImage!.path,
                            fit: BoxFit.cover,
                            width: 120,
                            height: 120,
                          ),
                  )
                : const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_a_photo,
                        size: 40,
                        color: Color(0xFF800080), // Púrpura clásico
                      ),
                      SizedBox(height: 8),
                      Text(
                        '📸 Foto de Perfil',
                        style: TextStyle(
                          color: Color(0xFF800080), // Púrpura clásico
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        '(Opcional)',
                        style: TextStyle(
                          color: Color(
                            0xFFD8BFD8,
                          ), // Thistle para texto secundario
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          '✨ Toca para añadir tu foto de perfil',
          style: TextStyle(
            color: Color(0xFF800080), // Púrpura clásico
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildWideScreenForm() {
    return Column(
      children: [
        // Primera fila
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                controller: _nombresController,
                label: 'Nombres *',
                icon: Icons.person,
                validator: _validateRequired,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildTextField(
                controller: _apellidosController,
                label: 'Apellidos *',
                icon: Icons.person_outline,
                validator: _validateRequired,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Segunda fila
        Row(
          children: [
            Expanded(
              child: _buildTextField(
                controller: _correoController,
                label: 'Correo electrónico *',
                icon: Icons.email,
                keyboardType: TextInputType.emailAddress,
                validator: _validateEmail,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(child: _buildGenderDropdown()),
          ],
        ),
        const SizedBox(height: 16),

        // Tercera fila
        Row(
          children: [
            Expanded(
              child: _buildPasswordField(
                controller: _contrasenaController,
                label: 'Contraseña *',
                obscure: _obscurePassword,
                onToggle: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
                validator: _validatePassword,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildPasswordField(
                controller: _confirmarContrasenaController,
                label: 'Confirmar contraseña *',
                obscure: _obscureConfirm,
                onToggle: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
                validator: _validateConfirmPassword,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Cuarta fila
        Row(
          children: [
            Expanded(child: _buildDateSelector()),
            const SizedBox(width: 16),
            Expanded(
              child: _buildTextField(
                controller: _edadController,
                label: 'Edad *',
                icon: Icons.cake,
                keyboardType: TextInputType.number,
                readOnly: true,
                validator: _validateRequired,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Ubicación
        _buildLocationField(),
      ],
    );
  }

  Widget _buildMobileForm() {
    return Column(
      children: [
        _buildTextField(
          controller: _nombresController,
          label: 'Nombres *',
          icon: Icons.person,
          validator: _validateRequired,
        ),
        const SizedBox(height: 16),

        _buildTextField(
          controller: _apellidosController,
          label: 'Apellidos *',
          icon: Icons.person_outline,
          validator: _validateRequired,
        ),
        const SizedBox(height: 16),

        _buildTextField(
          controller: _correoController,
          label: 'Correo electrónico *',
          icon: Icons.email,
          keyboardType: TextInputType.emailAddress,
          validator: _validateEmail,
        ),
        const SizedBox(height: 16),

        _buildGenderDropdown(),
        const SizedBox(height: 16),

        _buildPasswordField(
          controller: _contrasenaController,
          label: 'Contraseña *',
          obscure: _obscurePassword,
          onToggle: () => setState(() => _obscurePassword = !_obscurePassword),
          validator: _validatePassword,
        ),
        const SizedBox(height: 16),

        _buildPasswordField(
          controller: _confirmarContrasenaController,
          label: 'Confirmar contraseña *',
          obscure: _obscureConfirm,
          onToggle: () => setState(() => _obscureConfirm = !_obscureConfirm),
          validator: _validateConfirmPassword,
        ),
        const SizedBox(height: 16),

        _buildDateSelector(),
        const SizedBox(height: 16),

        _buildTextField(
          controller: _edadController,
          label: 'Edad *',
          icon: Icons.cake,
          keyboardType: TextInputType.number,
          readOnly: true,
          validator: _validateRequired,
        ),
        const SizedBox(height: 16),

        _buildLocationField(),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    bool readOnly = false,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      readOnly: readOnly,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(
          icon,
          color: const Color(0xFF800080),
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
        color: Color(0xFF800080),
      ), // Púrpura clásico para texto
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required bool obscure,
    required VoidCallback onToggle,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(
          Icons.lock,
          color: Color(0xFF800080),
        ), // Púrpura clásico
        suffixIcon: IconButton(
          icon: Icon(
            obscure ? Icons.visibility : Icons.visibility_off,
            color: const Color(0xFF800080), // Púrpura clásico
          ),
          onPressed: onToggle,
        ),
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
        color: Color(0xFF800080),
      ), // Púrpura clásico para texto
    );
  }

  Widget _buildGenderDropdown() {
    return DropdownButtonFormField<String>(
      value: genero,
      decoration: InputDecoration(
        labelText: 'Género *',
        prefixIcon: const Icon(
          Icons.people,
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
        color: Color(0xFF800080),
      ), // Púrpura clásico para texto
      items: const [
        DropdownMenuItem(value: 'Masculino', child: Text('Masculino')),
        DropdownMenuItem(value: 'Femenino', child: Text('Femenino')),
        DropdownMenuItem(value: 'Otro', child: Text('Otro')),
      ],
      onChanged: (value) {
        if (value != null) {
          setState(() {
            genero = value;
          });
        }
      },
    );
  }

  Widget _buildDateSelector() {
    return GestureDetector(
      onTap: loading ? null : _selectDate,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          border: Border.all(
            color: const Color(0xFFE6E6FA),
          ), // Lavanda para bordes
          borderRadius: BorderRadius.circular(12),
          color: Colors.white,
        ),
        child: Row(
          children: [
            const Icon(
              Icons.calendar_today,
              color: Color(0xFF800080),
            ), // Púrpura clásico
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                fechaNacimiento != null
                    ? '${fechaNacimiento!.day}/${fechaNacimiento!.month}/${fechaNacimiento!.year}'
                    : 'Fecha de nacimiento *',
                style: TextStyle(
                  color: fechaNacimiento != null
                      ? const Color(0xFF800080)
                      : const Color(0xFFD8BFD8), // Púrpura o thistle
                  fontSize: 16,
                ),
              ),
            ),
            const Icon(
              Icons.arrow_drop_down,
              color: Color(0xFF800080),
            ), // Púrpura clásico
          ],
        ),
      ),
    );
  }

  Widget _buildLocationField() {
    return GestureDetector(
      onTap: loading ? null : _openMapSelector,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          border: Border.all(
            color: const Color(0xFFE6E6FA),
          ), // Lavanda para bordes
          borderRadius: BorderRadius.circular(12),
          color: Colors.white,
        ),
        child: Row(
          children: [
            const Icon(
              Icons.location_on,
              color: Color(0xFF800080),
            ), // Púrpura clásico
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _ubicacionController.text.isNotEmpty
                    ? _ubicacionController.text
                    : 'Seleccionar ubicación *',
                style: TextStyle(
                  color: _ubicacionController.text.isNotEmpty
                      ? const Color(0xFF800080)
                      : const Color(0xFFD8BFD8), // Púrpura o thistle
                  fontSize: 16,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const Icon(Icons.map, color: Color(0xFF800080)), // Púrpura clásico
          ],
        ),
      ),
    );
  }

  Widget _buildRegisterButton() {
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
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton(
        onPressed: loading ? null : _register,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: loading
            ? const CircularProgressIndicator(color: Colors.white)
            : const Text(
                'Crear cuenta',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }

  Widget _buildLoginLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Text(
          '¿Ya tienes cuenta? ',
          style: TextStyle(
            color: Color(0xFFD8BFD8), // Thistle para texto secundario
            fontSize: 14,
          ),
        ),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Text(
            'Inicia sesión',
            style: TextStyle(
              color: Color(0xFF800080), // Púrpura clásico para enlaces
              fontSize: 14,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }

  // Validadores
  String? _validateRequired(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Este campo es requerido';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'El correo es requerido';
    }
    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value)) {
      return 'Correo inválido';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'La contraseña es requerida';
    }
    if (value.length < 6) {
      return 'Mínimo 6 caracteres';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Confirma tu contraseña';
    }
    if (value != _contrasenaController.text) {
      return 'Las contraseñas no coinciden';
    }
    return null;
  }
}

// Dialog para selector de mapa
class MapSelectorDialog extends StatefulWidget {
  const MapSelectorDialog({super.key});

  @override
  State<MapSelectorDialog> createState() => _MapSelectorDialogState();
}

class _MapSelectorDialogState extends State<MapSelectorDialog> {
  final _searchController = TextEditingController();
  latlng.LatLng? selectedLatLng;
  final mapController = MapController();
  String selectedAddress = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _getSuggestions(String pattern) async {
    if (pattern.isEmpty) return [];

    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/search?q=$pattern&format=json&addressdetails=1&limit=5&countrycodes=ec',
      );
      final response = await http.get(
        url,
        headers: {'User-Agent': 'pet-match-app'},
      );

      if (response.statusCode == 200) {
        final results = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(results);
      }
    } catch (e) {
      print('Error en búsqueda: $e');
    }
    return [];
  }

  Future<void> _selectSuggestion(Map<String, dynamic> suggestion) async {
    final lat = double.parse(suggestion['lat']);
    final lon = double.parse(suggestion['lon']);

    setState(() {
      selectedLatLng = latlng.LatLng(lat, lon);
      selectedAddress = suggestion['display_name'];
      _searchController.text = selectedAddress;
    });

    mapController.move(selectedLatLng!, 15);
  }

  Future<void> _onMapTap(latlng.LatLng point) async {
    setState(() {
      selectedLatLng = point;
    });

    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?lat=${point.latitude}&lon=${point.longitude}&format=json',
      );
      final response = await http.get(
        url,
        headers: {'User-Agent': 'pet-match-app'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          selectedAddress =
              data['display_name'] ?? '${point.latitude}, ${point.longitude}';
          _searchController.text = selectedAddress;
        });
      }
    } catch (e) {
      setState(() {
        selectedAddress = '${point.latitude}, ${point.longitude}';
        _searchController.text = selectedAddress;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.9,
        height: MediaQuery.of(context).size.height * 0.8,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.white,
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF800080),
                    Color(0xFFA020F0),
                  ], // Púrpura clásico y violeta intenso
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.location_on, color: Colors.white),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Seleccionar ubicación',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Buscador
            TypeAheadField<Map<String, dynamic>>(
              textFieldConfiguration: TextFieldConfiguration(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Buscar ubicación en Ecuador...',
                  prefixIcon: const Icon(
                    Icons.search,
                    color: Color(0xFF800080),
                  ), // Púrpura clásico
                  border: OutlineInputBorder(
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
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
              ),
              suggestionsCallback: _getSuggestions,
              itemBuilder: (context, suggestion) {
                return Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      bottom: BorderSide(color: Colors.grey.shade200),
                    ),
                  ),
                  child: ListTile(
                    leading: const Icon(
                      Icons.location_on,
                      size: 20,
                      color: Color(0xFF800080),
                    ), // Púrpura clásico
                    title: Text(
                      suggestion['display_name'],
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                );
              },
              onSuggestionSelected: _selectSuggestion,
              noItemsFoundBuilder: (context) => const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No se encontraron resultados',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Mapa
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: const Color(0xFFE6E6FA),
                    width: 2,
                  ), // Lavanda para bordes
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(
                        0xFF800080,
                      ).withOpacity(0.1), // Púrpura clásico
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: FlutterMap(
                    mapController: mapController,
                    options: MapOptions(
                      initialCenter: latlng.LatLng(
                        -0.1807,
                        -78.4678,
                      ), // Quito por defecto
                      initialZoom: 13,
                      onTap: (tapPosition, point) => _onMapTap(point),
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                      ),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                        subdomains: const ['a', 'b', 'c'],
                        userAgentPackageName: 'com.example.app',
                      ),
                      if (selectedLatLng != null)
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: selectedLatLng!,
                              width: 40,
                              height: 40,
                              child: const Icon(
                                Icons.location_on,
                                color: Color(0xFF800080), // Púrpura clásico
                                size: 40,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Botones
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      side: const BorderSide(
                        color: Color(0xFFE6E6FA),
                      ), // Lavanda para bordes
                    ),
                    child: const Text(
                      'Cancelar',
                      style: TextStyle(
                        color: Color(
                          0xFFD8BFD8,
                        ), // Thistle para texto secundario
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFF800080),
                          Color(0xFFA020F0),
                        ], // Púrpura clásico y violeta intenso
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                    ),
                    child: ElevatedButton(
                      onPressed: selectedLatLng == null
                          ? null
                          : () => Navigator.pop(context, {
                              'latitude': selectedLatLng!.latitude,
                              'longitude': selectedLatLng!.longitude,
                              'address': selectedAddress,
                            }),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Confirmar',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

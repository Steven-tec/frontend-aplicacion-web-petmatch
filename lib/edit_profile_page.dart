import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'auth_provider.dart';
import 'config.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();

  // Controladores para los campos
  final _nombresController = TextEditingController();
  final _apellidosController = TextEditingController();
  final _correoController = TextEditingController();
  final _edadController = TextEditingController();
  final _ubicacionController = TextEditingController();

  String genero = 'Masculino';
  DateTime? fechaNacimiento;
  XFile? _selectedImage;
  bool loading = false;
  String mensaje = '';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  void _loadUserData() {
    final auth = Provider.of<AuthProvider>(context, listen: false);

    _nombresController.text = auth.nombres ?? '';
    _apellidosController.text = auth.apellidos ?? '';
    _correoController.text = auth.correo ?? '';
    _edadController.text = auth.edad?.toString() ?? '';
    _ubicacionController.text = auth.ubicacion ?? '';
    genero = auth.genero ?? 'Masculino';
    fechaNacimiento = auth.fechaNacimiento;
  }

  @override
  void dispose() {
    _nombresController.dispose();
    _apellidosController.dispose();
    _correoController.dispose();
    _edadController.dispose();
    _ubicacionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();

    final source = await showDialog<ImageSource>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Cambiar foto de perfil'),
          content: const Text(
            '¿Desde dónde quieres seleccionar tu nueva foto?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(ImageSource.camera),
              child: const Text('Cámara'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(ImageSource.gallery),
              child: const Text('Galería'),
            ),
          ],
        );
      },
    );

    if (source == null) return;

    try {
      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        // Validar formato
        final fileName = pickedFile.name.toLowerCase();
        final validExtensions = [
          '.jpg',
          '.jpeg',
          '.png',
          '.gif',
          '.bmp',
          '.webp',
          '.tiff',
          '.tif',
          '.heic',
          '.svg',
        ];
        final isValidFormat = validExtensions.any(
          (ext) => fileName.endsWith(ext),
        );

        if (!isValidFormat) {
          setState(() {
            mensaje =
                '❌ Formato no válido. Usa: JPG, JPEG, PNG, GIF, BMP, WEBP, TIFF, HEIC, SVG';
          });
          return;
        }

        // Validar tamaño
        final bytes = await pickedFile.readAsBytes();
        final fileSizeInMB = bytes.length / (1024 * 1024);

        if (fileSizeInMB > 10) {
          setState(() {
            mensaje = '❌ La imagen es muy grande. Máximo 10MB permitido';
          });
          return;
        }

        setState(() {
          _selectedImage = pickedFile;
          mensaje =
              '✅ Nueva foto seleccionada (${fileSizeInMB.toStringAsFixed(1)}MB)';
        });
      }
    } catch (e) {
      setState(() {
        mensaje = '❌ Error al seleccionar imagen: $e';
      });
    }
  }

  Future<String?> _uploadImage(XFile imageFile) async {
    final uri = Uri.parse('${AppConfig.authEndpoint}/upload');
    final request = http.MultipartRequest('POST', uri);

    if (kIsWeb) {
      final bytes = await imageFile.readAsBytes();
      request.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: imageFile.name),
      );
    } else {
      request.files.add(
        await http.MultipartFile.fromPath('file', imageFile.path),
      );
    }

    final response = await request.send();
    if (response.statusCode == 200) {
      final respStr = await response.stream.bytesToString();
      final data = jsonDecode(respStr);
      return data['url'];
    }
    return null;
  }

  Future<void> _selectDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate:
          fechaNacimiento ?? DateTime(now.year - 25, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
      helpText: 'Selecciona tu fecha de nacimiento',
      locale: const Locale('es', ''),
    );
    if (picked != null) {
      setState(() {
        fechaNacimiento = picked;
      });
    }
  }

  Future<void> _updateProfile() async {
    setState(() => mensaje = '');

    if (!_formKey.currentState!.validate()) {
      setState(
        () => mensaje =
            '❌ Faltan campos por llenar o hay errores en el formulario',
      );
      return;
    }

    // Validaciones adicionales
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

    if (!RegExp(r'^\d+$').hasMatch(_edadController.text.trim())) {
      setState(() => mensaje = '❌ La edad solo puede contener números');
      return;
    }

    final edad = int.tryParse(_edadController.text.trim());
    if (edad == null || edad < 13 || edad > 100) {
      setState(() => mensaje = '❌ La edad debe estar entre 13 y 100 años');
      return;
    }

    if (fechaNacimiento == null) {
      setState(() => mensaje = '❌ Selecciona la fecha de nacimiento');
      return;
    }

    setState(() => loading = true);

    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);

      // Subir nueva imagen si se seleccionó
      String? fotoUrl;
      if (_selectedImage != null) {
        fotoUrl = await _uploadImage(_selectedImage!);
        if (fotoUrl == null) {
          setState(() {
            mensaje = '❌ Error al subir la nueva foto';
            loading = false;
          });
          return;
        }
      }

      final response = await http.put(
        Uri.parse('${AppConfig.authEndpoint}/profile/${auth.id}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nombres': _nombresController.text.trim(),
          'apellidos': _apellidosController.text.trim(),
          'correo': _correoController.text.trim(),
          'edad': edad,
          'ubicacion': _ubicacionController.text.trim(),
          'genero': genero,
          'fecha_nacimiento': fechaNacimiento!.toIso8601String(),
          if (fotoUrl != null) 'foto_perfil': fotoUrl,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        // DEBUG: Verificar qué foto se está enviando al AuthProvider
        print('🔍 DEBUG edit_profile: fotoUrl recibida de upload: $fotoUrl');
        print(
          '🔍 DEBUG edit_profile: auth.fotoPerfilUrl actual: ${auth.fotoPerfilUrl}',
        );
        final fotoFinal = fotoUrl ?? auth.fotoPerfilUrl;
        print('🔍 DEBUG edit_profile: foto final a guardar: $fotoFinal');

        // Actualizar datos en el provider
        auth.updateUserData(
          nombres: _nombresController.text.trim(),
          apellidos: _apellidosController.text.trim(),
          correo: _correoController.text.trim(),
          edad: edad,
          ubicacion: _ubicacionController.text.trim(),
          genero: genero,
          fechaNacimiento: fechaNacimiento!,
          fotoPerfilUrl: fotoFinal,
        );

        print(
          '🔍 DEBUG edit_profile: AuthProvider actualizado. Nueva foto: ${auth.fotoPerfilUrl}',
        );

        setState(() {
          mensaje = '✅ Perfil actualizado exitosamente';
        });

        // Mostrar diálogo de éxito y regresar
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.purple, size: 28),
                SizedBox(width: 12),
                Text('¡Éxito!', style: TextStyle(color: Colors.purple)),
              ],
            ),
            content: Text('Tu perfil ha sido actualizado correctamente'),
            actions: [
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  Navigator.of(context).pop(); // Regresar a perfil
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFFB200D6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text('OK', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        );
      } else {
        setState(
          () => mensaje = data['message'] ?? '❌ Error al actualizar perfil',
        );
      }
    } catch (e) {
      setState(() => mensaje = '❌ No se pudo conectar al servidor');
    } finally {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFFFC1E3),
      appBar: AppBar(
        backgroundColor: const Color(0xFFB200D6),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Editar Perfil',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              // Header con foto actual/nueva
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 15,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Foto de perfil actual o nueva
                    Stack(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Color(0xFFB200D6).withOpacity(0.3),
                                blurRadius: 20,
                                offset: Offset(0, 8),
                              ),
                            ],
                          ),
                          child: CircleAvatar(
                            radius: 60,
                            backgroundColor: Colors.grey[100],
                            child: _selectedImage != null
                                ? FutureBuilder<Uint8List>(
                                    future: _selectedImage!.readAsBytes(),
                                    builder: (context, snapshot) {
                                      if (!snapshot.hasData) {
                                        return CircularProgressIndicator();
                                      }
                                      return ClipOval(
                                        child: Image.memory(
                                          snapshot.data!,
                                          width: 120,
                                          height: 120,
                                          fit: BoxFit.cover,
                                        ),
                                      );
                                    },
                                  )
                                : (auth.fotoPerfilUrl != null &&
                                      auth.fotoPerfilUrl!.isNotEmpty)
                                ? ClipOval(
                                    child: Image.network(
                                      auth.fotoPerfilUrl!,
                                      width: 120,
                                      height: 120,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) {
                                            return Icon(
                                              Icons.person,
                                              size: 60,
                                              color: Colors.grey[400],
                                            );
                                          },
                                    ),
                                  )
                                : Icon(
                                    Icons.person,
                                    size: 60,
                                    color: Colors.grey[400],
                                  ),
                          ),
                        ),
                        // Botón para cambiar foto
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: loading ? null : _pickImage,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Color(0xFFB200D6),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 3,
                                ),
                              ),
                              padding: EdgeInsets.all(8),
                              child: Icon(
                                Icons.camera_alt,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_selectedImage != null)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.purple.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.purple.withOpacity(0.3),
                          ),
                        ),
                        child: Text(
                          '📷 Nueva foto seleccionada',
                          style: TextStyle(
                            color: Colors.deepPurple,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Formulario
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 15,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      // Nombres
                      TextFormField(
                        controller: _nombresController,
                        decoration: _inputDecoration('Nombres'),
                        style: const TextStyle(color: Colors.black87),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Campo requerido';
                          }
                          if (!RegExp(
                            r'^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s]+$',
                          ).hasMatch(v.trim())) {
                            return 'Solo letras y espacios permitidos';
                          }
                          if (v.trim().length < 2) {
                            return 'Mínimo 2 caracteres';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Apellidos
                      TextFormField(
                        controller: _apellidosController,
                        decoration: _inputDecoration('Apellidos'),
                        style: const TextStyle(color: Colors.black87),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Campo requerido';
                          }
                          if (!RegExp(
                            r'^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s]+$',
                          ).hasMatch(v.trim())) {
                            return 'Solo letras y espacios permitidos';
                          }
                          if (v.trim().length < 2) {
                            return 'Mínimo 2 caracteres';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Correo (solo lectura)
                      TextFormField(
                        controller: _correoController,
                        decoration: _inputDecoration('Correo electrónico')
                            .copyWith(
                              suffixIcon: Icon(
                                Icons.lock,
                                color: Colors.grey[600],
                                size: 20,
                              ),
                            ),
                        style: const TextStyle(color: Colors.grey),
                        readOnly: true,
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Campo requerido';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Edad
                      TextFormField(
                        controller: _edadController,
                        decoration: _inputDecoration('Edad'),
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: Colors.black87),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Campo requerido';
                          }
                          if (!RegExp(r'^\d+$').hasMatch(v.trim())) {
                            return 'Solo números permitidos';
                          }
                          final edad = int.tryParse(v.trim());
                          if (edad == null || edad < 13 || edad > 100) {
                            return 'Edad entre 13 y 100 años';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Ubicación
                      TextFormField(
                        controller: _ubicacionController,
                        decoration: _inputDecoration('Ubicación'),
                        style: const TextStyle(color: Colors.black87),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Campo requerido'
                            : null,
                      ),
                      const SizedBox(height: 16),

                      // Género
                      DropdownButtonFormField<String>(
                        value: genero,
                        dropdownColor: Colors.deepPurple[200],
                        decoration: _inputDecoration('Género'),
                        items: const [
                          DropdownMenuItem(
                            value: 'Masculino',
                            child: Text('Masculino'),
                          ),
                          DropdownMenuItem(
                            value: 'Femenino',
                            child: Text('Femenino'),
                          ),
                          DropdownMenuItem(value: 'Otro', child: Text('Otro')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => genero = v);
                        },
                      ),
                      const SizedBox(height: 16),

                      // Fecha de nacimiento
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF800080),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          icon: const Icon(
                            Icons.calendar_today,
                            color: Colors.white,
                          ),
                          label: Text(
                            fechaNacimiento == null
                                ? 'Seleccionar Fecha de Nacimiento'
                                : 'Nacimiento: ${fechaNacimiento!.day}/${fechaNacimiento!.month}/${fechaNacimiento!.year}',
                            style: const TextStyle(color: Colors.white),
                          ),
                          onPressed: () => _selectDate(context),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Botón guardar cambios
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: loading ? null : _updateProfile,
                          icon: loading
                              ? SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Icon(Icons.save, color: Colors.white),
                          label: Text(
                            loading ? 'Guardando...' : 'Guardar Cambios',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFB200D6),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 4,
                          ),
                        ),
                      ),

                      if (mensaje.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Container(
                          padding: EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: mensaje.startsWith('✅')
                                ? Colors.purple.withOpacity(0.1)
                                : Colors.pink.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: mensaje.startsWith('✅')
                                  ? Colors.purple.withOpacity(0.3)
                                  : Colors.pink.withOpacity(0.3),
                            ),
                          ),
                          child: Text(
                            mensaje,
                            style: TextStyle(
                              color: mensaje.startsWith('✅')
                                  ? Colors.purple[800]
                                  : Colors.pink[800],
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Colors.grey[700]),
      filled: true,
      fillColor: Colors.grey[50],
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Colors.grey[300]!),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: Color(0xFFB200D6)),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.purpleAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.purpleAccent),
      ),
    );
  }
}

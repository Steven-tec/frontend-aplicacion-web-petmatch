import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:provider/provider.dart';
import 'auth_provider.dart';
import 'common_navbar.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'config.dart';

class PetRegisterPage extends StatefulWidget {
  const PetRegisterPage({super.key});

  @override
  State<PetRegisterPage> createState() => _PetRegisterPageState();
}

class _PetRegisterPageState extends State<PetRegisterPage> {
  final _formKey = GlobalKey<FormState>();
  String nombre = '';
  String edad = '';
  String estado = 'Soltero';
  // String ciudad = ''; // Removido - se obtiene del usuario
  String genero = '';
  String tipoAnimal = 'Perro';
  String mensaje = '';
  XFile? _selectedImage;

  final List<String> generos = ['Macho', 'Hembra', 'Otro'];
  final List<String> tipos = ['Perro', 'Gato', 'Ave', 'Otro'];

  Future<void> _pickImage() async {
    final picker = ImagePicker();

    // Mostrar opciones de fuente de imagen
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Seleccionar imagen'),
          content: const Text(
            '¿Desde dónde quieres seleccionar la foto de tu mascota?',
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
        // Validar formato de archivo
        final fileName = pickedFile.name.toLowerCase();
        final validExtensions = [
          '.jpg',
          '.jpeg',
          '.png',
          '.gif',
          '.bmp',
          '.webp',
        ];
        final isValidFormat = validExtensions.any(
          (ext) => fileName.endsWith(ext),
        );

        if (!isValidFormat) {
          setState(() {
            mensaje =
                '❌ Formato no válido. Usa: JPG, JPEG, PNG, GIF, BMP o WEBP';
          });
          return;
        }

        // Validar tamaño de archivo (máximo 5MB)
        final bytes = await pickedFile.readAsBytes();
        final fileSizeInMB = bytes.length / (1024 * 1024);

        if (fileSizeInMB > 5) {
          setState(() {
            mensaje = '❌ La imagen es muy grande. Máximo 5MB permitido';
          });
          return;
        }

        setState(() {
          _selectedImage = pickedFile;
          mensaje = '✅ Imagen seleccionada correctamente';
        });
      }
    } catch (e) {
      setState(() {
        mensaje = '❌ Error al seleccionar imagen: $e';
      });
    }
  }

  Future<String?> _uploadImage(XFile imageFile) async {
    try {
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
        return data['url'] ?? data['foto_url'];
      } else {
        final respStr = await response.stream.bytesToString();
        print('❌ Error response: $respStr'); // Debug
        try {
          final data = jsonDecode(respStr);
          setState(() {
            mensaje =
                '❌ Error al subir imagen: ${data['message'] ?? 'Error desconocido'}';
          });
        } catch (e) {
          setState(() {
            mensaje = '❌ Error al subir imagen. Código: ${response.statusCode}';
          });
        }
        return null;
      }
    } catch (e) {
      setState(() {
        mensaje = '❌ Error de conexión al subir imagen: $e';
      });
      return null;
    }
  }

  Future<void> _submit() async {
    // Validación completa de todos los campos obligatorios
    if (!_formKey.currentState!.validate()) {
      setState(() => mensaje = '❌ Completa todos los campos requeridos');
      return;
    }

    // Validar que se haya seleccionado un género
    if (genero.isEmpty) {
      setState(() => mensaje = '❌ Selecciona el género de la mascota');
      return;
    }

    // Validar que se haya seleccionado una foto (OBLIGATORIO)
    if (_selectedImage == null) {
      setState(() => mensaje = '❌ La foto de la mascota es obligatoria');
      return;
    }

    // Validar que el nombre no esté vacío (adicional)
    if (nombre.trim().isEmpty) {
      setState(() => mensaje = '❌ El nombre de la mascota es obligatorio');
      return;
    }

    // Validar que el nombre solo contenga letras y espacios
    if (!RegExp(r'^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s]+$').hasMatch(nombre.trim())) {
      setState(
        () => mensaje = '❌ El nombre solo puede contener letras y espacios',
      );
      return;
    }

    // Validar nombres de prueba o muy simples
    const nombresInvalidos = ['test', 'prueba', 'ejemplo', 'aaa', 'bbb', 'xxx'];
    if (nombresInvalidos.contains(nombre.trim().toLowerCase())) {
      setState(
        () => mensaje = '❌ Por favor ingresa un nombre real para tu mascota',
      );
      return;
    }

    // Validar que la edad sea válida
    final edadInt = int.tryParse(edad);
    if (edadInt == null || edadInt <= 0 || edadInt > 20) {
      setState(() => mensaje = '❌ Ingresa una edad válida (1-20 años)');
      return;
    }

    // Obtener la ubicación del usuario autenticado
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final ubicacionUsuario = auth.ubicacion;

    if (ubicacionUsuario == null || ubicacionUsuario.trim().isEmpty) {
      setState(
        () => mensaje = '❌ Error: No se encontró la ubicación del usuario',
      );
      return;
    }

    setState(() => mensaje = 'Subiendo foto y registrando mascota...');

    String? fotoUrl;
    try {
      // Subir la foto (obligatoria)
      fotoUrl = await _uploadImage(_selectedImage!);
      if (fotoUrl == null || fotoUrl.isEmpty) {
        setState(
          () => mensaje = '❌ Error al subir la foto. Inténtalo de nuevo',
        );
        return;
      }
    } catch (e) {
      setState(() => mensaje = '❌ Error al subir la foto: $e');
      return;
    }

    final idUsuario = Provider.of<AuthProvider>(context, listen: false).id;

    if (idUsuario == null) {
      setState(() => mensaje = '❌ Error: Usuario no autenticado');
      return;
    }

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.petEndpoint}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'nombre': nombre.trim(),
          'edad': edadInt,
          'tipo_animal': tipoAnimal,
          'sexo': genero,
          'ciudad': ubicacionUsuario.trim(), // Usar ubicación del usuario
          'foto_url': fotoUrl,
          'estado': estado,
          'id_usuario': idUsuario,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        setState(() => mensaje = '✅ Mascota registrada correctamente');
        _formKey.currentState?.reset();
        setState(() {
          _selectedImage = null;
          genero = '';
          tipoAnimal = 'Perro';
          estado = 'Soltero';
          nombre = '';
          edad = '';
          // ciudad removido - se obtiene automáticamente del usuario
        });

        // Esperar un momento para mostrar el mensaje y luego redirigir
        await Future.delayed(const Duration(seconds: 1));

        if (mounted) {
          Navigator.pushReplacementNamed(context, '/my_pets');
        }
      } else {
        final data = jsonDecode(response.body);
        setState(
          () => mensaje =
              '❌ Error: ${data['message'] ?? 'Error al registrar mascota'}',
        );
      }
    } catch (e) {
      setState(() => mensaje = '❌ Error de conexión: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF800080), // Fondo morado base
        ),
        child: Stack(
          children: [
            // Patitas de animales como fondo general
            Positioned.fill(
              child: CustomPaint(painter: BackgroundPawPrintsPainter()),
            ),
            // Contenido principal
            Column(
              children: [
                const CommonNavBar(currentPage: 'pet_register'),
                Expanded(
                  child: Center(
                    child: Container(
                      width: 600,
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF9C27B0), // Lila fuerte
                            Color(0xFFBA68C8), // Lila medio
                            Color(0xFFCE93D8), // Lila claro
                          ],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.15),
                            blurRadius: 10,
                          ),
                        ],
                        border: Border.all(
                          color: Colors.white.withOpacity(0.25),
                          width: 1.5,
                        ),
                      ),
                      child: Stack(
                        children: [
                          // Patitas de animales como fondo decorativo
                          Positioned.fill(
                            child: CustomPaint(painter: PawPrintsPainter()),
                          ),
                          // Contenido del formulario
                          Form(
                            key: _formKey,
                            child: SingleChildScrollView(
                              child: Column(
                                children: [
                                  Text(
                                    'Registra a tu Mascota',
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: Colors
                                          .white, // Blanco para contraste con lila fuerte
                                      shadows: [
                                        Shadow(
                                          color: Colors.black.withOpacity(0.3),
                                          blurRadius: 2,
                                          offset: Offset(1, 1),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.purple.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Colors.purple.withOpacity(0.3),
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.info_outline,
                                          color: Colors
                                              .white, // Blanco para contraste
                                          size: 20,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            'Todos los campos marcados con (*) son obligatorios.\nLa foto de tu mascota es requerida.\nLa ubicación se toma automáticamente de tu perfil.',
                                            style: TextStyle(
                                              color: Colors
                                                  .white, // Blanco para contraste
                                              fontSize: 14,
                                              height: 1.3,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  TextFormField(
                                    decoration: _inputDecoration(
                                      'Nombre de la mascota *',
                                    ),
                                    style: const TextStyle(
                                      color: Colors.white,
                                    ), // Blanco para contraste
                                    onChanged: (v) => nombre = v,
                                    inputFormatters: [
                                      // Solo permitir letras, espacios y algunos caracteres latinos
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s]'),
                                      ),
                                    ],
                                    validator: (v) {
                                      if (v == null || v.trim().isEmpty) {
                                        return 'El nombre de la mascota es obligatorio';
                                      }
                                      if (v.trim().length < 2) {
                                        return 'El nombre debe tener al menos 2 caracteres';
                                      }
                                      if (v.trim().length > 30) {
                                        return 'El nombre no puede tener más de 30 caracteres';
                                      }
                                      // Verificar que solo contenga letras y espacios
                                      if (!RegExp(
                                        r'^[a-zA-ZáéíóúÁÉÍÓÚñÑüÜ\s]+$',
                                      ).hasMatch(v.trim())) {
                                        return 'Solo se permiten letras y espacios';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    decoration: _inputDecoration(
                                      'Edad en años (1-20) *',
                                    ),
                                    keyboardType: TextInputType.number,
                                    style: const TextStyle(
                                      color: Colors.white,
                                    ), // Blanco para contraste
                                    inputFormatters: [
                                      // Solo permitir números
                                      FilteringTextInputFormatter.digitsOnly,
                                      // Limitar a máximo 2 dígitos
                                      LengthLimitingTextInputFormatter(2),
                                    ],
                                    onChanged: (v) => edad = v,
                                    validator: (v) {
                                      if (v == null || v.trim().isEmpty) {
                                        return 'La edad es obligatoria';
                                      }
                                      final edadInt = int.tryParse(v);
                                      if (edadInt == null) {
                                        return 'Solo se permiten números';
                                      }
                                      if (edadInt <= 0) {
                                        return 'La edad debe ser mayor a 0';
                                      }
                                      if (edadInt > 20) {
                                        return 'Edad máxima: 20 años';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                  Row(
                                    children: [
                                      const Text(
                                        'Estado:',
                                        style: TextStyle(
                                          color: Colors
                                              .white, // Blanco para contraste
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      ChoiceChip(
                                        label: const Text('Soltero'),
                                        selected: estado == 'Soltero',
                                        selectedColor: Colors.purple,
                                        onSelected: (_) =>
                                            setState(() => estado = 'Soltero'),
                                        labelStyle: TextStyle(
                                          color: estado == 'Soltero'
                                              ? Colors.white
                                              : Colors.purple,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      ChoiceChip(
                                        label: const Text('Buscando pareja'),
                                        selected: estado == 'Buscando pareja',
                                        selectedColor: Colors.purple,
                                        onSelected: (_) => setState(
                                          () => estado = 'Buscando pareja',
                                        ),
                                        labelStyle: TextStyle(
                                          color: estado == 'Buscando pareja'
                                              ? Colors.white
                                              : Colors.purple,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  // Campo informativo de ubicación (auto-obtenida del usuario)
                                  Consumer<AuthProvider>(
                                    builder: (context, auth, child) {
                                      return Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: Colors.purple.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: Colors.purple.withOpacity(
                                              0.3,
                                            ),
                                            width: 1.5,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.location_on,
                                              color: Colors.purple,
                                              size: 24,
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'Ubicación de la mascota',
                                                    style: TextStyle(
                                                      color: Colors
                                                          .white, // Blanco para contraste
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    auth.ubicacion ??
                                                        'No especificada',
                                                    style: TextStyle(
                                                      color: Colors
                                                          .white70, // Blanco semi-transparente
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    'Se usa automáticamente tu ubicación',
                                                    style: TextStyle(
                                                      color: Colors
                                                          .white60, // Blanco más sutil
                                                      fontSize: 13,
                                                      fontStyle:
                                                          FontStyle.italic,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                  DropdownButtonFormField<String>(
                                    value: genero.isEmpty ? null : genero,
                                    decoration: _inputDecoration('Género *'),
                                    dropdownColor: Colors.deepPurple[200],
                                    items: generos
                                        .map(
                                          (g) => DropdownMenuItem(
                                            value: g,
                                            child: Text(g),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (v) =>
                                        setState(() => genero = v ?? ''),
                                    validator: (v) => v == null || v.isEmpty
                                        ? 'Selecciona el género de la mascota'
                                        : null,
                                  ),
                                  const SizedBox(height: 14),
                                  DropdownButtonFormField<String>(
                                    value: tipoAnimal,
                                    decoration: _inputDecoration(
                                      'Tipo de Animal',
                                    ),
                                    dropdownColor: Colors.deepPurple[200],
                                    items: tipos
                                        .map(
                                          (t) => DropdownMenuItem(
                                            value: t,
                                            child: Text(t),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (v) => setState(
                                      () => tipoAnimal = v ?? 'Perro',
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                  // Botón para subir foto
                                  Center(
                                    child: Column(
                                      children: [
                                        ElevatedButton.icon(
                                          onPressed: _pickImage,
                                          icon: const Icon(Icons.photo_camera),
                                          label: Text(
                                            _selectedImage == null
                                                ? 'Subir Foto de la Mascota *'
                                                : 'Cambiar Foto',
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                _selectedImage == null
                                                ? Colors.purple
                                                : Colors.purple,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 24,
                                              vertical: 12,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Formatos permitidos: JPG, PNG, GIF, BMP, WEBP\nTamaño máximo: 5MB\n* Campo obligatorio',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: Colors.white.withOpacity(
                                              0.7,
                                            ),
                                            fontSize: 12,
                                            height: 1.3,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  const SizedBox(height: 20),

                                  // Previsualización de la imagen (más grande y profesional)
                                  if (_selectedImage != null)
                                    Container(
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: Colors.white.withOpacity(0.3),
                                          width: 1,
                                        ),
                                      ),
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        children: [
                                          Text(
                                            'Vista previa de la foto',
                                            style: TextStyle(
                                              color: Colors.white.withOpacity(
                                                0.9,
                                              ),
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          FutureBuilder<Uint8List>(
                                            future: _selectedImage!
                                                .readAsBytes(),
                                            builder: (context, snapshot) {
                                              if (!snapshot.hasData) {
                                                return Container(
                                                  width: 200,
                                                  height: 200,
                                                  decoration: BoxDecoration(
                                                    color: Colors.white
                                                        .withOpacity(0.1),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          12,
                                                        ),
                                                  ),
                                                  child: const Center(
                                                    child: CircularProgressIndicator(
                                                      valueColor:
                                                          AlwaysStoppedAnimation<
                                                            Color
                                                          >(Colors.white),
                                                    ),
                                                  ),
                                                );
                                              }
                                              return Container(
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: Colors.black
                                                          .withOpacity(0.3),
                                                      blurRadius: 10,
                                                      offset: const Offset(
                                                        0,
                                                        4,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                child: ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  child: Image.memory(
                                                    snapshot.data!,
                                                    width: 200,
                                                    height: 200,
                                                    fit: BoxFit.cover,
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                          const SizedBox(height: 12),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                Icons.check_circle,
                                                color: Colors.purple,
                                                size: 20,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                'Foto seleccionada correctamente',
                                                style: TextStyle(
                                                  color: Colors.purple,
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  const SizedBox(height: 22),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: _submit,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.purple,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 16,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                      ),
                                      child: const Text(
                                        'Registrar Mascota',
                                        style: TextStyle(
                                          color: Colors
                                              .white, // Texto blanco para mejor contraste
                                          fontWeight: FontWeight.bold,
                                          fontSize: 18,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (mensaje.isNotEmpty) ...[
                                    const SizedBox(height: 16),
                                    Text(
                                      mensaje,
                                      style: const TextStyle(
                                        color: Colors
                                            .white, // Blanco para contraste con lila fuerte
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      textAlign: TextAlign.center,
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
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white), // Blanco para labels
      filled: true,
      fillColor: Colors.white.withOpacity(0.08),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.white54),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Colors.white),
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

// Clase para dibujar patitas de animales como fondo decorativo
class PawPrintsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Color(0xFFFFFFFF)
          .withOpacity(0.08) // Blanco muy sutil
      ..style = PaintingStyle.fill;

    // Dibujar múltiples patitas distribuidas por el fondo
    final pawPositions = [
      Offset(size.width * 0.1, size.height * 0.15),
      Offset(size.width * 0.85, size.height * 0.25),
      Offset(size.width * 0.2, size.height * 0.6),
      Offset(size.width * 0.75, size.height * 0.7),
      Offset(size.width * 0.9, size.height * 0.9),
      Offset(size.width * 0.05, size.height * 0.85),
      Offset(size.width * 0.45, size.height * 0.1),
      Offset(size.width * 0.6, size.height * 0.45),
    ];

    for (final position in pawPositions) {
      _drawPawPrint(canvas, paint, position);
    }
  }

  void _drawPawPrint(Canvas canvas, Paint paint, Offset center) {
    final double pawSize = 20.0;

    // Dibujar la almohadilla principal (más grande)
    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: pawSize * 0.8,
        height: pawSize * 1.2,
      ),
      paint,
    );

    // Dibujar los 4 deditos alrededor
    final toePositions = [
      Offset(
        center.dx - pawSize * 0.4,
        center.dy - pawSize * 0.7,
      ), // Izquierda arriba
      Offset(
        center.dx - pawSize * 0.1,
        center.dy - pawSize * 0.9,
      ), // Centro izquierda arriba
      Offset(
        center.dx + pawSize * 0.1,
        center.dy - pawSize * 0.9,
      ), // Centro derecha arriba
      Offset(
        center.dx + pawSize * 0.4,
        center.dy - pawSize * 0.7,
      ), // Derecha arriba
    ];

    for (final toePos in toePositions) {
      canvas.drawOval(
        Rect.fromCenter(
          center: toePos,
          width: pawSize * 0.25,
          height: pawSize * 0.35,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

// Clase para dibujar patitas de animales en el fondo general de la página
class BackgroundPawPrintsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Color(0xFFFFFFFF)
          .withOpacity(0.05) // Blanco muy sutil para el fondo
      ..style = PaintingStyle.fill;

    // Crear un patrón más distribuido de patitas por toda la pantalla
    final pawPositions = <Offset>[];

    // Generar patitas en un patrón regular distribuido
    for (double x = 50; x < size.width; x += 120) {
      for (double y = 80; y < size.height; y += 150) {
        // Agregar un poco de variación aleatoria en la posición
        pawPositions.add(
          Offset(
            x + (x % 40) - 20, // Pequeña variación horizontal
            y + (y % 30) - 15, // Pequeña variación vertical
          ),
        );
      }
    }

    // Dibujar todas las patitas
    for (final position in pawPositions) {
      _drawBackgroundPaw(canvas, paint, position);
    }
  }

  void _drawBackgroundPaw(Canvas canvas, Paint paint, Offset center) {
    final double pawSize = 25.0; // Patitas un poco más grandes para el fondo

    // Dibujar la almohadilla principal (más grande)
    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: pawSize * 0.9,
        height: pawSize * 1.3,
      ),
      paint,
    );

    // Dibujar los 4 deditos alrededor
    final toePositions = [
      Offset(
        center.dx - pawSize * 0.45,
        center.dy - pawSize * 0.8,
      ), // Izquierda arriba
      Offset(
        center.dx - pawSize * 0.15,
        center.dy - pawSize * 1.0,
      ), // Centro izquierda arriba
      Offset(
        center.dx + pawSize * 0.15,
        center.dy - pawSize * 1.0,
      ), // Centro derecha arriba
      Offset(
        center.dx + pawSize * 0.45,
        center.dy - pawSize * 0.8,
      ), // Derecha arriba
    ];

    for (final toePos in toePositions) {
      canvas.drawOval(
        Rect.fromCenter(
          center: toePos,
          width: pawSize * 0.3,
          height: pawSize * 0.4,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

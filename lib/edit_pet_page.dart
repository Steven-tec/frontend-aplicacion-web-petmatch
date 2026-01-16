import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'auth_provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import 'config.dart';

class EditPetPage extends StatefulWidget {
  final Map<String, dynamic> pet;

  const EditPetPage({super.key, required this.pet});

  @override
  State<EditPetPage> createState() => _EditPetPageState();
}

class _EditPetPageState extends State<EditPetPage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nombreController;
  late TextEditingController _edadController;
  late TextEditingController _ciudadController;

  String? _tipoAnimal;
  String? _sexo;
  String? _estado;
  XFile? _selectedImage;
  Uint8List? _imageBytes;
  bool _loading = false;
  String _mensaje = '';

  final List<String> _tiposAnimales = [
    'Perro',
    'Gato',
    'Ave',
    'Reptil',
    'Pez',
    'Roedor',
    'Otro',
  ];

  final List<String> _sexos = ['Macho', 'Hembra'];

  final List<String> _estados = ['Soltero', 'Buscando pareja', 'No disponible'];

  @override
  void initState() {
    super.initState();
    _initializeControllers();
  }

  void _initializeControllers() {
    _nombreController = TextEditingController(text: widget.pet['nombre'] ?? '');
    _edadController = TextEditingController(
      text: widget.pet['edad']?.toString() ?? '',
    );
    _ciudadController = TextEditingController(text: widget.pet['ciudad'] ?? '');

    _tipoAnimal = widget.pet['tipo_animal'];
    _sexo = widget.pet['sexo'];
    _estado = widget.pet['estado'] ?? 'Soltero';
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _edadController.dispose();
    _ciudadController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 80,
      );

      if (image != null) {
        final bytes = await image.readAsBytes();
        setState(() {
          _selectedImage = image;
          _imageBytes = bytes;
        });
      }
    } catch (e) {
      setState(() {
        _mensaje = '❌ Error al seleccionar imagen: $e';
      });
    }
  }

  Future<void> _updatePet() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _mensaje = '';
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      // Preparar datos de la mascota
      final petData = {
        'id': widget.pet['id'],
        'nombre': _nombreController.text.trim(),
        'edad': int.parse(_edadController.text),
        'tipo_animal': _tipoAnimal,
        'sexo': _sexo,
        'ciudad': _ciudadController.text.trim(),
        'estado': _estado,
        'id_usuario': authProvider.id,
      };

      // Si hay nueva imagen, subirla primero
      String? fotoUrl = widget.pet['foto_url'];

      if (_selectedImage != null && _imageBytes != null) {
        final uploadResponse = await _uploadImage();
        if (uploadResponse != null) {
          fotoUrl = uploadResponse;
        } else {
          setState(() {
            _loading = false;
            _mensaje = '❌ Error al subir la imagen';
          });
          return;
        }
      }

      petData['foto_url'] = fotoUrl;

      // Actualizar mascota
      final response = await http.put(
        Uri.parse('${AppConfig.petEndpoint}/update'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(petData),
      );

      final responseData = jsonDecode(response.body);

      if (response.statusCode == 200 && responseData['success']) {
        setState(() {
          _mensaje = '✅ Mascota actualizada exitosamente';
        });

        // Esperar un momento y volver a la página anterior
        await Future.delayed(const Duration(seconds: 2));
        if (mounted) {
          Navigator.pop(context, true); // true indica que se actualizó
        }
      } else {
        setState(() {
          _mensaje = '❌ ${responseData['message'] ?? 'Error al actualizar'}';
        });
      }
    } catch (e) {
      setState(() {
        _mensaje = '❌ Error de conexión: $e';
      });
    } finally {
      setState(() {
        _loading = false;
      });
    }
  }

  Future<String?> _uploadImage() async {
    if (_selectedImage == null || _imageBytes == null) return null;

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${AppConfig.authEndpoint}/upload'),
      );

      request.fields['userId'] = authProvider.id.toString();
      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          _imageBytes!,
          filename: 'pet_${DateTime.now().millisecondsSinceEpoch}.jpg',
        ),
      );

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        if (responseData['success']) {
          return responseData['url'] ??
              responseData['fileUrl']; // ✅ Compatibilidad con ambos nombres
        }
      }

      // Si hay error en la respuesta, mostrar detalles
      final errorData = jsonDecode(response.body);
      print(
        '❌ Error al subir imagen: ${errorData['message'] ?? 'Error desconocido'}',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Error al subir imagen: ${errorData['message'] ?? 'Error desconocido'}',
          ),
        ),
      );
      return null;
    } catch (e) {
      print('❌ Error de conexión: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error de conexión al subir imagen: $e')),
      );
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text(
          'Editar Mascota',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF800080),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Imagen actual/nueva
                _buildImageSection(),
                const SizedBox(height: 24),

                // Campos del formulario
                _buildFormFields(),
                const SizedBox(height: 32),

                // Botones
                _buildActionButtons(),

                // Mensaje de estado
                if (_mensaje.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _buildMessageCard(),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImageSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'Foto de la mascota',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF800080),
            ),
          ),
          const SizedBox(height: 16),

          GestureDetector(
            onTap: _pickImage,
            child: Container(
              height: 200,
              width: 200,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFF800080), width: 2),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: _imageBytes != null
                    ? Image.memory(_imageBytes!, fit: BoxFit.cover)
                    : widget.pet['foto_url'] != null
                    ? Image.network(
                        widget.pet['foto_url'],
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            _buildPlaceholderImage(),
                      )
                    : _buildPlaceholderImage(),
              ),
            ),
          ),

          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: _pickImage,
            icon: const Icon(Icons.camera_alt, color: Color(0xFF800080)),
            label: const Text(
              'Cambiar foto',
              style: TextStyle(color: Color(0xFF800080)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderImage() {
    return Container(
      color: Colors.grey[200],
      child: const Icon(Icons.pets, size: 60, color: Colors.grey),
    );
  }

  Widget _buildFormFields() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Nombre
          TextFormField(
            controller: _nombreController,
            decoration: InputDecoration(
              labelText: 'Nombre *',
              prefixIcon: const Icon(Icons.pets, color: Color(0xFF800080)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF800080),
                  width: 2,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'El nombre es obligatorio';
              }
              if (value.trim().length < 2) {
                return 'El nombre debe tener al menos 2 caracteres';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Edad
          TextFormField(
            controller: _edadController,
            decoration: InputDecoration(
              labelText: 'Edad (años) *',
              prefixIcon: const Icon(Icons.cake, color: Color(0xFF800080)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF800080),
                  width: 2,
                ),
              ),
            ),
            keyboardType: TextInputType.number,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'La edad es obligatoria';
              }
              final edad = int.tryParse(value);
              if (edad == null || edad <= 0 || edad > 30) {
                return 'Ingresa una edad válida (1-30 años)';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Tipo de animal
          DropdownButtonFormField<String>(
            value: _tipoAnimal,
            decoration: InputDecoration(
              labelText: 'Tipo de animal *',
              prefixIcon: const Icon(Icons.category, color: Color(0xFF800080)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF800080),
                  width: 2,
                ),
              ),
            ),
            items: _tiposAnimales.map((tipo) {
              return DropdownMenuItem(value: tipo, child: Text(tipo));
            }).toList(),
            onChanged: (value) {
              setState(() {
                _tipoAnimal = value;
              });
            },
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Selecciona el tipo de animal';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Sexo
          DropdownButtonFormField<String>(
            value: _sexo,
            decoration: InputDecoration(
              labelText: 'Sexo *',
              prefixIcon: const Icon(Icons.male, color: Color(0xFF800080)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF800080),
                  width: 2,
                ),
              ),
            ),
            items: _sexos.map((sexo) {
              return DropdownMenuItem(value: sexo, child: Text(sexo));
            }).toList(),
            onChanged: (value) {
              setState(() {
                _sexo = value;
              });
            },
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Selecciona el sexo';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Ciudad
          TextFormField(
            controller: _ciudadController,
            decoration: InputDecoration(
              labelText: 'Ciudad *',
              prefixIcon: const Icon(
                Icons.location_city,
                color: Color(0xFF800080),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF800080),
                  width: 2,
                ),
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'La ciudad es obligatoria';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Estado
          DropdownButtonFormField<String>(
            value: _estado,
            decoration: InputDecoration(
              labelText: 'Estado de relación',
              prefixIcon: const Icon(Icons.favorite, color: Color(0xFF800080)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF800080),
                  width: 2,
                ),
              ),
            ),
            items: _estados.map((estado) {
              return DropdownMenuItem(value: estado, child: Text(estado));
            }).toList(),
            onChanged: (value) {
              setState(() {
                _estado = value;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _loading ? null : () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: const BorderSide(color: Color(0xFF800080)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Cancelar',
              style: TextStyle(
                color: Color(0xFF800080),
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: ElevatedButton(
            onPressed: _loading ? null : _updatePet,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF800080),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _loading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Text(
                    'Actualizar',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildMessageCard() {
    final isError = _mensaje.startsWith('❌');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isError ? Colors.purple[50] : Colors.purple[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isError ? Colors.purple[200]! : Colors.purple[200]!,
        ),
      ),
      child: Text(
        _mensaje,
        style: TextStyle(
          color: isError ? Colors.purple[800] : Colors.purple[800],
          fontWeight: FontWeight.w500,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}

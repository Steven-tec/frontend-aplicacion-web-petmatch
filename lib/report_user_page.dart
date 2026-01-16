import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'auth_provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'config.dart';

class ReportUserPage extends StatefulWidget {
  final int reportedUserId;
  final String reportedUserName;
  final int? reportedPetId;
  final String? reportedPetName;

  const ReportUserPage({
    super.key,
    required this.reportedUserId,
    required this.reportedUserName,
    this.reportedPetId,
    this.reportedPetName,
  });

  @override
  State<ReportUserPage> createState() => _ReportUserPageState();
}

class _ReportUserPageState extends State<ReportUserPage> {
  final _formKey = GlobalKey<FormState>();

  String? _selectedReportType;
  final TextEditingController _reasonController = TextEditingController();
  final TextEditingController _detailsController = TextEditingController();

  bool _loading = false;
  String _message = '';
  Map<String, dynamic>? _userInfo;

  final Map<String, String> _reportTypes = {
    'inappropriate_content': 'Contenido inapropiado',
    'fake_profile': 'Perfil falso',
    'harassment': 'Acoso o comportamiento ofensivo',
    'spam': 'Spam o publicidad no deseada',
    'offensive_behavior': 'Comportamiento ofensivo',
    'inappropriate_pet_image': 'Imagen inapropiada de mascota',
    'other': 'Otro motivo',
  };

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  Future<void> _loadUserInfo() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final response = await http.get(
        Uri.parse(
          '${AppConfig.authEndpoint}/search?user_id=${widget.reportedUserId}',
        ),
        headers: authProvider.headers,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] &&
            data['users'] != null &&
            data['users'].isNotEmpty) {
          setState(() {
            _userInfo = data['users'][0];
          });
        }
      }
    } catch (e) {
      print('❌ Error cargando info del usuario: $e');
    }
  }

  @override
  void dispose() {
    _reasonController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  // Método para sanitizar y validar texto de entrada
  String _sanitizeInput(String input) {
    // Remover caracteres peligrosos y conservar solo caracteres seguros
    String result = input;

    // Remover caracteres HTML/JS peligrosos uno por uno
    result = result.replaceAll('<', '');
    result = result.replaceAll('>', '');
    result = result.replaceAll('&', '');
    result = result.replaceAll('"', '');
    result = result.replaceAll("'", '');
    result = result.replaceAll('`', '');

    // Remover caracteres de control
    result = result.replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '');

    // Remover palabras SQL peligrosas
    result = result.replaceAll(
      RegExp(
        r'(--|\/\*|\*\/|;|union|select|insert|update|delete|drop|create|alter)',
        caseSensitive: false,
      ),
      '',
    );

    return result.trim();
  }

  // Validador para campos de texto
  String? _validateTextInput(
    String? value,
    String fieldName, {
    int minLength = 3,
    int maxLength = 500,
  }) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName es obligatorio';
    }

    final sanitized = _sanitizeInput(value);
    if (sanitized.length < minLength) {
      return '$fieldName debe tener al menos $minLength caracteres';
    }

    if (sanitized.length > maxLength) {
      return '$fieldName no puede exceder $maxLength caracteres';
    }

    // Verificar que no sea solo espacios o caracteres especiales
    if (RegExp(r'^[\s\-_\.]*$').hasMatch(sanitized)) {
      return '$fieldName debe contener texto válido';
    }

    return null;
  }

  Future<void> _submitReport() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _message = '';
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      // Sanitizar entradas antes de enviar
      final sanitizedReason = _sanitizeInput(_reasonController.text);
      final sanitizedDetails = _sanitizeInput(_detailsController.text);

      // Validación adicional de longitud después de sanitización
      if (sanitizedReason.length < 3) {
        setState(() {
          _message = '❌ La razón debe tener al menos 3 caracteres válidos';
          _loading = false;
        });
        return;
      }

      final response = await http.post(
        Uri.parse('${AppConfig.reportEndpoint}/report-user'),
        headers: {
          'Content-Type': 'application/json',
          ...authProvider.headers, // Incluir headers de autenticación
        },
        body: jsonEncode({
          'reporter_id': authProvider.id,
          'reported_user_id': widget.reportedUserId,
          'reported_pet_id': widget.reportedPetId,
          'report_type': _selectedReportType,
          'reason': sanitizedReason,
          'additional_details': sanitizedDetails.isNotEmpty
              ? sanitizedDetails
              : null,
        }),
      );

      print('📤 Enviando reporte:');
      print('   Reporter ID: ${authProvider.id}');
      print('   Reported User ID: ${widget.reportedUserId}');
      print('   Report Type: $_selectedReportType');
      print('   Response Status: ${response.statusCode}');

      final responseData = jsonDecode(response.body);
      print('📥 Response: $responseData');

      if (response.statusCode == 200 && responseData['success']) {
        setState(() {
          _message =
              '✅ Reporte enviado exitosamente. Nuestro equipo lo revisará pronto.';
        });

        // Esperar un momento y cerrar la página
        await Future.delayed(const Duration(seconds: 3));
        if (mounted) {
          Navigator.pop(context, true);
        }
      } else {
        setState(() {
          _message =
              '❌ ${responseData['message'] ?? 'Error al enviar el reporte'}';
        });
      }
    } catch (e) {
      print('❌ Error al enviar reporte: $e');
      setState(() {
        _message = '❌ Error de conexión: No se pudo enviar el reporte';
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
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text(
          'Reportar Usuario',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.purple[600],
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
                // Información del usuario reportado
                _buildUserInfoCard(),
                const SizedBox(height: 24),

                // Formulario de reporte
                _buildReportForm(),
                const SizedBox(height: 32),

                // Botones de acción
                _buildActionButtons(),

                // Mensaje de estado
                if (_message.isNotEmpty) ...[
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

  Widget _buildUserInfoCard() {
    final String? photoUrl = _userInfo?['foto_perfil_url'];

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
          // Avatar del usuario reportado
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Color(0xFFB200E0), Color(0xFF800080)],
              ),
            ),
            child: ClipOval(
              child: Image.network(
                photoUrl != null && photoUrl.isNotEmpty
                    ? photoUrl
                    : AppConfig.defaultProfileImageUrl,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      strokeWidth: 2,
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  // Si falla la imagen de red, intentar con la imagen local
                  return ClipOval(
                    child: Image.asset(
                      AppConfig.localDefaultImage,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        // Si también falla la imagen local, mostrar letra
                        return Center(
                          child: Text(
                            widget.reportedUserName.isNotEmpty
                                ? widget.reportedUserName[0].toUpperCase()
                                : 'U',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 32,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text(
            'Reportando a:',
            style: TextStyle(fontSize: 14, color: Colors.grey[600]),
          ),
          const SizedBox(height: 4),

          Text(
            widget.reportedUserName,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),

          if (widget.reportedPetName != null) ...[
            const SizedBox(height: 8),
            Text(
              'Mascota: ${widget.reportedPetName}',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
          ],

          const SizedBox(height: 12),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.red[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.red[200]!),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.warning, size: 16, color: Colors.red[700]),
                SizedBox(width: 4),
                Text(
                  'Usuario ID: ${widget.reportedUserId}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.red[700],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportForm() {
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Motivo del reporte',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          const SizedBox(height: 16),

          // Tipo de reporte
          DropdownButtonFormField<String>(
            value: _selectedReportType,
            decoration: InputDecoration(
              labelText: 'Selecciona el motivo *',
              prefixIcon: Icon(Icons.report, color: Colors.purple[600]),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.purple[600]!, width: 2),
              ),
            ),
            items: _reportTypes.entries.map((entry) {
              return DropdownMenuItem(
                value: entry.key,
                child: Text(entry.value),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _selectedReportType = value;
              });
            },
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Selecciona un motivo';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Razón específica
          TextFormField(
            controller: _reasonController,
            decoration: InputDecoration(
              labelText: 'Describe el problema *',
              prefixIcon: Icon(Icons.description, color: Colors.purple[600]),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.purple[600]!, width: 2),
              ),
              hintText: 'Explica brevemente qué ocurrió...',
              counterText: '${_reasonController.text.length}/500',
            ),
            maxLines: 3,
            maxLength: 500,
            onChanged: (value) =>
                setState(() {}), // Para actualizar el contador
            validator: (value) => _validateTextInput(
              value,
              'La descripción del problema',
              minLength: 10,
              maxLength: 500,
            ),
          ),
          const SizedBox(height: 16),

          // Detalles adicionales
          TextFormField(
            controller: _detailsController,
            decoration: InputDecoration(
              labelText: 'Detalles adicionales (opcional)',
              prefixIcon: Icon(Icons.notes, color: Colors.purple[600]),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.purple[600]!, width: 2),
              ),
              hintText: 'Información adicional que consideres relevante...',
              counterText: '${_detailsController.text.length}/1000',
            ),
            maxLines: 4,
            maxLength: 1000,
            onChanged: (value) =>
                setState(() {}), // Para actualizar el contador
            validator: (value) {
              if (value != null && value.trim().isNotEmpty) {
                return _validateTextInput(
                  value,
                  'Los detalles adicionales',
                  minLength: 5,
                  maxLength: 1000,
                );
              }
              return null; // Campo opcional
            },
          ),
          const SizedBox(height: 16),

          // Nota informativa
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.pink[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.pink[200]!),
            ),
            child: Row(
              children: [
                Icon(Icons.info, color: Colors.pink, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tu reporte será revisado por nuestro equipo. Los reportes falsos pueden resultar en restricciones a tu cuenta.',
                    style: TextStyle(fontSize: 12, color: Colors.pink[800]),
                  ),
                ),
              ],
            ),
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
              side: BorderSide(color: Colors.grey[400]!),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Cancelar',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: ElevatedButton(
            onPressed: _loading ? null : _submitReport,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.purple[600],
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
                    'Enviar Reporte',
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
    final isError = _message.startsWith('❌');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isError ? Colors.pink[50] : Colors.purple[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isError ? Colors.pink[200]! : Colors.purple[200]!,
        ),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error : Icons.check_circle,
            color: isError ? Colors.pink[700] : Colors.deepPurple,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _message,
              style: TextStyle(
                color: isError ? Colors.pink[800] : Colors.purple[800],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

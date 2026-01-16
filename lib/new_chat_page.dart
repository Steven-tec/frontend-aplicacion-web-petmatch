import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'auth_provider.dart';
import 'common_navbar.dart';
import 'config.dart';

class NewChatPage extends StatefulWidget {
  const NewChatPage({super.key});

  @override
  State<NewChatPage> createState() => _NewChatPageState();
}

class _NewChatPageState extends State<NewChatPage> {
  List<Map<String, dynamic>> usuarios = [];
  bool isLoading = true;
  String mensaje = '';

  // Variables para estado en línea
  Map<int, DateTime?> _usersLastSeen = {};
  Timer? _onlineStatusTimer;

  @override
  void initState() {
    super.initState();
    _loadUsers();
    _startOnlineStatusTimer();
  }

  @override
  void dispose() {
    _onlineStatusTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() {
      isLoading = true;
      mensaje = '';
    });

    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final myId = auth.id;

      if (myId == null) {
        setState(() {
          mensaje = 'Error: Usuario no autenticado';
          isLoading = false;
        });
        return;
      }

      final response = await http.get(
        Uri.parse('${AppConfig.authEndpoint}/users'),
        headers: auth.headers,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success']) {
          // Filtrar usuarios para no incluir al usuario actual
          final allUsers = List<Map<String, dynamic>>.from(data['usuarios']);
          final filteredUsers = allUsers
              .where((user) => user['id'] != myId)
              .toList();

          setState(() {
            usuarios = filteredUsers;
            isLoading = false;
          });
        } else {
          setState(() {
            mensaje = 'Error al cargar usuarios: ${data['message']}';
            isLoading = false;
          });
        }
      } else {
        setState(() {
          mensaje = 'Error de conexión con el servidor';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        mensaje = 'Error: $e';
        isLoading = false;
      });
    }
  }

  void _startOnlineStatusTimer() {
    _onlineStatusTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _fetchUsersOnlineStatus();
    });
    // Cargar estado inicial inmediatamente
    _fetchUsersOnlineStatus();
  }

  Future<void> _fetchUsersOnlineStatus() async {
    print(
      '🔄 NEW CHAT - Actualizando estado online de ${usuarios.length} usuarios',
    );
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);

      for (var user in usuarios) {
        final userId = user['id'];
        print('🔄 NEW CHAT - Consultando usuario $userId (${user['nombres']})');
        final response = await http.get(
          Uri.parse('${AppConfig.authEndpoint}/user/$userId'),
          headers: auth.headers,
        );

        print('🔄 NEW CHAT - Usuario $userId: status=${response.statusCode}');
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data['success'] && data['user'] != null) {
            final ultimaConexion = data['user']['ultima_conexion'];
            print(
              '🔄 NEW CHAT - Usuario $userId: ultima_conexion=$ultimaConexion',
            );
            if (ultimaConexion != null) {
              _usersLastSeen[userId] = DateTime.parse(ultimaConexion);
            }
          }
        }
      }

      print('🔄 NEW CHAT - Datos guardados: $_usersLastSeen');
      if (mounted) {
        setState(() {});
        print('🔄 NEW CHAT - setState ejecutado');
      }
    } catch (e) {
      print('🔄 Error actualizando estado online: $e');
    }
  }

  bool _isUserCurrentlyOnline(int userId) {
    final lastSeen = _usersLastSeen[userId];
    print('🟢 NEW CHAT - Verificando usuario $userId: lastSeen=$lastSeen');

    if (lastSeen == null) {
      print('🟢 NEW CHAT - Usuario $userId: NO HAY DATOS, devolviendo FALSE');
      return false;
    }

    final now = DateTime.now().toUtc();
    final difference = now.difference(lastSeen);
    final isOnline = difference.inMinutes < 2;

    print(
      '🟢 NEW CHAT - Usuario $userId: diferencia=${difference.inMinutes} min, online=$isOnline',
    );
    return isOnline;
  }

  Future<void> _startChat(Map<String, dynamic> usuario) async {
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final myId = auth.id;

      print('📱 Iniciando chat. Mi ID: $myId, Usuario ID: ${usuario['id']}');
      print('📱 Headers: ${auth.headers}');

      if (myId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error: Usuario no autenticado'),
            backgroundColor: Colors.purple,
          ),
        );
        return;
      }

      // Crear o obtener chat
      final response = await http.post(
        Uri.parse('${AppConfig.chatEndpoint}/create'),
        headers: auth.headers,
        body: jsonEncode({'usuario1_id': myId, 'usuario2_id': usuario['id']}),
      );

      print('📱 Status code: ${response.statusCode}');
      print('📱 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        print('📱 Data success: ${data['success']}');
        if (data['chat'] != null) {
          print('📱 Chat ID: ${data['chat']['id']}');
        }

        if (data['success']) {
          // Navegar directamente a la lista de chats y mostrar mensaje de éxito
          Navigator.pushNamedAndRemoveUntil(
            context,
            '/chat_list',
            (route) => false, // Elimina todas las rutas anteriores
          );

          // Mostramos mensaje de éxito
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Chat creado con ${usuario['nombres']} ${usuario['apellidos']}',
              ),
              backgroundColor: Colors.purple,
              duration: const Duration(seconds: 2),
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error al crear chat: ${data['message']}'),
              backgroundColor: Colors.purple,
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error de conexión al crear chat'),
            backgroundColor: Colors.purple,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.purple),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFC1E3),
      body: Column(
        children: [
          const CommonNavBar(currentPage: 'new_chat'),
          Expanded(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  children: [
                    // Header
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFB200D6), Color(0xFF9A1FB8)],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFB200D6).withOpacity(0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(32.0),
                        child: Column(
                          children: [
                            Icon(
                              Icons.chat_bubble_outline,
                              size: 60,
                              color: Colors.white,
                            ),
                            SizedBox(height: 16),
                            Text(
                              'NUEVO CHAT',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 2,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'Inicia una conversación con otros usuarios',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.white,
                                fontWeight: FontWeight.w400,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Contenido principal
                    if (isLoading)
                      const Center(
                        child: CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Color(0xFFB200D6),
                          ),
                        ),
                      )
                    else if (mensaje.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              size: 48,
                              color: Colors.purple,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              mensaje,
                              style: const TextStyle(
                                fontSize: 16,
                                color: Colors.purple,
                                fontWeight: FontWeight.w500,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: _loadUsers,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFB200D6),
                                foregroundColor: Colors.white,
                              ),
                              child: const Text('Reintentar'),
                            ),
                          ],
                        ),
                      )
                    else if (usuarios.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(48),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 15,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Icon(
                              Icons.people_outline,
                              size: 80,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 24),
                            Text(
                              'No hay usuarios disponibles',
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey[600],
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No se encontraron otros usuarios registrados en la plataforma.',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey[600],
                                height: 1.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    else
                      Column(
                        children: [
                          Text(
                            'USUARIOS DISPONIBLES (${usuarios.length})',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFB200D6),
                              letterSpacing: 1,
                            ),
                          ),
                          const SizedBox(height: 24),
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: usuarios.length,
                            itemBuilder: (context, index) {
                              final usuario = usuarios[index];
                              return Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.1),
                                      blurRadius: 10,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.all(16),
                                  leading: CircleAvatar(
                                    radius: 30,
                                    backgroundColor: const Color(0xFFB200D6),
                                    backgroundImage:
                                        (usuario['foto_perfil'] != null &&
                                            usuario['foto_perfil']
                                                .toString()
                                                .isNotEmpty)
                                        ? NetworkImage(usuario['foto_perfil'])
                                        : NetworkImage(
                                            AppConfig.defaultProfileImageUrl,
                                          ),
                                    onBackgroundImageError:
                                        (exception, stackTrace) {
                                          // Si falla la imagen, no hacer nada especial ya que tenemos el fallback
                                        },
                                  ),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          '${usuario['nombres']} ${usuario['apellidos']}',
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Color(0xFFB200D6),
                                          ),
                                        ),
                                      ),
                                      // Indicador verde si está en línea
                                      if (_isUserCurrentlyOnline(
                                        usuario['id'],
                                      )) ...[
                                        const SizedBox(width: 8),
                                        Container(
                                          width: 12,
                                          height: 12,
                                          decoration: const BoxDecoration(
                                            color: Colors.green,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 4),
                                      if (usuario['ubicacion'] != null)
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.location_on,
                                              size: 16,
                                              color: Colors.grey,
                                            ),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                usuario['ubicacion'].toString(),
                                                style: const TextStyle(
                                                  fontSize: 14,
                                                  color: Colors.grey,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      if (usuario['edad'] != null)
                                        Row(
                                          children: [
                                            const Icon(
                                              Icons.cake,
                                              size: 16,
                                              color: Colors.grey,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              '${usuario['edad']} años',
                                              style: const TextStyle(
                                                fontSize: 14,
                                                color: Colors.grey,
                                              ),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                  trailing: ElevatedButton.icon(
                                    onPressed: () => _startChat(usuario),
                                    icon: const Icon(Icons.chat, size: 16),
                                    label: const Text('Chatear'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color(0xFFB200D6),
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ],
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
}

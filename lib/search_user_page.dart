import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'config.dart';
import 'package:provider/provider.dart';
import 'auth_provider.dart';

class SearchUserPage extends StatefulWidget {
  const SearchUserPage({super.key});

  @override
  State<SearchUserPage> createState() => _SearchUserPageState();
}

class _SearchUserPageState extends State<SearchUserPage> {
  final TextEditingController _controller = TextEditingController();
  List<Map<String, dynamic>> _searchResults = [];
  bool _isLoading = false;
  String? _error;
  Timer? _debounceTimer;

  // Variables para estado en línea
  Map<int, DateTime?> _usersLastSeen = {};
  Timer? _onlineStatusTimer;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onSearchChanged);
    _startOnlineStatusTimer();
  }

  @override
  void dispose() {
    _controller.removeListener(_onSearchChanged);
    _controller.dispose();
    _debounceTimer?.cancel();
    _onlineStatusTimer?.cancel();
    super.dispose();
  }

  void _onSearchChanged() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(Duration(milliseconds: 500), () {
      if (_controller.text.trim().isNotEmpty) {
        _searchUsers();
      } else {
        setState(() {
          _searchResults = [];
          _error = null;
        });
      }
    });
  }

  Future<void> _searchUsers() async {
    final query = _controller.text.trim();
    if (query.isEmpty) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      // Endpoint para búsqueda por nombre/ID
      final response = await http.get(
        Uri.parse('${AppConfig.authEndpoint}/search?q=$query'),
        headers: authProvider.headers,
      );

      print('🔍 Búsqueda: $query');
      print('🔍 Response: ${response.statusCode}');
      print('🔍 Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          setState(() {
            _searchResults = List<Map<String, dynamic>>.from(
              data['users'] ?? [],
            );
            _isLoading = false;
          });
        } else {
          setState(() {
            _error = data['message'] ?? 'Error en la búsqueda';
            _searchResults = [];
            _isLoading = false;
          });
        }
      } else {
        // Fallback: buscar por ID si el endpoint de búsqueda no existe
        await _searchUserById(query);
      }
    } catch (e) {
      print('❌ Error en búsqueda: $e');
      // Fallback: buscar por ID
      await _searchUserById(query);
    }
  }

  Future<void> _searchUserById(String query) async {
    try {
      // Intentar búsqueda por ID como fallback
      final response = await http.get(
        Uri.parse('${AppConfig.authEndpoint}/user/$query'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['user'] != null) {
          setState(() {
            _searchResults = [data['user']];
            _isLoading = false;
            _error = null;
          });
        } else {
          setState(() {
            _searchResults = [];
            _isLoading = false;
            _error = 'Usuario no encontrado';
          });
        }
      } else {
        setState(() {
          _searchResults = [];
          _isLoading = false;
          _error = 'Usuario no encontrado';
        });
      }
    } catch (e) {
      setState(() {
        _searchResults = [];
        _isLoading = false;
        _error = 'Error de conexión';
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
      '🔄 SEARCH - Actualizando estado online de ${_searchResults.length} usuarios',
    );
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);

      for (var user in _searchResults) {
        final userId = user['id'];
        if (userId != null) {
          print('🔄 SEARCH - Consultando usuario $userId (${user['nombres']})');
          final response = await http.get(
            Uri.parse('${AppConfig.authEndpoint}/user/$userId'),
            headers: auth.headers,
          );

          print('🔄 SEARCH - Usuario $userId: status=${response.statusCode}');
          if (response.statusCode == 200) {
            final data = jsonDecode(response.body);
            if (data['success'] && data['user'] != null) {
              final ultimaConexion = data['user']['ultima_conexion'];
              print(
                '🔄 SEARCH - Usuario $userId: ultima_conexion=$ultimaConexion',
              );
              if (ultimaConexion != null) {
                _usersLastSeen[userId] = DateTime.parse(ultimaConexion);
                print(
                  '🔄 SEARCH - Guardado: userId=$userId (tipo: ${userId.runtimeType}) -> ${DateTime.parse(ultimaConexion)}',
                );
              }
            }
          }
        }
      }

      print('🔄 SEARCH - Datos guardados: $_usersLastSeen');
      if (mounted) {
        setState(() {});
        print('🔄 SEARCH - setState ejecutado');
      }
    } catch (e) {
      print('🔄 SEARCH - Error actualizando estado online: $e');
    }
  }

  bool _isUserCurrentlyOnline(int userId) {
    final lastSeen = _usersLastSeen[userId];
    print(
      '🟢 SEARCH - Verificando usuario $userId (tipo: ${userId.runtimeType})',
    );
    print('🟢 SEARCH - Mapa completo: $_usersLastSeen');
    print('🟢 SEARCH - LastSeen encontrado: $lastSeen');

    if (lastSeen == null) {
      print('🟢 SEARCH - Usuario $userId: NO HAY DATOS, devolviendo FALSE');
      return false;
    }

    final now = DateTime.now().toUtc();
    final difference = now.difference(lastSeen);
    final isOnline = difference.inMinutes < 2;

    print(
      '🟢 SEARCH - Usuario $userId: diferencia=${difference.inMinutes} min, online=$isOnline',
    );
    return isOnline;
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    final String nombres = user['nombres']?.toString() ?? 'Usuario';
    final String apellidos = user['apellidos']?.toString() ?? '';
    final String fullName = '$nombres $apellidos'.trim();
    final String correo = user['correo']?.toString() ?? '';
    final String? photoUrl = user['foto_perfil_url']?.toString();

    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            // Avatar
            Container(
              width: 60,
              height: 60,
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
                              nombres.isNotEmpty
                                  ? nombres[0].toUpperCase()
                                  : 'U',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                                fontSize: 24,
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
            SizedBox(width: 16),

            // Información del usuario
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          fullName,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2C2C2C),
                          ),
                        ),
                      ),
                      // Indicador verde si está en línea
                      if (user['id'] != null &&
                          _isUserCurrentlyOnline(user['id'])) ...[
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
                  SizedBox(height: 4),
                  Text(
                    'ID: ${user['id']}',
                    style: TextStyle(fontSize: 14, color: Color(0xFF666666)),
                  ),
                  if (correo.isNotEmpty) ...[
                    SizedBox(height: 2),
                    Text(
                      correo,
                      style: TextStyle(fontSize: 13, color: Color(0xFF888888)),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),

            // Botón de chat
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFB200E0), Color(0xFF9A1FA0)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(25),
              ),
              child: IconButton(
                icon: Icon(Icons.chat, color: Colors.white, size: 20),
                onPressed: () {
                  final userId = user['id'].toString();
                  final userName = fullName;

                  print(
                    '📱 Abriendo chat desde búsqueda con usuario: $userName (ID: $userId)',
                  );

                  Navigator.pushNamed(
                    context,
                    '/chat',
                    arguments: {
                      'userId': userId,
                      'userName': userName,
                      'chatId': null,
                    },
                  );
                },
                tooltip: 'Iniciar chat',
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFFAF8FF),
      appBar: AppBar(
        backgroundColor: Color(0xFFB200E0),
        elevation: 0,
        title: Text(
          'Buscar usuarios',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w500,
            fontSize: 20,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // Barra de búsqueda
          Container(
            color: Colors.white,
            padding: EdgeInsets.all(16),
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre, apellido o ID...',
                hintStyle: TextStyle(color: Colors.grey[500]),
                prefixIcon: Icon(Icons.search, color: Color(0xFFB200E0)),
                suffixIcon: _controller.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear, color: Colors.grey[600]),
                        onPressed: () {
                          _controller.clear();
                          setState(() {
                            _searchResults = [];
                            _error = null;
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: BorderSide(color: Color(0xFFE0E0E0)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: BorderSide(color: Color(0xFFE0E0E0)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: BorderSide(color: Color(0xFFB200E0), width: 2),
                ),
                filled: true,
                fillColor: Color(0xFFF8F8F8),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _searchUsers(),
            ),
          ),

          // Resultados
          Expanded(
            child: _isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(
                          color: Color(0xFFB200E0),
                          strokeWidth: 3,
                        ),
                        SizedBox(height: 16),
                        Text(
                          'Buscando usuarios...',
                          style: TextStyle(
                            color: Color(0xFF666666),
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : _error != null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 60,
                          color: Colors.grey[400],
                        ),
                        SizedBox(height: 16),
                        Text(
                          _error!,
                          style: TextStyle(
                            color: Color(0xFF666666),
                            fontSize: 16,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  )
                : _searchResults.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search,
                          size: 80,
                          color: Color(0xFFB200E0).withOpacity(0.3),
                        ),
                        SizedBox(height: 16),
                        Text(
                          _controller.text.isEmpty
                              ? 'Escribe para buscar usuarios'
                              : 'No se encontraron usuarios',
                          style: TextStyle(
                            color: Color(0xFF666666),
                            fontSize: 16,
                          ),
                        ),
                        if (_controller.text.isEmpty) ...[
                          SizedBox(height: 8),
                          Text(
                            'Puedes buscar por nombre, apellido o ID',
                            style: TextStyle(
                              color: Color(0xFF888888),
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    itemCount: _searchResults.length,
                    itemBuilder: (context, index) {
                      return _buildUserCard(_searchResults[index]);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'auth_provider.dart';
import 'common_navbar.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'config.dart';

class ChatListPage extends StatefulWidget {
  const ChatListPage({super.key});

  @override
  State<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends State<ChatListPage> {
  List<dynamic> chats = [];
  bool loading = true;
  bool _refreshing = false;
  Map<String, dynamic>? selectedChat;
  String? selectedChatId;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _desktopScrollController = ScrollController();
  bool _sendingMessage = false;
  List<dynamic> _messages = [];
  bool _loadingMessages = false;

  // Variables para estado en línea
  Map<int, DateTime?> _usersLastSeen = {};
  Timer? _onlineStatusTimer;
  Timer? _heartbeatTimer; // Timer para actualizar nuestro estado
  Timer? _autoRefreshTimer; // Timer para actualizar chats automáticamente

  // Helper function para comparar si los chats han cambiado
  bool _hasChatsChanged(List<dynamic> newChats) {
    if (chats.length != newChats.length) return true;

    for (int i = 0; i < chats.length; i++) {
      if (chats[i]['chat_id'] != newChats[i]['chat_id'] ||
          chats[i]['ultimo_mensaje'] != newChats[i]['ultimo_mensaje'] ||
          chats[i]['ultima_fecha'] != newChats[i]['ultima_fecha'] ||
          chats[i]['mensajes_no_leidos'] != newChats[i]['mensajes_no_leidos']) {
        return true;
      }
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    _fetchChats();
    _startOnlineStatusTimer();
    _startHeartbeatTimer(); // Iniciar timer de heartbeat
    _startAutoRefreshTimer(); // Iniciar timer de actualización automática
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _fetchChats();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _desktopScrollController.dispose();
    _onlineStatusTimer?.cancel();
    _heartbeatTimer?.cancel(); // Cancelar timer de heartbeat
    _autoRefreshTimer?.cancel(); // Cancelar timer de actualización automática
    super.dispose();
  }

  Future<void> _refreshChats() async {
    if (_refreshing) return; // Prevenir múltiples recargas simultáneas

    setState(() {
      _refreshing = true;
    });

    try {
      await _fetchChats();

      // Mostrar mensaje de confirmación
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Chats actualizados'),
            duration: Duration(seconds: 2),
            backgroundColor: Colors.green,
          ),
        );
      }
    } finally {
      setState(() {
        _refreshing = false;
      });
    }
  }

  Future<void> _fetchChats() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final myId = authProvider.id;

    print('🔍 Iniciando carga de chats...');
    print('🔍 Mi ID: $myId');
    print('🔍 Headers: ${authProvider.headers}');

    if (myId == null) {
      print('❌ Error: Usuario no autenticado');
      setState(() {
        loading = false;
      });
      return;
    }

    try {
      final url = '${AppConfig.chatEndpoint}/list/$myId';
      print('🔍 URL completa: $url');

      final response = await http.get(
        Uri.parse(url),
        headers: authProvider.headers,
      );

      print('📊 Respuesta del servidor:');
      print('   Status: ${response.statusCode}');
      print('   Headers: ${response.headers}');
      print('   Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final newChats = data['chats'] ?? [];

          // Solo actualizar si realmente han cambiado los chats
          if (!_hasChatsChanged(newChats) && !loading) {
            print('📊 No hay cambios en los chats, omitiendo actualización');
            return;
          }

          // Debug: imprimir estructura de los chats
          print('📊 Chats recibidos: ${newChats.length}');
          if (newChats.isNotEmpty) {
            print('🔍 Estructura del primer chat:');
            final firstChat = newChats[0];
            firstChat.forEach((key, value) {
              print('   $key: $value (${value.runtimeType})');
            });

            // Verificar qué campo usar para el ID del otro usuario
            print('🔍 Campos posibles para ID receptor:');
            print('   other_user_id: ${firstChat['other_user_id']}');
            print('   id: ${firstChat['id']}');
            print('   usuario_id: ${firstChat['usuario_id']}');
          }

          setState(() {
            chats = newChats;
            loading = false;

            // Verificar si el chat seleccionado aún existe
            if (selectedChatId != null) {
              final stillExists = newChats.any(
                (chat) => chat['chat_id']?.toString() == selectedChatId,
              );

              if (!stillExists) {
                // Si el chat seleccionado ya no existe, limpiar selección
                selectedChat = null;
                selectedChatId = null;
                print('Chat seleccionado ya no existe, limpiando selección');
              } else {
                // Actualizar el chat seleccionado con los nuevos datos
                selectedChat = newChats.firstWhere(
                  (chat) => chat['chat_id']?.toString() == selectedChatId,
                );
                print(
                  'Chat seleccionado actualizado: ${selectedChat?['nombres']}',
                );
              }
            }
          });

          // Iniciar verificación de estado online después de cargar chats
          if (newChats.isNotEmpty) {
            print(
              '🟢 Iniciando verificación de estado online para ${newChats.length} chats',
            );
            _fetchUsersOnlineStatus();
          }
        } else {
          setState(() {
            chats = [];
            loading = false;
            selectedChat = null;
            selectedChatId = null;
          });
        }
      } else {
        print('Error en respuesta del servidor: ${response.statusCode}');
        setState(() {
          chats = [];
          loading = false;
          selectedChat = null;
          selectedChatId = null;
        });
      }
    } catch (e) {
      print('Error al obtener chats: $e');
      setState(() {
        chats = [];
        loading = false;
        selectedChat = null;
        selectedChatId = null;
      });
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty || selectedChat == null) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final message = _messageController.text.trim();
    final myId = authProvider.id;

    print('🔍 Datos de autenticación:');
    print('   Mi ID: $myId');
    print('   Token: ${authProvider.token != null ? "Presente" : "Ausente"}');
    print('   Headers: ${authProvider.headers}');

    if (myId == null) {
      print('❌ Error: Usuario no autenticado');
      return;
    }

    setState(() {
      _sendingMessage = true;
    });

    try {
      // Obtener el ID del receptor del chat seleccionado
      final receptorId =
          selectedChat!['other_user_id'] ??
          selectedChat!['id'] ??
          selectedChat!['usuario_id'];

      print('📤 Enviando mensaje:');
      print('   De: $myId');
      print('   Para: $receptorId');
      print('   Mensaje: $message');

      final response = await http.post(
        Uri.parse('${AppConfig.chatEndpoint}/send'),
        headers: {...authProvider.headers, 'Content-Type': 'application/json'},
        body: jsonEncode({
          'de_usuario_id': myId,
          'para_usuario_id': receptorId,
          'mensaje': message,
        }),
      );

      print('📤 Respuesta del servidor: ${response.statusCode}');
      print('📤 Body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          _messageController.clear();
          // Refrescar chats para mostrar el nuevo mensaje
          await _fetchChats();
          // Recargar mensajes del chat actual
          await _loadChatMessages();
          print('✅ Mensaje enviado correctamente');
        } else {
          print('❌ Error al enviar mensaje: ${data['message']}');
        }
      } else {
        print('❌ Error del servidor: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error de conexión: $e');
    } finally {
      setState(() {
        _sendingMessage = false;
      });
    }
  }

  Future<void> _loadChatMessages() async {
    if (selectedChat == null) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final myId = authProvider.id;
    final otherUserId = selectedChat!['other_user_id'];

    if (myId == null || otherUserId == null) return;

    setState(() {
      _loadingMessages = true;
    });

    try {
      final response = await http.get(
        Uri.parse(
          '${AppConfig.chatEndpoint}/history?usuario1=$myId&usuario2=$otherUserId',
        ),
        headers: authProvider.headers,
      );

      print('📜 Cargando mensajes del chat...');
      print('📜 Response status: ${response.statusCode}');
      print('📜 Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          setState(() {
            _messages = data['mensajes'] ?? [];
            _loadingMessages = false;
          });
          print('✅ Mensajes cargados: ${_messages.length}');

          // Auto-scroll hacia abajo después de cargar mensajes con un pequeño delay
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Future.delayed(Duration(milliseconds: 50), () {
              _scrollToBottom();
            });
          });
        } else {
          print('❌ Error al cargar mensajes: ${data['message']}');
          setState(() {
            _messages = [];
            _loadingMessages = false;
          });
        }
      } else {
        print(
          '❌ Error del servidor al cargar mensajes: ${response.statusCode}',
        );
        setState(() {
          _messages = [];
          _loadingMessages = false;
        });
      }
    } catch (e) {
      print('❌ Error de conexión al cargar mensajes: $e');
      setState(() {
        _messages = [];
        _loadingMessages = false;
      });
    }
  }

  void _scrollToBottom() {
    print('🔄 Intentando hacer scroll automático...');
    print('   Controller hasClients: ${_desktopScrollController.hasClients}');
    print('   Mensajes count: ${_messages.length}');

    if (_desktopScrollController.hasClients && _messages.isNotEmpty) {
      print(
        '   Position max: ${_desktopScrollController.position.maxScrollExtent}',
      );
      print('   Position current: ${_desktopScrollController.position.pixels}');

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_desktopScrollController.hasClients) {
          print('   ✅ Ejecutando scroll hacia abajo...');
          _desktopScrollController.animateTo(
            _desktopScrollController.position.maxScrollExtent,
            duration: Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        } else {
          print('   ❌ Controller no tiene clientes en PostFrameCallback');
        }
      });
    } else {
      print(
        '   ❌ No se puede hacer scroll: hasClients=${_desktopScrollController.hasClients}, messages=${_messages.length}',
      );
    }
  }

  void _startOnlineStatusTimer() {
    print('🟢 CHAT_LIST - Iniciando timer de estado online');
    _onlineStatusTimer?.cancel(); // Cancelar timer anterior si existe
    _onlineStatusTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      print('⏰ CHAT_LIST - Timer ejecutándose, verificando estado online');
      _fetchUsersOnlineStatus();
    });
    // Cargar estado inicial inmediatamente
    print('🟢 CHAT_LIST - Cargando estado inicial inmediatamente');
    _fetchUsersOnlineStatus();
  }

  Future<void> _fetchUsersOnlineStatus() async {
    print('🔄 CHAT_LIST - Actualizando estado online de ${chats.length} chats');
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);

      for (var chat in chats) {
        final userId = chat['other_user_id'];
        if (userId != null) {
          print(
            '🔄 CHAT_LIST - Consultando usuario $userId (${chat['nombres']})',
          );
          final response = await http.get(
            Uri.parse('${AppConfig.authEndpoint}/user/$userId'),
            headers: auth.headers,
          );

          if (response.statusCode == 200) {
            final data = jsonDecode(response.body);
            if (data['success'] && data['user'] != null) {
              final ultimaConexion = data['user']['ultima_conexion'];
              if (ultimaConexion != null) {
                _usersLastSeen[userId] = DateTime.parse(ultimaConexion);
              }
            }
          }
        }
      }

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      print('🔄 CHAT_LIST - Error actualizando estado online: $e');
    }
  }

  bool _isUserCurrentlyOnline(int userId) {
    final lastSeen = _usersLastSeen[userId];
    if (lastSeen == null) {
      print('🔍 Usuario $userId: No hay última conexión registrada');
      return false;
    }

    final now = DateTime.now().toUtc();
    final difference = now.difference(lastSeen);
    final isOnline = difference.inMinutes < 2;

    print(
      '🔍 Usuario $userId: Última conexión: $lastSeen, Diferencia: ${difference.inMinutes} min, Online: $isOnline',
    );

    return isOnline;
  }

  void _startHeartbeatTimer() {
    print(
      '💓 CHAT_LIST - Iniciando heartbeat timer para mantener estado online',
    );
    _heartbeatTimer?.cancel(); // Cancelar timer anterior si existe
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      print('💓 CHAT_LIST - Enviando heartbeat para mantener estado online');
      _sendHeartbeat();
    });
    // Enviar heartbeat inicial inmediatamente
    _sendHeartbeat();
  }

  Future<void> _sendHeartbeat() async {
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);

      final response = await http.post(
        Uri.parse('${AppConfig.authEndpoint}/update-connection'),
        headers: auth.headers,
      );

      if (response.statusCode == 200) {
        print('💓 CHAT_LIST - Heartbeat enviado correctamente');
      } else {
        print('❌ CHAT_LIST - Error enviando heartbeat: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ CHAT_LIST - Error enviando heartbeat: $e');
    }
  }

  void _startAutoRefreshTimer() {
    print('🔄 CHAT_LIST - Iniciando timer de actualización automática');
    _autoRefreshTimer?.cancel(); // Cancelar timer anterior si existe
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 15), (timer) {
      print('🔄 CHAT_LIST - Actualizando chats automáticamente');
      _fetchChats(); // Actualizar lista de chats
      if (selectedChatId != null) {
        _loadChatMessages(); // Actualizar mensajes del chat actual si hay uno seleccionado
      }
    });
  }

  void _showDeleteChatDialog(Map<String, dynamic> chat) {
    final nombres = chat['nombres'] ?? '';
    final apellidos = chat['apellidos'] ?? '';
    final fullName = '$nombres $apellidos'.trim();

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Eliminar chat'),
          content: Text(
            '¿Estás seguro de que quieres eliminar el chat con $fullName?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _deleteChat(chat);
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: Text('Eliminar'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteChat(Map<String, dynamic> chat) async {
    try {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      final chatId = chat['chat_id'];

      print('🗑️ Eliminando chat ID: $chatId');
      print('🗑️ URL: ${AppConfig.chatEndpoint}/$chatId');

      final response = await http.delete(
        Uri.parse('${AppConfig.chatEndpoint}/$chatId'),
        headers: auth.headers,
      );

      print('🗑️ Respuesta del servidor: ${response.statusCode}');
      print('🗑️ Body: ${response.body}');

      if (response.statusCode == 200) {
        // Eliminar el chat de la lista local
        setState(() {
          chats.removeWhere((c) => c['chat_id'] == chatId);
        });

        // Mostrar mensaje de éxito
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Chat eliminado correctamente'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        throw Exception('Error al eliminar el chat: ${response.statusCode}');
      }
    } catch (e) {
      print('Error eliminando chat: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al eliminar el chat'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null || dateString.isEmpty) return '';

    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();

      // Si es hoy, mostrar solo la hora
      if (date.day == now.day &&
          date.month == now.month &&
          date.year == now.year) {
        return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
      }

      // Si es ayer
      final yesterday = now.subtract(Duration(days: 1));
      if (date.day == yesterday.day &&
          date.month == yesterday.month &&
          date.year == yesterday.year) {
        return 'ayer';
      }

      // Si es más antiguo
      final difference = now.difference(date);
      if (difference.inDays > 0) {
        return '${difference.inDays}d';
      } else if (difference.inHours > 0) {
        return '${difference.inHours}h';
      } else if (difference.inMinutes > 0) {
        return '${difference.inMinutes}m';
      } else {
        return 'ahora';
      }
    } catch (e) {
      return '';
    }
  }

  int? _getUnreadCount(dynamic chat) {
    if (chat == null) return null;

    final unreadMessages = chat['mensajes_no_leidos'];
    if (unreadMessages == null) return null;

    if (unreadMessages is int) {
      return unreadMessages;
    } else if (unreadMessages is String) {
      return int.tryParse(unreadMessages);
    }

    return null;
  }

  String _formatMessageTime(String? dateString) {
    if (dateString == null || dateString.isEmpty) return '';

    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();

      // Si es hoy, mostrar solo la hora
      if (date.day == now.day &&
          date.month == now.month &&
          date.year == now.year) {
        return '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
      }

      // Si es ayer
      final yesterday = now.subtract(Duration(days: 1));
      if (date.day == yesterday.day &&
          date.month == yesterday.month &&
          date.year == yesterday.year) {
        return 'Ayer ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
      }

      // Si es más antiguo, mostrar fecha completa
      return '${date.day}/${date.month} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return '';
    }
  }

  Widget _buildChatItem(dynamic chat) {
    try {
      if (chat == null) return const SizedBox.shrink();

      final screenWidth = MediaQuery.of(context).size.width;
      final isDesktop = screenWidth >= 1024;
      final isTablet = screenWidth >= 768;

      final String nombres = chat['nombres']?.toString() ?? 'Usuario';
      final String apellidos = chat['apellidos']?.toString() ?? '';
      final String fullName = '$nombres $apellidos'.trim();
      final String lastMessage =
          chat['ultimo_mensaje']?.toString() ?? 'No hay mensajes';
      final String photoUrl = chat['foto_perfil_url']?.toString() ?? '';
      final int? unreadCount = _getUnreadCount(chat);
      final String timeStr = _formatDate(
        chat['fecha_ultimo_mensaje']?.toString(),
      );

      // Tamaños responsivos
      final avatarSize = isDesktop ? 40.0 : (isTablet ? 36.0 : 32.0);
      final horizontalPadding = isDesktop ? 16.0 : (isTablet ? 14.0 : 12.0);
      final verticalPadding = isDesktop ? 12.0 : (isTablet ? 10.0 : 8.0);
      final nameSize = isDesktop ? 16.0 : (isTablet ? 15.0 : 14.0);
      final messageSize = isDesktop ? 15.0 : (isTablet ? 14.0 : 13.0);
      final timeSize = isDesktop ? 14.0 : (isTablet ? 13.0 : 12.0);

      return AnimatedContainer(
        duration: Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: selectedChatId == chat['chat_id']?.toString()
              ? Color(0xFFF9F0FF) // Lila muy suave para selección
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: selectedChatId == chat['chat_id']?.toString()
              ? [
                  BoxShadow(
                    color: Color(0xFFB200E0).withOpacity(0.15),
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  ),
                ]
              : [],
        ),
        margin: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              final chatId = chat['chat_id']?.toString();
              final userId =
                  chat['other_user_id']?.toString() ??
                  chat['id']?.toString() ??
                  chat['usuario_id']?.toString();

              print('🔄 Seleccionando chat:');
              print('   Chat ID: $chatId');
              print('   User ID: $userId');
              print('   Other User ID: ${chat['other_user_id']}');
              print('   Nombre: $fullName');

              if (chatId != null) {
                setState(() {
                  selectedChat = chat;
                  selectedChatId = chatId;
                });

                // Cargar mensajes del chat seleccionado
                _loadChatMessages();

                print('✅ Chat seleccionado correctamente');
              } else {
                print('❌ Error: chat_id es null');
              }

              // Solo navegar en móvil
              if (MediaQuery.of(context).size.width < 768) {
                Navigator.pushNamed(
                  context,
                  '/chat',
                  arguments: {
                    'userId': userId,
                    'userName': fullName,
                    'chatId': chatId,
                  },
                ).then((_) {
                  _fetchChats();
                });
              }
            },
            onLongPress: () {
              // Mostrar menú contextual para reportar usuario
              showModalBottomSheet(
                context: context,
                backgroundColor: Colors.transparent,
                builder: (context) => Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  child: SafeArea(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 40,
                          height: 4,
                          margin: EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.grey[300],
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        ListTile(
                          leading: Icon(Icons.report, color: Colors.red[700]),
                          title: Text('Reportar a $fullName'),
                          subtitle: Text('Reportar comportamiento inapropiado'),
                          onTap: () {
                            Navigator.pop(context); // Cerrar bottom sheet
                            Navigator.pushNamed(
                              context,
                              '/report_user',
                              arguments: {
                                'reportedUserId': chat['other_user_id'],
                                'reportedUserName': fullName,
                              },
                            );
                          },
                        ),
                        SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),
              );
            },
            child: Container(
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                verticalPadding,
                horizontalPadding,
                verticalPadding,
              ),
              child: Row(
                children: [
                  // Avatar responsivo
                  Container(
                    width: avatarSize,
                    height: avatarSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [Color(0xFFB200E0), Color(0xFF800080)],
                      ),
                    ),
                    child: ClipOval(
                      child: Image.network(
                        photoUrl.isNotEmpty
                            ? photoUrl
                            : AppConfig.defaultProfileImageUrl,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                              strokeWidth: 2,
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          print(
                            '❌ Error cargando imagen: ${photoUrl.isNotEmpty ? photoUrl : 'logo.jpg'}',
                          );
                          print('   Error: $error');
                          // Si falla cargar la imagen, mostrar imagen por defecto desde assets locales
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
                                      fontSize: avatarSize * 0.45,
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
                  SizedBox(width: isDesktop ? 13 : (isTablet ? 12 : 10)),

                  // Contenido principal
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Fila superior: Nombre y tiempo
                        Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      fullName,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w500,
                                        fontSize: nameSize,
                                        color: Color(0xFF000000),
                                        height: 1.25,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  // Indicador verde si está en línea
                                  if (_isUserCurrentlyOnline(
                                    chat['other_user_id'],
                                  )) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: const BoxDecoration(
                                        color: Colors.green,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            Text(
                              timeStr,
                              style: TextStyle(
                                color: Color(0xFF8E8E93),
                                fontSize: timeSize,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                            // Botón de opciones (eliminar chat)
                            PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'delete') {
                                  _showDeleteChatDialog(chat);
                                }
                              },
                              icon: Icon(
                                Icons.more_vert,
                                color: Color(0xFF8E8E93),
                                size: 20,
                              ),
                              itemBuilder: (BuildContext context) => [
                                PopupMenuItem<String>(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.delete_outline,
                                        color: Colors.red,
                                        size: 20,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Eliminar chat',
                                        style: TextStyle(color: Colors.red),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        SizedBox(height: 3),

                        // Fila inferior: Mensaje y contador
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                lastMessage,
                                style: TextStyle(
                                  color: Color(0xFF8E8E93),
                                  fontSize: messageSize,
                                  fontWeight: FontWeight.w400,
                                  height: 1.2,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (unreadCount != null && unreadCount > 0)
                              SizedBox(width: 8),
                            if (unreadCount != null && unreadCount > 0)
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: isDesktop ? 7 : 6,
                                  vertical: isDesktop ? 3 : 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Color(0xFFB200E0),
                                  borderRadius: BorderRadius.circular(
                                    isDesktop ? 10 : 8,
                                  ),
                                ),
                                constraints: BoxConstraints(
                                  minWidth: isDesktop ? 20 : 18,
                                  minHeight: isDesktop ? 20 : 18,
                                ),
                                child: Center(
                                  child: Text(
                                    unreadCount > 99 ? '99+' : '$unreadCount',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: isDesktop ? 12 : 10,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } catch (e) {
      return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    // Detección más precisa del tipo de dispositivo
    final isTablet = screenWidth >= 768 && screenWidth < 1024;
    final isDesktop = screenWidth >= 1024;
    final isMobile = screenWidth < 768;

    // Para navegadores de teléfono que se abren en desktop, usar orientación
    final isLandscape = screenWidth > screenHeight;
    final shouldShowTwoPanels =
        (isDesktop || (isTablet && isLandscape)) && screenWidth >= 900;

    if (shouldShowTwoPanels) {
      // Diseño de dos paneles para escritorio/tablet horizontal
      return Scaffold(
        backgroundColor: Color(0xFFFAF8FF), // Fondo lila muy suave
        body: Row(
          children: [
            // Panel izquierdo - Lista de chats (responsivo)
            Container(
              width: isDesktop ? 380 : (screenWidth * 0.35).clamp(300, 400),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topRight: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0xFFB200E0).withOpacity(0.08),
                    blurRadius: 20,
                    offset: Offset(2, 0),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Header del panel izquierdo
                  Container(
                    height: 56,
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFFB200E0), Color(0xFF9A00CC)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.only(
                        topRight: Radius.circular(16),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0xFFB200E0).withOpacity(0.3),
                          blurRadius: 8,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                            size: isDesktop ? 20 : 18,
                          ),
                          onPressed: () {
                            Navigator.of(context).pushNamedAndRemoveUntil(
                              '/home',
                              (route) => false,
                            );
                          },
                        ),
                        Text(
                          '💬 Chats',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                            fontSize: isDesktop ? 20 : 18,
                          ),
                        ),
                        Spacer(),
                        IconButton(
                          icon: _refreshing
                              ? SizedBox(
                                  width: isDesktop ? 16 : 14,
                                  height: isDesktop ? 16 : 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : Icon(
                                  Icons.refresh,
                                  color: Colors.white,
                                  size: isDesktop ? 20 : 18,
                                ),
                          onPressed: _refreshing
                              ? null
                              : () {
                                  _refreshChats();
                                },
                          tooltip: 'Recargar chats',
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.person_add,
                            color: Colors.white,
                            size: isDesktop ? 20 : 18,
                          ),
                          onPressed: () {
                            Navigator.pushNamed(context, '/search_user');
                          },
                          tooltip: 'Buscar usuarios',
                        ),
                        PopupMenuButton<String>(
                          icon: Icon(
                            Icons.more_vert,
                            color: Colors.white,
                            size: isDesktop ? 20 : 18,
                          ),
                          onSelected: (String value) {
                            switch (value) {
                              case 'report':
                                if (selectedChat != null) {
                                  Navigator.pushNamed(
                                    context,
                                    '/report_user',
                                    arguments: {
                                      'reportedUserId':
                                          selectedChat!['other_user_id'],
                                      'reportedUserName':
                                          '${selectedChat!['nombres']} ${selectedChat!['apellidos']}',
                                    },
                                  );
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Selecciona un chat primero para reportar al usuario',
                                      ),
                                      backgroundColor: Colors.red[600],
                                    ),
                                  );
                                }
                                break;
                            }
                          },
                          itemBuilder: (BuildContext context) => [
                            PopupMenuItem<String>(
                              value: 'report',
                              child: Row(
                                children: [
                                  Icon(Icons.report, color: Colors.red[700]),
                                  SizedBox(width: 12),
                                  Text('Reportar usuario'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Lista de chats
                  Expanded(
                    child: loading
                        ? Center(
                            child: CircularProgressIndicator(
                              color: Color(0xFFB200E0),
                              strokeWidth: 3,
                            ),
                          )
                        : chats.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.chat_bubble_outline,
                                  size: isDesktop ? 60 : 50,
                                  color: Colors.grey[400],
                                ),
                                SizedBox(height: 16),
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 20),
                                  child: Text(
                                    'No hay chats aún',
                                    style: TextStyle(
                                      fontSize: isDesktop ? 16 : 14,
                                      color: Colors.grey[600],
                                      fontWeight: FontWeight.w400,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            padding: EdgeInsets.zero,
                            itemCount: chats.length,
                            separatorBuilder: (context, index) => Container(
                              height: 0.5,
                              color: Color(0xFFE5E5E5),
                              margin: EdgeInsets.only(
                                left: isDesktop ? 69 : 60,
                              ),
                            ),
                            itemBuilder: (context, index) {
                              return _buildChatItem(chats[index]);
                            },
                          ),
                  ),
                ],
              ),
            ),
            // Panel derecho - Conversación
            Expanded(
              child: selectedChat == null
                  ? Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Color(0xFFFAF8FF), // Lila muy suave
                            Color(0xFFF5F0FF), // Lila un poco más intenso
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.chat_bubble_outline,
                              size: isDesktop ? 80 : 60,
                              color: Color(0xFFB200E0).withOpacity(0.3),
                            ),
                            SizedBox(height: 24),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 40),
                              child: Text(
                                'Selecciona un chat para empezar a conversar',
                                style: TextStyle(
                                  fontSize: isDesktop ? 18 : 16,
                                  color: Colors.grey[600],
                                  fontWeight: FontWeight.w400,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            SizedBox(height: 8),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 40),
                              child: Text(
                                'Elige una conversación del panel izquierdo',
                                style: TextStyle(
                                  fontSize: isDesktop ? 14 : 12,
                                  color: Colors.grey[500],
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _buildChatView(),
            ),
          ],
        ),
        bottomNavigationBar: isMobile
            ? const CommonNavBar(currentPage: 'chat')
            : null,
      );
    } else {
      // Diseño móvil original
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Color(0xFFB200E0),
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () {
              Navigator.of(
                context,
              ).pushNamedAndRemoveUntil('/home', (route) => false);
            },
          ),
          title: Text(
            '💬 Chats',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w500,
              fontSize: 20,
            ),
          ),
          actions: [
            IconButton(
              icon: _refreshing
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : Icon(Icons.refresh, color: Colors.white),
              onPressed: _refreshing
                  ? null
                  : () {
                      _refreshChats();
                    },
              tooltip: 'Recargar chats',
            ),
            IconButton(
              icon: Icon(Icons.person_add, color: Colors.white),
              onPressed: () {
                Navigator.pushNamed(context, '/search_user');
              },
              tooltip: 'Buscar usuarios',
            ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, color: Colors.white),
              onSelected: (String value) {
                switch (value) {
                  case 'report':
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'En móvil: mantén presionado un chat para reportar usuario',
                        ),
                        backgroundColor: Color(0xFFB200E0),
                      ),
                    );
                    break;
                }
              },
              itemBuilder: (BuildContext context) => [
                PopupMenuItem<String>(
                  value: 'report',
                  child: Row(
                    children: [
                      Icon(Icons.report, color: Colors.red[700]),
                      SizedBox(width: 12),
                      Text('Reportar usuario'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        body: loading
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
                      'Cargando chats...',
                      style: TextStyle(
                        color: Color(0xFF800080),
                        fontSize: 16,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              )
            : chats.isEmpty
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.chat_bubble_outline,
                      size: 80,
                      color: Colors.grey[400],
                    ),
                    SizedBox(height: 16),
                    Text(
                      'No hay chats aún',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Los chats aparecerán aquí cuando recibas mensajes',
                      style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            : ListView.separated(
                padding: EdgeInsets.zero,
                itemCount: chats.length,
                separatorBuilder: (context, index) => Container(
                  height: 0.5,
                  color: Color(0xFFE5E5E5),
                  margin: EdgeInsets.only(left: 69),
                ),
                itemBuilder: (context, index) {
                  return _buildChatItem(chats[index]);
                },
              ),
        bottomNavigationBar: const CommonNavBar(currentPage: 'chat'),
      );
    }
  }

  Widget _buildChatView() {
    if (selectedChat == null) return Container();

    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 1024;

    final String nombres = selectedChat!['nombres']?.toString() ?? 'Usuario';
    final String apellidos = selectedChat!['apellidos']?.toString() ?? '';
    final String fullName = '$nombres $apellidos'.trim();

    // Obtener ID del otro usuario para verificar estado en línea
    final int? otherUserId = selectedChat!['other_user_id'];

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFF8F6FF), // Lila muy suave en la parte superior
            Color(
              0xFFFCFAFF,
            ), // Casi blanco con toque lila en la parte inferior
          ],
        ),
      ),
      child: Column(
        children: [
          // Header del chat (responsivo)
          Container(
            height: isDesktop ? 56 : 50,
            padding: EdgeInsets.symmetric(horizontal: isDesktop ? 16 : 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(color: Color(0xFFE5E5E5), width: 1),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: isDesktop ? 32 : 28,
                  height: isDesktop ? 32 : 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Color(0xFFB200E0), Color(0xFF800080)],
                    ),
                  ),
                  child: Center(
                    child: Text(
                      nombres.isNotEmpty ? nombres[0].toUpperCase() : 'U',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                        fontSize: isDesktop ? 14 : 12,
                      ),
                    ),
                  ),
                ),
                SizedBox(width: isDesktop ? 12 : 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              fullName,
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                fontSize: isDesktop ? 16 : 14,
                                color: Color(0xFF000000),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          // Indicador verde si está en línea
                          if (otherUserId != null &&
                              _isUserCurrentlyOnline(otherUserId)) ...[
                            const SizedBox(width: 8),
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        otherUserId != null &&
                                _isUserCurrentlyOnline(otherUserId)
                            ? 'en línea'
                            : 'desconectado',
                        style: TextStyle(
                          fontSize: isDesktop ? 13 : 11,
                          color: Color(0xFF8E8E93),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(
                    Icons.more_vert,
                    color: Colors.grey[600],
                    size: isDesktop ? 20 : 18,
                  ),
                  onPressed: () {},
                ),
              ],
            ),
          ),
          // Área de mensajes
          Expanded(
            child: _loadingMessages
                ? Center(
                    child: CircularProgressIndicator(color: Color(0xFFB200E0)),
                  )
                : _messages.isEmpty
                ? Container(
                    padding: EdgeInsets.all(isDesktop ? 16 : 12),
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline,
                            size: isDesktop ? 60 : 50,
                            color: Color(0xFFB200E0).withOpacity(0.3),
                          ),
                          SizedBox(height: 16),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: isDesktop ? 40 : 20,
                            ),
                            child: Text(
                              'No hay mensajes con $fullName',
                              style: TextStyle(
                                fontSize: isDesktop ? 16 : 14,
                                color: Colors.grey[600],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          SizedBox(height: 8),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: isDesktop ? 40 : 20,
                            ),
                            child: Text(
                              'Envía el primer mensaje para empezar la conversación',
                              style: TextStyle(
                                fontSize: isDesktop ? 14 : 12,
                                color: Colors.grey[500],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: _desktopScrollController,
                    padding: EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      final authProvider = Provider.of<AuthProvider>(
                        context,
                        listen: false,
                      );
                      final isMyMessage =
                          message['de_usuario_id']?.toString() ==
                          authProvider.id?.toString();

                      return Container(
                        margin: EdgeInsets.only(bottom: 12),
                        alignment: isMyMessage
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            gradient: isMyMessage
                                ? LinearGradient(
                                    colors: [
                                      Color(0xFFB200E0),
                                      Color(0xFF9A1FA0),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  )
                                : null,
                            color: isMyMessage ? null : Color(0xFFF1F1F2),
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(20),
                              topRight: Radius.circular(20),
                              bottomLeft: isMyMessage
                                  ? Radius.circular(20)
                                  : Radius.circular(6),
                              bottomRight: isMyMessage
                                  ? Radius.circular(6)
                                  : Radius.circular(20),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    (isMyMessage
                                            ? Color(0xFFB200E0)
                                            : Colors.grey)
                                        .withOpacity(0.2),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.of(context).size.width * 0.7,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                message['mensaje']?.toString() ?? '',
                                style: TextStyle(
                                  color: isMyMessage
                                      ? Colors.white
                                      : Color(0xFF000000),
                                  fontSize: isDesktop ? 15 : 14,
                                  height: 1.4,
                                ),
                              ),
                              SizedBox(height: 6),
                              Text(
                                _formatMessageTime(
                                  message['fecha']?.toString(),
                                ),
                                style: TextStyle(
                                  color: isMyMessage
                                      ? Colors.white70
                                      : Colors.grey[600],
                                  fontSize: isDesktop ? 12 : 11,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          // Input de mensaje (responsivo)
          Container(
            padding: EdgeInsets.all(isDesktop ? 16 : 12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: Color(0xFFE5E5E5), width: 1),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    decoration: InputDecoration(
                      hintText: 'Escribe un mensaje...',
                      hintStyle: TextStyle(
                        color: Colors.grey[500],
                        fontSize: isDesktop ? 15 : 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          isDesktop ? 20 : 18,
                        ),
                        borderSide: BorderSide(
                          color: Color(0xFFE5E5E5),
                          width: 1,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          isDesktop ? 20 : 18,
                        ),
                        borderSide: BorderSide(
                          color: Color(0xFFE5E5E5),
                          width: 1,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(
                          isDesktop ? 20 : 18,
                        ),
                        borderSide: BorderSide(
                          color: Color(0xFFB200E0),
                          width: 2,
                        ),
                      ),
                      filled: true,
                      fillColor: Color(0xFFF8F8F8),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: isDesktop ? 16 : 12,
                        vertical: isDesktop ? 8 : 6,
                      ),
                    ),
                    style: TextStyle(
                      fontSize: isDesktop ? 15 : 14,
                      color: Color(0xFF000000),
                    ),
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                SizedBox(width: isDesktop ? 8 : 6),
                GestureDetector(
                  onTap: _sendingMessage ? null : _sendMessage,
                  child: Container(
                    width: isDesktop ? 40 : 36,
                    height: isDesktop ? 40 : 36,
                    decoration: BoxDecoration(
                      color: _sendingMessage
                          ? Colors.grey[400]
                          : Color(0xFFB200E0),
                      shape: BoxShape.circle,
                    ),
                    child: _sendingMessage
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Icon(
                            Icons.send,
                            color: Colors.white,
                            size: isDesktop ? 20 : 18,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

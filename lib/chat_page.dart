import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'auth_provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'config.dart';

class ChatPage extends StatefulWidget {
  final int userId;
  final String? userName;
  final int? chatId;

  const ChatPage({Key? key, required this.userId, this.userName, this.chatId})
    : super(key: key);

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  // Variables básicas
  bool _isUserOnline = false;
  DateTime? _otherUserLastSeen;
  String? _otherUserPhoto;
  Timer? _onlineStatusTimer;
  Timer?
  _messagesRefreshTimer; // Timer para actualizar mensajes automáticamente
  List<Map<String, dynamic>> _messages = [];
  final TextEditingController _messageController = TextEditingController();

  // Helper function para comparar si los mensajes han cambiado
  bool _hasMessagesChanged(List<Map<String, dynamic>> newMessages) {
    if (_messages.length != newMessages.length) return true;

    for (int i = 0; i < _messages.length; i++) {
      if (_messages[i]['id'] != newMessages[i]['id'] ||
          _messages[i]['mensaje'] != newMessages[i]['mensaje'] ||
          _messages[i]['leido'] != newMessages[i]['leido']) {
        return true;
      }
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    print(
      '🚀 CHAT_PAGE INICIADO - Usuario: ${widget.userId}, Nombre: ${widget.userName}',
    );
    _fetchUserInfo();
    _loadMessages();
    _startOnlineStatusTimer();
    _startMessagesRefreshTimer(); // Iniciar timer de actualización de mensajes
  }

  @override
  void dispose() {
    _onlineStatusTimer?.cancel();
    _messagesRefreshTimer?.cancel(); // Cancelar timer de mensajes
    _messageController.dispose();
    super.dispose();
  }

  void _startOnlineStatusTimer() {
    _onlineStatusTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _fetchUserInfo();
    });
  }

  void _startMessagesRefreshTimer() {
    print('📱 CHAT_PAGE - Iniciando timer de actualización de mensajes');
    _messagesRefreshTimer = Timer.periodic(const Duration(seconds: 8), (timer) {
      print('📱 CHAT_PAGE - Actualizando mensajes automáticamente');
      _loadMessages(); // Recargar mensajes cada 8 segundos (menos frecuente)
    });
  }

  Future<void> _fetchUserInfo() async {
    print('📱 Obteniendo info del usuario ${widget.userId}');
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.authEndpoint}/user/${widget.userId}'),
        headers: authProvider.headers,
      );

      print('📱 Respuesta user_info: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true && data['user'] != null) {
          final user = data['user'];
          final DateTime? lastSeen = user['ultima_conexion'] != null
              ? DateTime.parse(user['ultima_conexion']).toUtc()
              : null;

          setState(() {
            _otherUserPhoto = user['foto_perfil_url'];
            _otherUserLastSeen = lastSeen;
            _isUserOnline = _isUserCurrentlyOnline();
          });

          print('📱 CHAT - Estado actualizado:');
          print('📱 CHAT - _otherUserLastSeen: $_otherUserLastSeen');
          print('📱 CHAT - _isUserOnline: $_isUserOnline');
          print('📱 CHAT - Texto mostrado: ${_getOnlineStatus()}');
        }
      }
    } catch (e) {
      print('📱 Error obteniendo info: $e');
    }
  }

  bool _isUserCurrentlyOnline() {
    print('📱 CHAT - Verificando estado online del usuario ${widget.userId}');
    print('📱 CHAT - _otherUserLastSeen: $_otherUserLastSeen');

    if (_otherUserLastSeen == null) {
      print('📱 CHAT - No hay última conexión, devolviendo FALSE');
      return false;
    }

    DateTime nowUtc = DateTime.now().toUtc();
    DateTime lastSeenUtc = _otherUserLastSeen!.toUtc();
    Duration difference = nowUtc.difference(lastSeenUtc);

    bool isOnline =
        difference.inMinutes < 2; // Cambiar a < para ser consistente
    print(
      '📱 CHAT - Usuario ${widget.userId}: diferencia=${difference.inMinutes} min, online=$isOnline',
    );

    return isOnline;
  }

  String _getOnlineStatus() {
    return _isUserOnline ? 'En línea' : 'Desconectado';
  }

  Future<void> _loadMessages() async {
    print('📱 Cargando mensajes...');
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    try {
      final response = await http.get(
        Uri.parse(
          '${AppConfig.chatEndpoint}/history?usuario1=${authProvider.id}&usuario2=${widget.userId}',
        ),
        headers: authProvider.headers,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          final newMessages = List<Map<String, dynamic>>.from(
            data['mensajes'] ?? [],
          );

          // Solo actualizar si los mensajes han cambiado
          if (_hasMessagesChanged(newMessages)) {
            setState(() {
              _messages = newMessages;
            });
            print('📱 Mensajes actualizados: ${_messages.length}');
          } else {
            print('📱 No hay cambios en los mensajes, omitiendo actualización');
          }
        }
      }
    } catch (e) {
      print('📱 Error cargando mensajes: $e');
    }
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final bool isFirstMessage =
        _messages.isEmpty; // Verificar si es el primer mensaje

    try {
      final response = await http.post(
        Uri.parse('${AppConfig.chatEndpoint}/send'),
        headers: authProvider.headers,
        body: jsonEncode({
          'de_usuario_id': authProvider.id,
          'para_usuario_id': widget.userId,
          'mensaje': message,
        }),
      );

      if (response.statusCode == 200) {
        _messageController.clear();

        // Si es el primer mensaje, regresar a la lista de chats
        if (isFirstMessage) {
          print('📱 Primer mensaje enviado, regresando a lista de chats');

          // Mostrar mensaje de éxito
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Mensaje enviado a ${widget.userName}'),
              backgroundColor: Color(0xFFB200D6),
              duration: Duration(seconds: 2),
            ),
          );

          // Regresar a la lista de chats
          Navigator.pushNamedAndRemoveUntil(
            context,
            '/chat_list',
            (route) => false,
          );
        } else {
          // Si no es el primer mensaje, solo recargar mensajes
          _loadMessages();
        }
      }
    } catch (e) {
      print('📱 Error enviando mensaje: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundImage:
                  _otherUserPhoto != null && _otherUserPhoto!.isNotEmpty
                  ? NetworkImage(_otherUserPhoto!)
                  : _otherUserPhoto == null || _otherUserPhoto!.isEmpty
                  ? NetworkImage(AppConfig.defaultProfileImageUrl)
                  : null,
              child: null, // Siempre mostrar imagen
              onBackgroundImageError: (exception, stackTrace) {
                // Si falla la imagen, usar la imagen local como respaldo
                setState(() {
                  _otherUserPhoto = null;
                });
              },
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.userName ?? 'Usuario ${widget.userId}',
                    style: TextStyle(fontSize: 16),
                  ),
                  Row(
                    children: [
                      Text(
                        _isUserOnline
                            ? 'En línea'
                            : 'Desconectado', // Usar directamente la condición
                        key: ValueKey(_isUserOnline), // Forzar reconstrucción
                        style: TextStyle(fontSize: 12, color: Colors.white70),
                      ),
                      if (_isUserOnline) ...[
                        SizedBox(width: 8),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.green,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: Color(0xFFB200D6),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                final isMe =
                    message['de_usuario_id'] ==
                    Provider.of<AuthProvider>(context, listen: false).id;

                return Container(
                  margin: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                  child: Row(
                    mainAxisAlignment: isMe
                        ? MainAxisAlignment.end
                        : MainAxisAlignment.start,
                    children: [
                      Container(
                        padding: EdgeInsets.all(12),
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.7,
                        ),
                        decoration: BoxDecoration(
                          color: isMe ? Color(0xFFB200D6) : Colors.grey[300],
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          message['mensaje'] ?? '',
                          style: TextStyle(
                            color: isMe ? Colors.white : Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Container(
            padding: EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _messageController,
                    onSubmitted: (_) =>
                        _sendMessage(), // Enviar mensaje con Enter
                    decoration: InputDecoration(
                      hintText: 'Escribe un mensaje...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: 8),
                FloatingActionButton(
                  mini: true,
                  onPressed: _sendMessage,
                  backgroundColor: Color(0xFFB200D6),
                  child: Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

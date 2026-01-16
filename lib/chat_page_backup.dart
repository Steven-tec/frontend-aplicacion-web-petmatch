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
  List<Map<String, dynamic>> _messages = [];
  final TextEditingController _messageController = TextEditingController();

  @override
  void initState() {
    super.initState();
    print(
      '🚀 CHAT_PAGE INICIADO - Usuario: ${widget.userId}, Nombre: ${widget.userName}',
    );
    _fetchUserInfo();
    _loadMessages();
    _startOnlineStatusTimer();
  }

  @override
  void dispose() {
    _onlineStatusTimer?.cancel();
    _messageController.dispose();
    super.dispose();
  }

  void _startOnlineStatusTimer() {
    _onlineStatusTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      _fetchUserInfo();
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

          print('📱 Estado actualizado - Online: $_isUserOnline');
        }
      }
    } catch (e) {
      print('📱 Error obteniendo info: $e');
    }
  }

  bool _isUserCurrentlyOnline() {
    if (_otherUserLastSeen == null) return false;

    DateTime nowUtc = DateTime.now().toUtc();
    DateTime lastSeenUtc = _otherUserLastSeen!.toUtc();
    Duration difference = nowUtc.difference(lastSeenUtc);

    bool isOnline = difference.inMinutes <= 2;
    print(
      '📱 Verificando online: diferencia=${difference.inMinutes} min, online=$isOnline',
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
          setState(() {
            _messages = List<Map<String, dynamic>>.from(data['mensajes'] ?? []);
          });
          print('📱 Mensajes cargados: ${_messages.length}');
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
        _loadMessages(); // Recargar mensajes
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
              backgroundImage: _otherUserPhoto != null
                  ? NetworkImage(_otherUserPhoto!)
                  : null,
              child: _otherUserPhoto == null ? Icon(Icons.person) : null,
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
                        _getOnlineStatus(),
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

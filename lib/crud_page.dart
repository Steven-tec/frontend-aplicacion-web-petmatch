import 'dart:convert';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'auth_provider.dart';
import 'config.dart';

class UserManagementPage extends StatefulWidget {
  const UserManagementPage({super.key});

  @override
  State<UserManagementPage> createState() => _UserManagementPageState();
}

class _UserManagementPageState extends State<UserManagementPage> {
  List<Map<String, dynamic>> users = [];
  bool isLoading = true;
  String? errorMsg;
  String filter = 'Filter';
  Timer? _heartbeatTimer;
  String currentView =
      'users'; // 'users', 'statistics', 'pets', 'reports', 'config'

  // Variables para estadísticas detalladas
  Map<String, dynamic> detailedStats = {};
  bool statsLoading = false;

  @override
  void initState() {
    super.initState();
    fetchUsers();
    fetchDetailedStatistics();
    _startHeartbeat();
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    super.dispose();
  }

  Future<void> fetchUsers() async {
    setState(() {
      isLoading = true;
      errorMsg = null;
    });
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      // Verificar que el usuario sea administrador
      if (!authProvider.esAdmin) {
        setState(() {
          errorMsg = 'No tienes permisos para acceder a esta información';
          isLoading = false;
        });
        return;
      }

      final response = await http.get(
        Uri.parse('${AppConfig.authEndpoint}/admin/users'),
        headers: authProvider.headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['users'] != null) {
          users = List<Map<String, dynamic>>.from(data['users']);
        } else {
          errorMsg = data['message'] ?? 'Error desconocido';
        }
      } else if (response.statusCode == 403) {
        errorMsg = 'No tienes permisos para acceder a esta información';
      } else {
        // Intentar decodificar el error del servidor
        try {
          final errorData = json.decode(response.body);
          errorMsg =
              'Error ${response.statusCode}: ${errorData['message'] ?? 'Error desconocido del servidor'}';
        } catch (e) {
          errorMsg = 'Error de red: ${response.statusCode} - ${response.body}';
        }
      }
    } catch (e) {
      errorMsg = 'Error: $e';
    }
    setState(() {
      isLoading = false;
    });
  }

  Future<void> _cambiarEstadoUsuario(int id, bool activar) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final url = '${AppConfig.authEndpoint}/admin/users/$id/active';

    try {
      final response = await http.patch(
        Uri.parse(url),
        headers: authProvider.headers,
        body: json.encode({'verificado': activar}),
      );
      final data = json.decode(response.body);
      if (response.statusCode == 200 && data['success'] == true) {
        await fetchUsers();
        if (mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Éxito'),
              content: Text(
                activar
                    ? 'El usuario ha sido activado con éxito'
                    : 'El usuario ha sido desactivado con éxito',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      } else {
        if (mounted) {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Error'),
              content: Text(data['message'] ?? 'Error al cambiar estado'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Error'),
            content: Text('Error de red: $e'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    }
  }

  Future<void> _editarUsuario(Map<String, dynamic> user) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final TextEditingController nombresController = TextEditingController(
      text: user['nombres'],
    );
    final TextEditingController apellidosController = TextEditingController(
      text: user['apellidos'],
    );
    final TextEditingController correoController = TextEditingController(
      text: user['correo'],
    );

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar Usuario'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nombresController,
                decoration: const InputDecoration(
                  labelText: 'Nombres',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: apellidosController,
                decoration: const InputDecoration(
                  labelText: 'Apellidos',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: correoController,
                decoration: const InputDecoration(
                  labelText: 'Correo',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nombresController.text.isEmpty ||
                  apellidosController.text.isEmpty ||
                  correoController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Todos los campos son obligatorios'),
                  ),
                );
                return;
              }

              try {
                final response = await http.put(
                  Uri.parse(
                    '${AppConfig.authEndpoint}/admin/users/${user['id']}',
                  ),
                  headers: authProvider.headers,
                  body: json.encode({
                    'nombres': nombresController.text,
                    'apellidos': apellidosController.text,
                    'correo': correoController.text,
                  }),
                );

                final data = json.decode(response.body);
                if (response.statusCode == 200 && data['success'] == true) {
                  Navigator.of(context).pop();
                  await fetchUsers();
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Usuario actualizado correctamente'),
                      ),
                    );
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        data['message'] ?? 'Error al actualizar usuario',
                      ),
                    ),
                  );
                }
              } catch (e) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('Error de red: $e')));
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  void _navigateToHome() {
    Navigator.of(context).pushReplacementNamed('/home');
  }

  void _startHeartbeat() {
    // Enviar heartbeat cada 2 minutos para mantener actualizada la última conexión
    _heartbeatTimer = Timer.periodic(const Duration(minutes: 2), (timer) {
      _sendHeartbeat();
    });
    // Enviar heartbeat inmediatamente
    _sendHeartbeat();

    // Refrescar los datos cada 30 segundos para ver cambios en tiempo real
    Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        fetchUsers();
        // Solo actualizar estadísticas si estamos en la vista de estadísticas
        if (currentView == 'statistics') {
          fetchDetailedStatistics();
        }
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _sendHeartbeat() async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.id != null) {
        await http.post(
          Uri.parse('${AppConfig.authEndpoint}/heartbeat'),
          headers: authProvider.headers,
        );
      }
    } catch (e) {
      // Ignorar errores de heartbeat silenciosamente
    }
  }

  bool _isUserOnline(String? ultimaConexion) {
    if (ultimaConexion == null) return false;

    try {
      // Parsear la fecha directamente como DateTime
      DateTime dateTime = DateTime.parse(ultimaConexion);

      // Si la fecha es UTC, convertirla a hora local
      if (dateTime.isUtc) {
        dateTime = dateTime.toLocal();
      }

      final now = DateTime.now();
      final difference = now.difference(dateTime);

      // Considerar online si se conectó en los últimos 5 minutos (más estricto)
      return difference.inMinutes <= 5;
    } catch (e) {
      return false;
    }
  }

  String _formatDateTime(String? dateTimeString) {
    if (dateTimeString == null) return 'Nunca se conectó';

    try {
      // Parsear la fecha directamente como DateTime (ya viene en el formato correcto desde el backend)
      DateTime dateTime = DateTime.parse(dateTimeString);

      // Si la fecha es UTC, convertirla a hora local
      if (dateTime.isUtc) {
        dateTime = dateTime.toLocal();
      }

      final now = DateTime.now();
      final difference = now.difference(dateTime);

      // Si fue hoy, mostrar solo la hora
      if (difference.inDays == 0 && dateTime.day == now.day) {
        final hour = dateTime.hour.toString().padLeft(2, '0');
        final minute = dateTime.minute.toString().padLeft(2, '0');
        return 'Hoy $hour:$minute';
      }
      // Si fue ayer
      else if (difference.inDays == 1 ||
          (difference.inDays == 0 && dateTime.day == now.day - 1)) {
        final hour = dateTime.hour.toString().padLeft(2, '0');
        final minute = dateTime.minute.toString().padLeft(2, '0');
        return 'Ayer $hour:$minute';
      }
      // Si fue hace menos de 7 días
      else if (difference.inDays < 7) {
        final daysAgo = difference.inDays;
        final hour = dateTime.hour.toString().padLeft(2, '0');
        final minute = dateTime.minute.toString().padLeft(2, '0');
        return 'Hace $daysAgo día${daysAgo > 1 ? 's' : ''} ($hour:$minute)';
      }
      // Si fue hace más tiempo, mostrar fecha completa
      else {
        final day = dateTime.day.toString().padLeft(2, '0');
        final month = dateTime.month.toString().padLeft(2, '0');
        final year = dateTime.year;
        final hour = dateTime.hour.toString().padLeft(2, '0');
        final minute = dateTime.minute.toString().padLeft(2, '0');
        return '$day/$month/$year $hour:$minute';
      }
    } catch (e) {
      return 'Fecha inválida';
    }
  }

  String _formatRegistrationDate(String? dateString) {
    if (dateString == null) return '-';

    try {
      DateTime date = DateTime.parse(dateString);
      if (date.isUtc) {
        date = date.toLocal();
      }

      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');
      final year = date.year;

      return '$day/$month/$year';
    } catch (e) {
      return 'Fecha inválida';
    }
  }

  String _getPageTitle() {
    switch (currentView) {
      case 'users':
        return 'Gestión de Usuarios';
      case 'statistics':
        return 'Estadísticas del Sistema';
      case 'pets':
        return 'Gestión de Mascotas';
      case 'reports':
        return 'Reportes';
      case 'config':
        return 'Configuración';
      default:
        return 'Panel de Administración';
    }
  }

  Widget _buildMainContent() {
    switch (currentView) {
      case 'users':
        return _buildUsersContent();
      case 'statistics':
        return _buildStatisticsContent();
      case 'pets':
        return _buildPetsContent();
      case 'reports':
        return _buildReportsContent();
      case 'config':
        return _buildConfigContent();
      default:
        return _buildUsersContent();
    }
  }

  Widget _buildStatisticsContent() {
    // Si no hay estadísticas detalladas, calcularlas localmente
    if (detailedStats.isEmpty && users.isNotEmpty) {
      _calculateLocalStatistics();
    }

    // Usar estadísticas detalladas si están disponibles, sino usar cálculos locales
    final totalUsuarios = detailedStats['totalUsuarios'] ?? users.length;
    final usuariosActivos =
        detailedStats['usuariosActivos'] ??
        users.where((u) {
          final verificado = u['verificado'];
          if (verificado is bool) return verificado;
          if (verificado is String) {
            return verificado.toLowerCase() == 'true' || verificado == '1';
          }
          if (verificado is int) return verificado == 1;
          return false;
        }).length;

    final usuariosOnline =
        detailedStats['usuariosOnline'] ??
        users.where((u) => _isUserOnline(u['ultima_conexion'])).length;

    final totalMascotas =
        detailedStats['totalMascotas'] ??
        users.fold<int>(0, (sum, user) {
          final mascotasValue = user['mascotas'];
          if (mascotasValue is int) return sum + mascotasValue;
          if (mascotasValue is String) {
            return sum + (int.tryParse(mascotasValue) ?? 0);
          }
          return sum;
        });

    final promedioMascotas =
        detailedStats['promedioMascotasPorUsuario'] ??
        (totalUsuarios > 0
            ? (totalMascotas / totalUsuarios).toStringAsFixed(1)
            : '0');

    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Estadísticas del Sistema',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const Spacer(),
              if (statsLoading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: () {
                    fetchDetailedStatistics();
                    fetchUsers();
                  },
                  tooltip: 'Actualizar estadísticas',
                ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: Row(
              children: [
                // Columna izquierda - Tarjetas de estadísticas
                Expanded(
                  flex: 1,
                  child: Column(
                    children: [
                      // Tarjetas de estadísticas principales
                      Expanded(
                        child: GridView.count(
                          crossAxisCount: 1,
                          crossAxisSpacing: 16,
                          mainAxisSpacing: 16,
                          childAspectRatio: 2.2,
                          children: [
                            _buildStatCard(
                              'Total de Usuarios',
                              totalUsuarios.toString(),
                              Icons.people,
                              Colors.deepPurple,
                            ),
                            _buildStatCard(
                              'Usuarios Activos',
                              usuariosActivos.toString(),
                              Icons.verified_user,
                              Colors.purple,
                            ),
                            _buildStatCard(
                              'Usuarios Online',
                              usuariosOnline.toString(),
                              Icons.wifi,
                              Colors.pink,
                            ),
                            _buildStatCard(
                              'Total de Mascotas',
                              totalMascotas.toString(),
                              Icons.pets,
                              Colors.purple,
                            ),
                            _buildStatCard(
                              'Promedio Mascotas/Usuario',
                              promedioMascotas.toString(),
                              Icons.analytics,
                              Colors.deepPurple,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 24),
                // Columna derecha - Gráficos
                Expanded(
                  flex: 2,
                  child: Column(
                    children: [
                      // Gráfico de pastel - Estado de usuarios
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.1),
                                spreadRadius: 2,
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Estado de Usuarios',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Expanded(
                                child: users.isEmpty
                                    ? Center(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.people_outline,
                                              size: 48,
                                              color: Colors.grey[400],
                                            ),
                                            const SizedBox(height: 16),
                                            Text(
                                              'No hay usuarios registrados',
                                              style: TextStyle(
                                                color: Colors.grey[600],
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      )
                                    : _buildUserStatusPieChart(),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Gráfico de barras - Actividad diaria
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.1),
                                spreadRadius: 2,
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Actividad de la Semana',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Expanded(child: _buildWeeklyActivityChart()),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Gráfico de líneas - Crecimiento de usuarios
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.grey.withOpacity(0.1),
                                spreadRadius: 2,
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Crecimiento de Usuarios',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Expanded(child: _buildUserGrowthChart()),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserStatusPieChart() {
    final activeUsers = users.where((u) {
      final verificado = u['verificado'];
      if (verificado is bool) {
        return verificado;
      } else if (verificado is String) {
        return verificado.toLowerCase() == 'true' || verificado == '1';
      } else if (verificado is int) {
        return verificado == 1;
      }
      return false;
    }).length;

    final inactiveUsers = users.length - activeUsers;
    final onlineUsers = users
        .where((u) => _isUserOnline(u['ultima_conexion']))
        .length;
    final offlineActiveUsers = activeUsers - onlineUsers;

    if (users.isEmpty) {
      return Center(
        child: Text(
          'No hay datos disponibles',
          style: TextStyle(color: Colors.grey[600], fontSize: 16),
        ),
      );
    }

    return Row(
      children: [
        Expanded(
          flex: 2,
          child: PieChart(
            PieChartData(
              sectionsSpace: 2,
              centerSpaceRadius: 60,
              sections: [
                PieChartSectionData(
                  color: Colors.purple,
                  value: onlineUsers.toDouble(),
                  title: '$onlineUsers',
                  radius: 50,
                  titleStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                PieChartSectionData(
                  color: Colors.deepPurple,
                  value: offlineActiveUsers.toDouble(),
                  title: '$offlineActiveUsers',
                  radius: 50,
                  titleStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                PieChartSectionData(
                  color: Colors.pink,
                  value: inactiveUsers.toDouble(),
                  title: '$inactiveUsers',
                  radius: 50,
                  titleStyle: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          flex: 1,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLegendItem('Online', Colors.purple, onlineUsers),
              const SizedBox(height: 8),
              _buildLegendItem(
                'Activos',
                Colors.deepPurple,
                offlineActiveUsers,
              ),
              const SizedBox(height: 8),
              _buildLegendItem('Inactivos', Colors.purple, inactiveUsers),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color, int value) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '$label ($value)',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklyActivityChart() {
    // Calcular actividad real basada en última conexión de usuarios
    final now = DateTime.now();
    final List<double> weeklyData = List.filled(7, 0.0);

    // Contar usuarios que se conectaron en cada día de la semana pasada
    for (final user in users) {
      final ultimaConexion = user['ultima_conexion'];
      if (ultimaConexion != null) {
        try {
          DateTime connectionDate = DateTime.parse(ultimaConexion);
          if (connectionDate.isUtc) {
            connectionDate = connectionDate.toLocal();
          }

          final daysSinceConnection = now.difference(connectionDate).inDays;

          // Si se conectó en los últimos 7 días
          if (daysSinceConnection >= 0 && daysSinceConnection < 7) {
            final dayOfWeek =
                (connectionDate.weekday - 1) % 7; // 0 = Lunes, 6 = Domingo
            weeklyData[dayOfWeek]++;
          }
        } catch (e) {
          // Ignorar fechas inválidas
        }
      }
    }

    // Si no hay datos, usar una distribución mínima para mostrar algo
    if (weeklyData.every((element) => element == 0)) {
      final totalUsers = users.length;
      weeklyData[0] = totalUsers * 0.15; // Lunes
      weeklyData[1] = totalUsers * 0.18; // Martes
      weeklyData[2] = totalUsers * 0.20; // Miércoles
      weeklyData[3] = totalUsers * 0.17; // Jueves
      weeklyData[4] = totalUsers * 0.20; // Viernes
      weeklyData[5] = totalUsers * 0.08; // Sábado
      weeklyData[6] = totalUsers * 0.02; // Domingo
    }

    final List<String> days = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: users.length.toDouble() * 1.1,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (group) => Colors.black87,
            tooltipRoundedRadius: 8,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              return BarTooltipItem(
                '${days[group.x.toInt()]}\n${rod.toY.round()} usuarios',
                const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (double value, TitleMeta meta) {
                if (value.toInt() >= 0 && value.toInt() < days.length) {
                  return Text(
                    days[value.toInt()],
                    style: const TextStyle(
                      color: Colors.black87,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  );
                }
                return const Text('');
              },
              reservedSize: 32,
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (double value, TitleMeta meta) {
                return Text(
                  value.toInt().toString(),
                  style: const TextStyle(color: Colors.black54, fontSize: 10),
                );
              },
            ),
          ),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        barGroups: weeklyData.asMap().entries.map((entry) {
          return BarChartGroupData(
            x: entry.key,
            barRods: [
              BarChartRodData(
                toY: entry.value,
                gradient: LinearGradient(
                  colors: [Colors.purple.withOpacity(0.8), Colors.purple],
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                ),
                width: 20,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(6),
                  topRight: Radius.circular(6),
                ),
              ),
            ],
          );
        }).toList(),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: users.isEmpty ? 1 : math.max(1, users.length / 5),
          verticalInterval: 1,
          getDrawingHorizontalLine: (value) {
            return FlLine(color: Colors.grey.withOpacity(0.2), strokeWidth: 1);
          },
        ),
      ),
    );
  }

  Widget _buildUserGrowthChart() {
    final List<FlSpot> growthData = [];

    // Usar datos de estadísticas detalladas si están disponibles
    if (detailedStats.isNotEmpty && detailedStats['registrosPorMes'] != null) {
      try {
        final registrosPorMesData = detailedStats['registrosPorMes'];

        // Verificar si es un Map y convertirlo al tipo correcto
        if (registrosPorMesData is Map) {
          final registrosPorMes = Map<String, dynamic>.from(
            registrosPorMesData,
          );
          final sortedKeys = registrosPorMes.keys.toList()..sort();

          int acumulado = 0;
          for (int i = 0; i < sortedKeys.length && i < 6; i++) {
            final key = sortedKeys[i];
            final value = registrosPorMes[key];

            // Convertir value a int de manera segura
            if (value is int) {
              acumulado += value;
            } else if (value is String) {
              acumulado += int.tryParse(value) ?? 0;
            } else if (value is double) {
              acumulado += value.toInt();
            }

            growthData.add(FlSpot((i + 1).toDouble(), acumulado.toDouble()));
          }
        }
      } catch (e) {
        // Si hay error en el procesamiento, usar método alternativo
        print('Error procesando registrosPorMes: $e');
      }
    }

    // Si no se pudieron obtener datos de estadísticas detalladas, calcular localmente
    if (growthData.isEmpty) {
      // Calcular crecimiento real basado en fechas de registro de usuarios locales
      final now = DateTime.now();

      for (int i = 5; i >= 0; i--) {
        final nextMonth = DateTime(now.year, now.month - i + 1, 1);

        int usersInMonth = 0;
        for (final user in users) {
          final fechaRegistro = user['fecha_registro'];
          if (fechaRegistro != null) {
            try {
              DateTime registrationDate = DateTime.parse(fechaRegistro);
              if (registrationDate.isUtc) {
                registrationDate = registrationDate.toLocal();
              }

              // Contar usuarios registrados hasta este mes (acumulativo)
              if (registrationDate.isBefore(nextMonth)) {
                usersInMonth++;
              }
            } catch (e) {
              // Ignorar fechas inválidas
            }
          }
        }

        growthData.add(FlSpot((6 - i).toDouble(), usersInMonth.toDouble()));
      }
    }

    // Si no hay datos reales, generar datos basados en el total actual
    if (growthData.every((spot) => spot.y == 0) && users.isNotEmpty) {
      final totalUsers = users.length.toDouble();
      growthData.clear();
      for (int i = 1; i <= 6; i++) {
        final percentage =
            (i / 6.0) * 0.8 + 0.2; // Crecimiento gradual del 20% al 100%
        growthData.add(FlSpot(i.toDouble(), totalUsers * percentage));
      }
    }

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: true,
          horizontalInterval: 1.0, // Valor fijo para evitar el error
          verticalInterval: 1,
          getDrawingHorizontalLine: (value) {
            return FlLine(color: Colors.grey.withOpacity(0.2), strokeWidth: 1);
          },
          getDrawingVerticalLine: (value) {
            return FlLine(color: Colors.grey.withOpacity(0.2), strokeWidth: 1);
          },
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              getTitlesWidget: (double value, TitleMeta meta) {
                const months = ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun'];
                if (value.toInt() >= 1 && value.toInt() <= months.length) {
                  return Text(
                    months[value.toInt() - 1],
                    style: const TextStyle(
                      color: Colors.black87,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  );
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (double value, TitleMeta meta) {
                return Text(
                  value.toInt().toString(),
                  style: const TextStyle(color: Colors.black54, fontSize: 10),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: Colors.grey.withOpacity(0.2)),
        ),
        minX: 1,
        maxX: 6,
        minY: 0,
        maxY: users.length.toDouble() * 1.1,
        lineBarsData: [
          LineChartBarData(
            spots: growthData,
            isCurved: true,
            gradient: LinearGradient(
              colors: [Colors.deepPurple.withOpacity(0.8), Colors.deepPurple],
            ),
            barWidth: 4,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) {
                return FlDotCirclePainter(
                  radius: 6,
                  color: Colors.deepPurple,
                  strokeWidth: 2,
                  strokeColor: Colors.white,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  Colors.deepPurple.withOpacity(0.3),
                  Colors.deepPurple.withOpacity(0.1),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (touchedSpot) => Colors.black87,
            tooltipRoundedRadius: 8,
            getTooltipItems: (touchedSpots) {
              return touchedSpots.map((LineBarSpot touchedSpot) {
                const months = [
                  'Enero',
                  'Febrero',
                  'Marzo',
                  'Abril',
                  'Mayo',
                  'Junio',
                ];
                final monthName = months[touchedSpot.x.toInt() - 1];
                return LineTooltipItem(
                  '$monthName\n${touchedSpot.y.toInt()} usuarios',
                  const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                );
              }).toList();
            },
          ),
        ),
      ),
    );
  }

  Widget _buildPetsContent() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Gestión de Mascotas',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.pets, size: 80, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'Próximamente',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'La gestión de mascotas estará disponible pronto',
                    style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportsContent() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Reportes',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.assignment, size: 80, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'Próximamente',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Los reportes estarán disponibles pronto',
                    style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfigContent() {
    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Configuración',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.settings, size: 80, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'Próximamente',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Las opciones de configuración estarán disponibles pronto',
                    style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 2,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: color.withOpacity(0.2), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            value,
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUsersContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Table header mejorado
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Colors.purple[400]!, Colors.purple[600]!],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.purple.withOpacity(0.3),
                spreadRadius: 1,
                blurRadius: 3,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Row(
            children: const [
              SizedBox(
                width: 60,
                child: Text(
                  'Estado',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              SizedBox(
                width: 180,
                child: Text(
                  'Usuario',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              SizedBox(
                width: 100,
                child: Text(
                  'Mascotas',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              SizedBox(
                width: 100,
                child: Text(
                  'Matches',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              SizedBox(
                width: 140,
                child: Text(
                  'Fecha Registro',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              SizedBox(
                width: 140,
                child: Text(
                  'Última Conexión',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  'Acciones',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
        // Table rows
        Expanded(
          child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : errorMsg != null
              ? Center(
                  child: Text(
                    errorMsg!,
                    style: TextStyle(color: Colors.purple),
                  ),
                )
              : ListView.separated(
                  itemCount: users.length,
                  separatorBuilder: (_, __) => Container(
                    height: 1,
                    color: Colors.grey[100],
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                  ),
                  itemBuilder: (context, index) {
                    final user = users[index];
                    final isOnline = _isUserOnline(user['ultima_conexion']);

                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.grey.withOpacity(0.1),
                          width: 1,
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        child: Row(
                          children: [
                            // Indicador de estado online
                            SizedBox(
                              width: 60,
                              child: Row(
                                children: [
                                  Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                      color: isOnline
                                          ? Colors.purple
                                          : Colors.grey[400],
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        if (isOnline)
                                          BoxShadow(
                                            color: Colors.purple.withOpacity(
                                              0.4,
                                            ),
                                            spreadRadius: 2,
                                            blurRadius: 4,
                                          ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    isOnline ? 'Online' : 'Offline',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: isOnline
                                          ? Colors.deepPurple
                                          : Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Avatar y nombre del usuario
                            SizedBox(
                              width: 180,
                              child: Row(
                                children: [
                                  Container(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.grey.withOpacity(0.3),
                                          spreadRadius: 1,
                                          blurRadius: 3,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: CircleAvatar(
                                      radius: 20,
                                      backgroundImage:
                                          user['foto_perfil_url'] != null &&
                                              user['foto_perfil_url'] != ''
                                          ? NetworkImage(
                                              user['foto_perfil_url'],
                                            )
                                          : const AssetImage(
                                                  'assets/images/logo.jpg',
                                                )
                                                as ImageProvider,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${user['nombres'] ?? ''} ${user['apellidos'] ?? ''}',
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.black87,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          user['correo'] ?? '',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            // Mascotas
                            SizedBox(
                              width: 100,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.deepPurple.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  user['mascotas']?.toString() ?? '0',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.deepPurple,
                                  ),
                                ),
                              ),
                            ),
                            // Matches
                            SizedBox(
                              width: 100,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.pink.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  user['match']?.toString() ?? '0',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.pink,
                                  ),
                                ),
                              ),
                            ),
                            // Fecha registro
                            SizedBox(
                              width: 140,
                              child: Text(
                                user['fecha_registro'] != null
                                    ? _formatRegistrationDate(
                                        user['fecha_registro'],
                                      )
                                    : '-',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.black87,
                                ),
                              ),
                            ),
                            // Última conexión
                            SizedBox(
                              width: 140,
                              child: Text(
                                user['ultima_conexion'] != null
                                    ? _formatDateTime(user['ultima_conexion'])
                                    : 'Nunca se conectó',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: user['ultima_conexion'] != null
                                      ? Colors.black87
                                      : Colors.grey[500],
                                ),
                              ),
                            ),
                            // Acciones
                            Expanded(
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  // Botón Activar/Desactivar
                                  SizedBox(
                                    height: 36,
                                    child: ElevatedButton.icon(
                                      onPressed: () => _cambiarEstadoUsuario(
                                        user['id'],
                                        !user['verificado'],
                                      ),
                                      icon: Icon(
                                        user['verificado']
                                            ? Icons.toggle_on
                                            : Icons.toggle_off,
                                        size: 18,
                                      ),
                                      label: Text(
                                        user['verificado']
                                            ? 'Activo'
                                            : 'Inactivo',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: user['verificado']
                                            ? Colors.purple.withOpacity(0.1)
                                            : Colors.pink.withOpacity(0.1),
                                        foregroundColor: user['verificado']
                                            ? Colors.deepPurple
                                            : Colors.pink,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                          side: BorderSide(
                                            color: user['verificado']
                                                ? Colors.purple.withOpacity(0.3)
                                                : Colors.pink.withOpacity(0.3),
                                          ),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 8,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  // Botón Editar
                                  SizedBox(
                                    height: 36,
                                    child: ElevatedButton.icon(
                                      onPressed: () => _editarUsuario(user),
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        size: 16,
                                      ),
                                      label: const Text(
                                        'Editar',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.deepPurple
                                            .withOpacity(0.1),
                                        foregroundColor: Colors.deepPurple,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                          side: BorderSide(
                                            color: Colors.deepPurple
                                                .withOpacity(0.3),
                                          ),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 8,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> fetchDetailedStatistics() async {
    setState(() {
      statsLoading = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      // Verificar que el usuario sea administrador
      if (!authProvider.esAdmin) {
        return;
      }

      final response = await http.get(
        Uri.parse('${AppConfig.authEndpoint}/admin/statistics'),
        headers: authProvider.headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['statistics'] != null) {
          setState(() {
            // Asegurar que los datos son del tipo correcto
            final stats = data['statistics'] as Map<String, dynamic>;
            detailedStats = Map<String, dynamic>.from(stats);
          });
        } else {
          // Si no hay estadísticas válidas, usar cálculos locales
          _calculateLocalStatistics();
        }
      } else {
        // Si no existe el endpoint, usar estadísticas locales
        _calculateLocalStatistics();
      }
    } catch (e) {
      // En caso de error, usar estadísticas locales
      _calculateLocalStatistics();
    }

    setState(() {
      statsLoading = false;
    });
  }

  void _calculateLocalStatistics() {
    // Calcular estadísticas basadas en los datos locales de usuarios
    final now = DateTime.now();
    final totalUsuarios = users.length;
    final usuariosActivos = users.where((u) {
      final verificado = u['verificado'];
      if (verificado is bool) return verificado;
      if (verificado is String) {
        return verificado.toLowerCase() == 'true' || verificado == '1';
      }
      if (verificado is int) return verificado == 1;
      return false;
    }).length;

    final usuariosOnline = users
        .where((u) => _isUserOnline(u['ultima_conexion']))
        .length;

    final totalMascotas = users.fold<int>(0, (sum, user) {
      final mascotasValue = user['mascotas'];
      if (mascotasValue is int) return sum + mascotasValue;
      if (mascotasValue is String) {
        return sum + (int.tryParse(mascotasValue) ?? 0);
      }
      return sum;
    });

    // Calcular registros por mes (últimos 6 meses)
    final registrosPorMes = <String, int>{};
    for (int i = 5; i >= 0; i--) {
      final mesDate = DateTime(now.year, now.month - i, 1);
      final mesKey =
          '${mesDate.year}-${mesDate.month.toString().padLeft(2, '0')}';
      registrosPorMes[mesKey] = 0;
    }

    for (final user in users) {
      final fechaRegistro = user['fecha_registro'];
      if (fechaRegistro != null) {
        try {
          DateTime registrationDate = DateTime.parse(fechaRegistro);
          if (registrationDate.isUtc) {
            registrationDate = registrationDate.toLocal();
          }

          final mesKey =
              '${registrationDate.year}-${registrationDate.month.toString().padLeft(2, '0')}';
          if (registrosPorMes.containsKey(mesKey)) {
            registrosPorMes[mesKey] = registrosPorMes[mesKey]! + 1;
          }
        } catch (e) {
          // Ignorar fechas inválidas
        }
      }
    }

    detailedStats = {
      'totalUsuarios': totalUsuarios,
      'usuariosActivos': usuariosActivos,
      'usuariosOnline': usuariosOnline,
      'totalMascotas': totalMascotas,
      'registrosPorMes': registrosPorMes,
      'promedioMascotasPorUsuario': totalUsuarios > 0
          ? (totalMascotas / totalUsuarios).toStringAsFixed(1)
          : '0',
    };
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      body: Row(
        children: [
          // Sidebar mejorado
          Container(
            width: 280,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.white, Colors.grey[50]!],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.15),
                  spreadRadius: 2,
                  blurRadius: 8,
                  offset: const Offset(2, 0),
                ),
              ],
            ),
            margin: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 24),
                // Perfil del administrador
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.purple[100]!, Colors.purple[50]!],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.purple.withOpacity(0.2),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.purple.withOpacity(0.3),
                              spreadRadius: 2,
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: CircleAvatar(
                          radius: 28,
                          backgroundImage:
                              (authProvider.fotoPerfilUrl != null &&
                                  authProvider.fotoPerfilUrl!.isNotEmpty)
                              ? NetworkImage(authProvider.fotoPerfilUrl!)
                              : const AssetImage('assets/images/logo.jpg')
                                    as ImageProvider,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${authProvider.nombres ?? 'Admin'} ${authProvider.apellidos ?? ''}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Colors.black87,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.purple,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'Administrador',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                // Navegación
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'NAVEGACIÓN',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[600],
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _SidebarItem(
                  icon: Icons.people_rounded,
                  text: 'Gestión de Usuarios',
                  selected: currentView == 'users',
                  onTap: () {
                    setState(() {
                      currentView = 'users';
                    });
                  },
                ),
                _SidebarItem(
                  icon: Icons.pets_rounded,
                  text: 'Gestión de Mascotas',
                  selected: currentView == 'pets',
                  onTap: () {
                    setState(() {
                      currentView = 'pets';
                    });
                  },
                ),
                _SidebarItem(
                  icon: Icons.analytics_rounded,
                  text: 'Estadísticas',
                  selected: currentView == 'statistics',
                  onTap: () {
                    setState(() {
                      currentView = 'statistics';
                    });
                  },
                ),
                _SidebarItem(
                  icon: Icons.assignment_rounded,
                  text: 'Reportes',
                  selected: currentView == 'reports',
                  onTap: () {
                    setState(() {
                      currentView = 'reports';
                    });
                  },
                ),
                _SidebarItem(
                  icon: Icons.settings_rounded,
                  text: 'Configuración',
                  selected: currentView == 'config',
                  onTap: () {
                    setState(() {
                      currentView = 'config';
                    });
                  },
                ),
                const Spacer(),
                // Botón de cerrar sesión
                Container(
                  margin: const EdgeInsets.all(20),
                  child: ElevatedButton.icon(
                    onPressed: () {
                      _navigateToHome();
                    },
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: const Text('Regresar al Home'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[100],
                      foregroundColor: Colors.grey[700],
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.grey[300]!),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      minimumSize: const Size(double.infinity, 48),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Main content
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      spreadRadius: 2,
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top bar
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(18),
                          topRight: Radius.circular(18),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            spreadRadius: 1,
                            blurRadius: 3,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          // Botón de regreso al home
                          IconButton(
                            onPressed: _navigateToHome,
                            icon: const Icon(
                              Icons.arrow_back_ios,
                              color: Colors.purple,
                              size: 20,
                            ),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.purple.withOpacity(0.1),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Text(
                            _getPageTitle(),
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const Spacer(),
                          // Barra de búsqueda mejorada
                          Container(
                            width: 300,
                            height: 45,
                            decoration: BoxDecoration(
                              color: Colors.grey[50],
                              borderRadius: BorderRadius.circular(25),
                              border: Border.all(
                                color: Colors.purple.withOpacity(0.2),
                                width: 1.5,
                              ),
                            ),
                            child: TextField(
                              decoration: InputDecoration(
                                prefixIcon: Icon(
                                  Icons.search,
                                  color: Colors.purple[300],
                                  size: 22,
                                ),
                                hintText: 'Buscar usuarios...',
                                hintStyle: TextStyle(
                                  color: Colors.grey[400],
                                  fontSize: 14,
                                ),
                                filled: true,
                                fillColor: Colors.transparent,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                  horizontal: 20,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(25),
                                  borderSide: BorderSide.none,
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(25),
                                  borderSide: BorderSide(
                                    color: Colors.purple,
                                    width: 2,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          // Filtro mejorado
                          Container(
                            height: 45,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.purple.withOpacity(0.3),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.grey.withOpacity(0.1),
                                  spreadRadius: 1,
                                  blurRadius: 3,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: filter,
                                icon: Icon(
                                  Icons.filter_list,
                                  color: Colors.purple[300],
                                ),
                                style: const TextStyle(
                                  color: Colors.black87,
                                  fontSize: 14,
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'Filter',
                                    child: Text('Todos los usuarios'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Activos',
                                    child: Text('Usuarios activos'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Inactivos',
                                    child: Text('Usuarios inactivos'),
                                  ),
                                ],
                                onChanged: (value) {
                                  setState(() {
                                    filter = value ?? 'Filter';
                                  });
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Main content based on current view
                    Expanded(child: _buildMainContent()),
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

class _SidebarItem extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool selected;
  final VoidCallback? onTap;

  const _SidebarItem({
    required this.icon,
    required this.text,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 20),
      decoration: BoxDecoration(
        gradient: selected
            ? LinearGradient(colors: [Colors.purple[100]!, Colors.purple[50]!])
            : null,
        borderRadius: BorderRadius.circular(12),
        border: selected
            ? Border.all(color: Colors.purple.withOpacity(0.3))
            : null,
      ),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: selected ? Colors.purple : Colors.grey[100],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: selected ? Colors.white : Colors.grey[600],
            size: 20,
          ),
        ),
        title: Text(
          text,
          style: TextStyle(
            color: selected ? Colors.purple[700] : Colors.black87,
            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
            fontSize: 14,
          ),
        ),
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onTap: onTap,
      ),
    );
  }
}

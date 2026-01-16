import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'auth_provider.dart';
import 'config.dart';

class AdminPanel extends StatefulWidget {
  const AdminPanel({super.key});

  @override
  _AdminPanelState createState() => _AdminPanelState();
}

class _AdminPanelState extends State<AdminPanel> with TickerProviderStateMixin {
  List<dynamic> _usuarios = [];
  List<dynamic> _roles = [];
  Map<String, dynamic> _statistics = {};
  List<dynamic> _reportes = [];
  bool _cargando = true;
  bool _cargandoStats = true;
  bool _isLoadingReportes = false;
  String _mensaje = '';
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3, // Usuarios, Estadísticas, Reportes
      vsync: this,
    );
    _cargarDatos();
    _cargarEstadisticas();
    _loadReportes();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _cargarDatos() async {
    setState(() {
      _cargando = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.token == null) {
        throw Exception('No hay token de autenticación');
      }

      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/auth/admin/usuarios'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${authProvider.token}',
          'x-user-id': authProvider.id.toString(),
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _usuarios = data['usuarios'] ?? [];
          _roles = data['roles'] ?? [];
          _cargando = false;
        });
      } else {
        throw Exception('Error al cargar usuarios: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _mensaje = 'Error: ${e.toString()}';
        _cargando = false;
      });
    }
  }

  Future<void> _cargarEstadisticas() async {
    setState(() {
      _cargandoStats = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.token == null) {
        throw Exception('No hay token de autenticación');
      }

      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/auth/admin/statistics'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${authProvider.token}',
          'x-user-id': authProvider.id.toString(),
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _statistics = data['statistics'] ?? {};
          _cargandoStats = false;
        });
      } else {
        throw Exception('Error al cargar estadísticas: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _cargandoStats = false;
      });
    }
  }

  Future<void> _loadReportes() async {
    setState(() {
      _isLoadingReportes = true;
    });

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.token == null) {
        throw Exception('No hay token de autenticación');
      }

      final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/api/reportes'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${authProvider.token}',
          'x-user-id': authProvider.id.toString(),
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _reportes = data['reportes'] ?? [];
          _isLoadingReportes = false;
        });
      } else {
        throw Exception('Error al cargar reportes: ${response.statusCode}');
      }
    } catch (e) {
      setState(() {
        _isLoadingReportes = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: Text(
          'Panel de Administración',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: Colors.purple.shade600,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.purple.shade100,
          tabs: [
            Tab(icon: Icon(Icons.people), text: 'Usuarios'),
            Tab(icon: Icon(Icons.dashboard), text: 'Estadísticas'),
            Tab(icon: Icon(Icons.report), text: 'Reportes'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildUsuariosTab(),
          _buildEstadisticasResponsive(),
          _buildReportesTab(),
        ],
      ),
    );
  }

  Widget _buildUsuariosTab() {
    if (_cargando) {
      return Center(child: CircularProgressIndicator(color: Colors.purple));
    }

    return Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Gestión de Usuarios (${_usuarios.length})',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              IconButton(onPressed: _cargarDatos, icon: Icon(Icons.refresh)),
            ],
          ),
          SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: _usuarios.length,
              itemBuilder: (context, index) {
                final usuario = _usuarios[index];
                return Card(
                  margin: EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.purple.shade100,
                      child: Text(
                        usuario['nombre']?.substring(0, 1).toUpperCase() ?? 'U',
                        style: TextStyle(color: Colors.purple.shade700),
                      ),
                    ),
                    title: Text(usuario['nombre'] ?? 'Sin nombre'),
                    subtitle: Text(usuario['email'] ?? 'Sin email'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Switch(
                          value: usuario['activo'] ?? false,
                          onChanged: (value) {
                            // Implementar cambio de estado
                          },
                        ),
                        PopupMenuButton(
                          onSelected: (action) {
                            // Implementar acciones
                          },
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit, size: 16),
                                  SizedBox(width: 8),
                                  Text('Editar'),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.delete,
                                    size: 16,
                                    color: Colors.red,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Eliminar',
                                    style: TextStyle(color: Colors.red),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEstadisticasResponsive() {
    if (_cargandoStats) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.purple),
            SizedBox(height: 16),
            Text(
              'Cargando estadísticas...',
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final isMobile = screenWidth < 768;
        final isTablet = screenWidth >= 768 && screenWidth < 1024;

        return SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildStatsHeader(isMobile),
              SizedBox(height: 24),
              _buildStatsCards(isMobile, isTablet),
              SizedBox(height: 24),
              _buildChartsResponsive(isMobile),
              SizedBox(height: 24),
              _buildActivitySummary(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatsHeader(bool isMobile) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isMobile ? 20 : 32),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.purple.shade600, Colors.purple.shade800],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withOpacity(0.3),
            blurRadius: 20,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.dashboard,
                  color: Colors.white,
                  size: isMobile ? 24 : 32,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dashboard de Estadísticas',
                      style: TextStyle(
                        fontSize: isMobile ? 20 : 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Panel de control y métricas en tiempo real',
                      style: TextStyle(
                        fontSize: isMobile ? 14 : 16,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCards(bool isMobile, bool isTablet) {
    int crossAxisCount = 2;
    if (!isMobile && !isTablet) {
      crossAxisCount = 4; // Desktop
    } else if (isTablet) {
      crossAxisCount = 3; // Tablet
    }

    return GridView.count(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      crossAxisCount: crossAxisCount,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: isMobile ? 1.1 : 1.3,
      children: [
        _buildStatCard(
          'Usuarios Totales',
          '${_statistics['totalUsuarios'] ?? 0}',
          Icons.people,
          Colors.blue,
          'Registrados',
        ),
        _buildStatCard(
          'Usuarios Activos',
          '${_statistics['usuariosActivos'] ?? 0}',
          Icons.person_outline,
          Colors.green,
          'Conectados',
        ),
        _buildStatCard(
          'Total Mascotas',
          '${_statistics['totalMascotas'] ?? 0}',
          Icons.pets,
          Colors.orange,
          'Registradas',
        ),
        _buildStatCard(
          'En Línea Ahora',
          '${_statistics['usuariosOnline'] ?? 0}',
          Icons.circle,
          Colors.red,
          'Online',
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
    String subtitle,
  ) {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 15,
            offset: Offset(0, 5),
          ),
        ],
        border: Border.all(color: color.withOpacity(0.1), width: 1),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.grey[700],
            ),
            textAlign: TextAlign.center,
          ),
          Text(
            subtitle,
            style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildChartsResponsive(bool isMobile) {
    if (isMobile) {
      return Column(
        children: [
          _buildSimpleChart('Estado de Usuarios', Icons.pie_chart),
          SizedBox(height: 16),
          _buildSimpleChart('Actividad Semanal', Icons.bar_chart),
        ],
      );
    } else {
      return Row(
        children: [
          Expanded(
            child: _buildSimpleChart('Estado de Usuarios', Icons.pie_chart),
          ),
          SizedBox(width: 16),
          Expanded(
            child: _buildSimpleChart('Actividad Semanal', Icons.bar_chart),
          ),
        ],
      );
    }
  }

  Widget _buildSimpleChart(String title, IconData icon) {
    return Container(
      constraints: BoxConstraints(minHeight: 200, maxHeight: 300),
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.purple, size: 24),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[800],
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 20),
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.purple.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, size: 48, color: Colors.purple),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Gráfico optimizado',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    _getChartData(title),
                    style: TextStyle(
                      color: Colors.purple,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getChartData(String title) {
    if (title.contains('Usuario')) {
      final total = _statistics['totalUsuarios'] ?? 0;
      final activos = _statistics['usuariosActivos'] ?? 0;
      return '$activos/$total activos';
    } else if (title.contains('Actividad')) {
      final sesiones = _statistics['sesionesEstaSemana'] ?? 0;
      return '$sesiones sesiones';
    }
    return 'Sin datos';
  }

  Widget _buildActivitySummary() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.update, color: Colors.blue, size: 24),
              SizedBox(width: 12),
              Text(
                'Resumen de Actividad',
                style: TextStyle(
                  color: Colors.blue.shade700,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          Text(
            'Última actualización: ${DateTime.now().toString().substring(0, 16)}',
            style: TextStyle(color: Colors.blue.shade600, fontSize: 14),
          ),
          SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'El sistema está funcionando correctamente. Todas las métricas están dentro de los parámetros normales.',
                  style: TextStyle(color: Colors.blue.shade700, fontSize: 14),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  _cargarEstadisticas();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
                child: Text('Actualizar'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReportesTab() {
    if (_isLoadingReportes) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Colors.purple),
            SizedBox(height: 16),
            Text('Cargando reportes...'),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Reportes (${_reportes.length})',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              IconButton(onPressed: _loadReportes, icon: Icon(Icons.refresh)),
            ],
          ),
          SizedBox(height: 16),
          Expanded(
            child: _reportes.isEmpty
                ? _buildEmptyReportsState()
                : _buildReportsList(),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyReportsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.report_outlined, size: 64, color: Colors.grey[400]),
          SizedBox(height: 16),
          Text(
            'No hay reportes disponibles',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Los reportes aparecerán aquí cuando los usuarios los envíen',
            style: TextStyle(fontSize: 14, color: Colors.grey[500]),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildReportsList() {
    return ListView.builder(
      itemCount: _reportes.length,
      itemBuilder: (context, index) {
        final reporte = _reportes[index];
        return _buildReportCard(reporte);
      },
    );
  }

  Widget _buildReportCard(Map<String, dynamic> reporte) {
    final fechaCreacion = DateTime.parse(reporte['fecha_creacion']);
    final tiempoTranscurrido = DateTime.now().difference(fechaCreacion);

    return Card(
      margin: EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.report_problem,
                    color: Colors.red.shade600,
                    size: 20,
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reporte['tipo'] ?? 'Reporte',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        reporte['descripcion'] ?? 'Sin descripción',
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Hace ${_formatTimeAgo(tiempoTranscurrido)}',
                        style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => _resolveReport(reporte['id'], 'warning'),
                  icon: Icon(Icons.warning, size: 16),
                  label: Text('Advertir'),
                  style: TextButton.styleFrom(foregroundColor: Colors.orange),
                ),
                SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () => _resolveReport(reporte['id'], 'ban'),
                  icon: Icon(Icons.block, size: 16),
                  label: Text('Banear'),
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                ),
                SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () => _resolveReport(reporte['id'], 'dismiss'),
                  icon: Icon(Icons.check, size: 16),
                  label: Text('Descartar'),
                  style: TextButton.styleFrom(foregroundColor: Colors.green),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTimeAgo(Duration duration) {
    if (duration.inDays > 0) {
      return '${duration.inDays} día${duration.inDays > 1 ? 's' : ''}';
    } else if (duration.inHours > 0) {
      return '${duration.inHours} hora${duration.inHours > 1 ? 's' : ''}';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes} minuto${duration.inMinutes > 1 ? 's' : ''}';
    } else {
      return 'unos segundos';
    }
  }

  Future<void> _resolveReport(int reportId, String action) async {
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/api/reportes/$reportId/resolve'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${authProvider.token}',
          'x-user-id': authProvider.id.toString(),
        },
        body: json.encode({'action': action}),
      );

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Reporte procesado correctamente'),
            backgroundColor: Colors.green,
          ),
        );
        await _loadReportes();
      } else {
        throw Exception('Error al procesar reporte: ${response.statusCode}');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al procesar reporte: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

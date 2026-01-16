import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:async';

// Clase para manejar información de roles
class UserRole {
  final int? id;
  final String nombre;
  final String descripcion;
  final Map<String, dynamic> permisos;

  UserRole({
    this.id,
    required this.nombre,
    required this.descripcion,
    required this.permisos,
  });

  // Método para verificar si el usuario tiene un permiso específico
  bool tienePermiso(String recurso, String accion) {
    try {
      return permisos[recurso]?[accion] == true;
    } catch (e) {
      return false;
    }
  }

  // Método para verificar si es administrador
  bool get esAdmin => nombre == 'administrador';

  // Método para verificar si es moderador
  bool get esModerador => nombre == 'moderador';

  // Método para verificar si es usuario normal
  bool get esUsuario => nombre == 'usuario';

  factory UserRole.fromJson(Map<String, dynamic> json) {
    return UserRole(
      id: json['id'],
      nombre: json['nombre'] ?? 'usuario',
      descripcion: json['descripcion'] ?? 'Usuario normal',
      permisos: json['permisos'] ?? {},
    );
  }
}

class AuthProvider extends ChangeNotifier {
  bool _isLoggedIn = false;
  int? _id;
  String? _nombres;
  String? _apellidos;
  String? _correo;
  String? _token; // Agregar token
  String? _genero;
  String? _ubicacion;
  int? _edad;
  DateTime? _fechaNacimiento;
  String? _fotoPerfilUrl;
  double? _latitud;
  double? _longitud;
  UserRole? _rol;

  // Variables para control de inactividad
  Timer? _inactivityTimer;
  static const Duration _inactivityTimeout = Duration(minutes: 3);
  Function? _onAutoLogout;

  bool get isLoggedIn => _isLoggedIn;
  int? get id => _id;
  String? get nombres => _nombres;
  String? get apellidos => _apellidos;
  String? get correo => _correo;
  String? get token => _token; // Getter para el token
  String? get genero => _genero;
  String? get ubicacion => _ubicacion;
  int? get edad => _edad;
  DateTime? get fechaNacimiento => _fechaNacimiento;
  String? get fotoPerfilUrl => _fotoPerfilUrl;
  double? get latitud => _latitud;
  double? get longitud => _longitud;
  UserRole? get rol => _rol;

  // Getters adicionales para compatibilidad
  String? get nombre => _nombres;

  // Métodos de conveniencia para roles
  bool get esAdmin => _rol?.esAdmin ?? false;
  bool get esModerador => _rol?.esModerador ?? false;
  bool get esUsuario => _rol?.esUsuario ?? true;

  // Método para verificar permisos
  bool tienePermiso(String recurso, String accion) {
    return _rol?.tienePermiso(recurso, accion) ?? false;
  }

  void login({
    required int id,
    required String nombres,
    required String apellidos,
    required String correo,
    required String genero,
    required String ubicacion,
    required DateTime fechaNacimiento,
    int? edad,
    String? fotoPerfilUrl,
    double? latitud,
    double? longitud,
    UserRole? rol,
    String? token, // Agregar token en el login
  }) async {
    print('🔍 DEBUG AuthProvider.login() - ANTES de sobrescribir:');
    print('   - _fotoPerfilUrl actual: "$_fotoPerfilUrl"');
    print('   - fotoPerfilUrl del servidor: "$fotoPerfilUrl"');

    _isLoggedIn = true;
    _id = id;
    _nombres = nombres;
    _apellidos = apellidos;
    _correo = correo;
    _genero = genero;
    _ubicacion = ubicacion;
    _edad = edad;
    _fechaNacimiento = fechaNacimiento;
    _fotoPerfilUrl = fotoPerfilUrl;
    _latitud = latitud;
    _longitud = longitud;
    _rol =
        rol ??
        UserRole(
          nombre: 'usuario',
          descripcion: 'Usuario normal',
          permisos: {},
        );
    _token = token; // Asignar token

    print('🔍 DEBUG AuthProvider.login() - DESPUÉS de sobrescribir:');
    print('   - _fotoPerfilUrl nueva: "$_fotoPerfilUrl"');

    // Guardar datos en SharedPreferences
    await _saveUserData();

    // Iniciar temporizador de inactividad
    _startInactivityTimer();

    notifyListeners();
  }

  void updateUserData({
    String? nombres,
    String? apellidos,
    String? correo,
    String? genero,
    String? ubicacion,
    int? edad,
    DateTime? fechaNacimiento,
    String? fotoPerfilUrl,
    double? latitud,
    double? longitud,
    UserRole? rol,
    String? token, // Agregar token en la actualización
  }) async {
    if (nombres != null) _nombres = nombres;
    if (apellidos != null) _apellidos = apellidos;
    if (correo != null) _correo = correo;
    if (genero != null) _genero = genero;
    if (ubicacion != null) _ubicacion = ubicacion;
    if (edad != null) _edad = edad;
    if (fechaNacimiento != null) _fechaNacimiento = fechaNacimiento;
    if (fotoPerfilUrl != null) {
      print(
        '🔍 DEBUG AuthProvider: Actualizando fotoPerfilUrl de "${_fotoPerfilUrl}" a "$fotoPerfilUrl"',
      );
      _fotoPerfilUrl = fotoPerfilUrl;
    }
    if (latitud != null) _latitud = latitud;
    if (longitud != null) _longitud = longitud;
    if (rol != null) _rol = rol;
    if (token != null) _token = token; // Actualizar token

    // Guardar cambios en SharedPreferences
    await _saveUserData();
    notifyListeners();
  }

  void logout() async {
    _isLoggedIn = false;
    _id = null;
    _nombres = null;
    _apellidos = null;
    _correo = null;
    _genero = null;
    _ubicacion = null;
    _edad = null;
    _fechaNacimiento = null;
    _fotoPerfilUrl = null;
    _latitud = null;
    _longitud = null;
    _rol = null;
    _token = null; // Limpiar token

    // Cancelar el temporizador de inactividad
    _stopInactivityTimer();

    // Limpiar datos guardados
    await _clearUserData();
    notifyListeners();
  }

  // Métodos para manejar inactividad
  void setAutoLogoutCallback(Function? callback) {
    _onAutoLogout = callback;
  }

  void _startInactivityTimer() {
    _stopInactivityTimer(); // Cancelar timer anterior si existe
    _inactivityTimer = Timer(_inactivityTimeout, () {
      print('🕐 Logout automático por inactividad (3 minutos)');
      _performAutoLogout();
    });
  }

  void _stopInactivityTimer() {
    _inactivityTimer?.cancel();
    _inactivityTimer = null;
  }

  void _performAutoLogout() {
    if (_isLoggedIn) {
      logout();
      if (_onAutoLogout != null) {
        _onAutoLogout!();
      }
    }
  }

  void resetInactivityTimer() {
    if (_isLoggedIn) {
      _startInactivityTimer();
    }
  }

  void setToken(String token) {
    _token = token;
    notifyListeners();
  }

  Map<String, String> get headers => {
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
    if (_id != null) 'x-user-id': _id.toString(),
  };

  // ===== MÉTODOS DE PERSISTENCIA =====

  Future<void> _saveUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isLoggedIn', _isLoggedIn);
      if (_id != null) await prefs.setInt('id', _id!);
      if (_nombres != null) await prefs.setString('nombres', _nombres!);
      if (_apellidos != null) await prefs.setString('apellidos', _apellidos!);
      if (_correo != null) await prefs.setString('correo', _correo!);
      if (_genero != null) await prefs.setString('genero', _genero!);
      if (_ubicacion != null) await prefs.setString('ubicacion', _ubicacion!);
      if (_edad != null) await prefs.setInt('edad', _edad!);
      if (_fechaNacimiento != null)
        await prefs.setString(
          'fechaNacimiento',
          _fechaNacimiento!.toIso8601String(),
        );
      if (_fotoPerfilUrl != null) {
        await prefs.setString('fotoPerfilUrl', _fotoPerfilUrl!);
        print(
          '🔍 DEBUG _saveUserData: Guardando fotoPerfilUrl en SharedPreferences: $_fotoPerfilUrl',
        );
      }
      if (_latitud != null) await prefs.setDouble('latitud', _latitud!);
      if (_longitud != null) await prefs.setDouble('longitud', _longitud!);
      if (_token != null) await prefs.setString('token', _token!);
      if (_rol != null) {
        await prefs.setString(
          'rol',
          jsonEncode({
            'id': _rol!.id,
            'nombre': _rol!.nombre,
            'descripcion': _rol!.descripcion,
            'permisos': _rol!.permisos,
          }),
        );
      }
    } catch (e) {
      print('Error guardando datos del usuario: $e');
    }
  }

  Future<void> loadUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isLoggedIn = prefs.getBool('isLoggedIn') ?? false;

      if (_isLoggedIn) {
        _id = prefs.getInt('id');
        _nombres = prefs.getString('nombres');
        _apellidos = prefs.getString('apellidos');
        _correo = prefs.getString('correo');
        _genero = prefs.getString('genero');
        _ubicacion = prefs.getString('ubicacion');
        _edad = prefs.getInt('edad');
        _fotoPerfilUrl = prefs.getString('fotoPerfilUrl');
        print(
          '🔍 DEBUG loadUserData: fotoPerfilUrl cargada desde SharedPreferences: $_fotoPerfilUrl',
        );
        _latitud = prefs.getDouble('latitud');
        _longitud = prefs.getDouble('longitud');
        _token = prefs.getString('token');

        final fechaString = prefs.getString('fechaNacimiento');
        if (fechaString != null) {
          _fechaNacimiento = DateTime.parse(fechaString);
        }

        final rolString = prefs.getString('rol');
        if (rolString != null) {
          final rolData = jsonDecode(rolString);
          _rol = UserRole.fromJson(rolData);
        }

        // Si el usuario ya estaba logueado, iniciar el temporizador de inactividad
        _startInactivityTimer();
      }
      notifyListeners();
    } catch (e) {
      print('Error cargando datos del usuario: $e');
    }
  }

  Future<void> _clearUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
    } catch (e) {
      print('Error limpiando datos del usuario: $e');
    }
  }
}

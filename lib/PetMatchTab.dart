import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'auth_provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:math' as math;
import 'config.dart';

class PetMatchTab extends StatefulWidget {
  const PetMatchTab({super.key});

  @override
  State<PetMatchTab> createState() => _PetMatchTabState();
}

class _PetMatchTabState extends State<PetMatchTab> {
  List<Map<String, dynamic>> availablePets = [];
  int currentPetIndex = 0;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPetsForMatching();
  }

  Future<void> _loadPetsForMatching() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final myUserId = authProvider.id;
    final myLatitude = authProvider.latitud;
    final myLongitude = authProvider.longitud;

    try {
      final response = await http.get(
        Uri.parse('${AppConfig.authEndpoint}/pets/for-matching/$myUserId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        List<Map<String, dynamic>> pets = List<Map<String, dynamic>>.from(
          data['pets'],
        );

        // Si tenemos coordenadas, ordenar por distancia
        if (myLatitude != null && myLongitude != null) {
          pets.sort((a, b) {
            double distA = _calculateDistance(
              myLatitude,
              myLongitude,
              a['owner_latitude'],
              a['owner_longitude'],
            );
            double distB = _calculateDistance(
              myLatitude,
              myLongitude,
              b['owner_latitude'],
              b['owner_longitude'],
            );
            return distA.compareTo(distB);
          });
        }

        setState(() {
          availablePets = pets;
          isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading pets: $e');
      setState(() {
        isLoading = false;
      });
    }
  }

  double _calculateDistance(
    double lat1,
    double lon1,
    double? lat2,
    double? lon2,
  ) {
    if (lat2 == null || lon2 == null) return double.infinity;

    const double earthRadius = 6371; // Radio de la tierra en km
    double dLat = _degreesToRadians(lat2 - lat1);
    double dLon = _degreesToRadians(lon2 - lon1);

    double a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_degreesToRadians(lat1)) *
            math.cos(_degreesToRadians(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);

    double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthRadius * c;
  }

  double _degreesToRadians(double degrees) {
    return degrees * (math.pi / 180);
  }

  void _handleLike() {
    _processMatch(true);
  }

  void _handleDislike() {
    _processMatch(false);
  }

  void _processMatch(bool isLike) {
    if (availablePets.isEmpty) return;

    final currentPet = availablePets[currentPetIndex];

    // Aquí puedes enviar la decisión al backend
    _sendMatchDecision(currentPet['id'], isLike);

    setState(() {
      if (currentPetIndex < availablePets.length - 1) {
        currentPetIndex++;
      } else {
        // No hay más mascotas, recargar
        _loadPetsForMatching();
        currentPetIndex = 0;
      }
    });
  }

  Future<void> _sendMatchDecision(int petId, bool isLike) async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final myUserId = authProvider.id;

    try {
      await http.post(
        Uri.parse('${AppConfig.authEndpoint}/match-decision'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'user_id': myUserId,
          'pet_id': petId,
          'decision': isLike ? 'like' : 'dislike',
        }),
      );
    } catch (e) {
      print('Error sending match decision: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFB200D6), // Purple shade
              Color(0xFFFFC1E3), // Pink shade
            ],
          ),
        ),
        child: Column(
          children: [
            // Header
            Container(
              color: const Color(0xFFB200D6),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                children: [
                  // Paw icon
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white,
                    ),
                    child: const Icon(
                      Icons.pets,
                      color: Color(0xFFB200D6),
                      size: 32,
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'PET MATCH',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 36,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ),
            // User avatar and name
            Padding(
              padding: const EdgeInsets.only(top: 16, left: 24),
              child: Row(
                children: [
                  Consumer<AuthProvider>(
                    builder: (context, authProvider, _) {
                      return CircleAvatar(
                        radius: 24,
                        backgroundImage:
                            (authProvider.fotoPerfilUrl != null &&
                                authProvider.fotoPerfilUrl!.isNotEmpty)
                            ? NetworkImage(authProvider.fotoPerfilUrl!)
                            : const AssetImage('assets/images/logo.jpg')
                                  as ImageProvider,
                      );
                    },
                  ),
                  const SizedBox(width: 12),
                  Consumer<AuthProvider>(
                    builder: (context, authProvider, _) {
                      return Text(
                        '${authProvider.nombres ?? ''} ${authProvider.apellidos ?? ''}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Main card and buttons
            Expanded(
              child: Center(
                child: isLoading
                    ? const CircularProgressIndicator()
                    : availablePets.isEmpty
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.location_off,
                            size: 64,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No hay matches en tu zona',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[600],
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Aún no hay suficientes usuarios registrados\nen tu área. ¡Invita a tus amigos!',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[500],
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            onPressed: () {
                              setState(() {
                                isLoading = true;
                              });
                              _loadPetsForMatching();
                            },
                            icon: const Icon(Icons.refresh),
                            label: const Text('Buscar de nuevo'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFB200D6),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Card
                          Container(
                            width: 400,
                            height: 600,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: const Color(0xFFB200D6),
                                width: 2,
                              ),
                              borderRadius: BorderRadius.circular(24),
                              color: Colors.white,
                            ),
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(22),
                                  child:
                                      availablePets[currentPetIndex]['foto_url'] !=
                                          null
                                      ? Image.network(
                                          '${AppConfig.apiBaseUrl}${availablePets[currentPetIndex]['foto_url']}',
                                          width: 400,
                                          height: 600,
                                          fit: BoxFit.cover,
                                          loadingBuilder: (context, child, loadingProgress) {
                                            if (loadingProgress == null) {
                                              return child;
                                            }
                                            return Container(
                                              width: 400,
                                              height: 600,
                                              color: Colors.grey[200],
                                              child: Center(
                                                child: CircularProgressIndicator(
                                                  color: Color(0xFFB200D6),
                                                  value:
                                                      loadingProgress
                                                              .expectedTotalBytes !=
                                                          null
                                                      ? loadingProgress
                                                                .cumulativeBytesLoaded /
                                                            loadingProgress
                                                                .expectedTotalBytes!
                                                      : null,
                                                ),
                                              ),
                                            );
                                          },
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                                return Container(
                                                  width: 400,
                                                  height: 600,
                                                  color: Colors.grey[300],
                                                  child: Column(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      Icon(
                                                        Icons.pets,
                                                        size: 64,
                                                        color: Colors.grey[500],
                                                      ),
                                                      const SizedBox(
                                                        height: 16,
                                                      ),
                                                      Text(
                                                        'Foto no disponible',
                                                        style: TextStyle(
                                                          fontSize: 16,
                                                          color:
                                                              Colors.grey[600],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                              },
                                        )
                                      : Container(
                                          width: 400,
                                          height: 600,
                                          color: Colors.grey[300],
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                Icons.pets,
                                                size: 64,
                                                color: Colors.grey[500],
                                              ),
                                              const SizedBox(height: 16),
                                              Text(
                                                'Sin foto',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  color: Colors.grey[600],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                ),
                                Positioned(
                                  left: 16,
                                  bottom: 32,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        availablePets[currentPetIndex]['nombre'] ??
                                            'Mascota',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 22,
                                          shadows: [
                                            Shadow(
                                              blurRadius: 4,
                                              color: Colors.black54,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${availablePets[currentPetIndex]['especie']} • ${availablePets[currentPetIndex]['edad']} años',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          shadows: [
                                            Shadow(
                                              blurRadius: 4,
                                              color: Colors.black54,
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.location_on,
                                            color: Colors.white,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            _getDistanceText(
                                              availablePets[currentPetIndex],
                                            ),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 15,
                                              shadows: [
                                                Shadow(
                                                  blurRadius: 4,
                                                  color: Colors.black54,
                                                ),
                                              ],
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
                          const SizedBox(height: 32),
                          // Like/Dislike buttons
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Dislike
                              Material(
                                color: const Color(0xFFFF5A8A),
                                shape: const CircleBorder(),
                                elevation: 4,
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: _handleDislike,
                                  child: const SizedBox(
                                    width: 64,
                                    height: 64,
                                    child: Center(
                                      child: Icon(
                                        Icons.close,
                                        color: Colors.white,
                                        size: 40,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 64),
                              // Like
                              Material(
                                color: const Color(0xFF4CAF50),
                                shape: const CircleBorder(),
                                elevation: 4,
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: _handleLike,
                                  child: const SizedBox(
                                    width: 64,
                                    height: 64,
                                    child: Center(
                                      child: Icon(
                                        Icons.favorite,
                                        color: Colors.white,
                                        size: 40,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 32),
                          // Bottom buttons
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _BottomIconButton(
                                icon: Icons.refresh,
                                onTap: () {
                                  setState(() {
                                    isLoading = true;
                                    currentPetIndex = 0;
                                  });
                                  _loadPetsForMatching();
                                },
                              ),
                              const SizedBox(width: 32),
                              _BottomIconButton(
                                icon: Icons.chat_bubble_outline,
                                onTap: () {
                                  Navigator.pushNamed(context, '/chat_list');
                                },
                              ),
                              const SizedBox(width: 32),
                              _BottomIconButton(
                                icon: Icons.star_border,
                                onTap: () {
                                  _showMatchPreferences();
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getDistanceText(Map<String, dynamic> pet) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final myLatitude = authProvider.latitud;
    final myLongitude = authProvider.longitud;

    if (myLatitude != null &&
        myLongitude != null &&
        pet['owner_latitude'] != null &&
        pet['owner_longitude'] != null) {
      double distance = _calculateDistance(
        myLatitude,
        myLongitude,
        pet['owner_latitude'],
        pet['owner_longitude'],
      );
      return '${distance.toStringAsFixed(1)} km away';
    }
    return 'Ubicación no disponible';
  }

  void _showMatchPreferences() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Preferencias de Match'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Esta función estará disponible pronto.'),
              const SizedBox(height: 16),
              const Text('Podrás configurar:'),
              const SizedBox(height: 8),
              const Text('• Distancia máxima de búsqueda'),
              const Text('• Género preferido'),
              const Text('• Especies preferidas'),
              const Text('• Estado de relación'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }
}

class _BottomIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _BottomIconButton({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 4,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 56,
          height: 56,
          child: Center(child: Icon(icon, color: Colors.black, size: 32)),
        ),
      ),
    );
  }
}

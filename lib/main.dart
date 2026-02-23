import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:geolocator/geolocator.dart' as geo;
import 'package:mapboxapp/pulse_layer.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Read the access token from the command line argument or fallback to hardcoded
  final envToken = const String.fromEnvironment('MAPBOX_ACCESS_TOKEN');
  final accessToken = envToken;
  MapboxOptions.setAccessToken(accessToken);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Mapbox App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const MapScreen(),
    );
  }
}

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  MapboxMap? mapboxMap;
  CircleAnnotationManager? circleAnnotationManager;
  geo.Position? userPosition;

  late PulseLayer pulseLayer;

  @override
  void initState() {
    super.initState();
    _determinePosition().then((position) {
      if (mounted) {
        setState(() {
          userPosition = position;
        });
        _updateMapLocation();
      }
    });
  }

  /// Determine the current position of the device.
  Future<geo.Position?> _determinePosition() async {
    bool serviceEnabled;
    geo.LocationPermission permission;

    serviceEnabled = await geo.Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return null;
    }

    permission = await geo.Geolocator.checkPermission();
    if (permission == geo.LocationPermission.denied) {
      permission = await geo.Geolocator.requestPermission();
      if (permission == geo.LocationPermission.denied) {
        return null;
      }
    }

    if (permission == geo.LocationPermission.deniedForever) {
      return null;
    }

    return await geo.Geolocator.getCurrentPosition();
  }

  void _onMapCreated(MapboxMap mapboxMap) async {
    this.mapboxMap = mapboxMap;
    pulseLayer = PulseLayer(mapboxMap);
    await pulseLayer.initPulse(0, 0);
    mapboxMap.annotations.createCircleAnnotationManager().then((manager) {
      circleAnnotationManager = manager;
      _updateMapLocation();
    });
  }

  void _updateMapLocation() {
    if (mapboxMap == null ||
        userPosition == null ||
        circleAnnotationManager == null) {
      return;
    }

    final point = Point(
      coordinates: Position(userPosition!.longitude, userPosition!.latitude),
    );

    // Initial camera position
    mapboxMap!.setCamera(CameraOptions(center: point, zoom: 14.0, pitch: 60.0));
    pulseLayer.updatePulseLocation(
      userPosition!.latitude,
      userPosition!.longitude,
    );

    // Add circle marker
    circleAnnotationManager!.create(
      CircleAnnotationOptions(
        geometry: point,
        circleColor: Colors.blue.toARGB32(),
        circleRadius: 8.0,
        circleStrokeColor: Colors.white.toARGB32(),
        circleStrokeWidth: 2.0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mapbox Map'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: userPosition == null
          ? const Center(child: CircularProgressIndicator())
          : MapWidget(
              key: const ValueKey('mapWidget'),
              onMapCreated: _onMapCreated,
            ),
    );
  }
}

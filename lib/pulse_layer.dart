import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

class PulseLayer {
  static const String _pulseSourceId = "user-pulse-source";
  static const String _pulseLayerId = "user-pulse-layer";
  static const _pulseLayerInnerId = "sonar-pulse-inner";
  Timer? _sonarTimer;
  late MapboxMap mapboxMap;

  PulseLayer(this.mapboxMap);

  Future<void> initPulse(double lat, double lng) async {
    await _setupPulse();
    await updatePulseLocation(lat, lng);
    startSonarPulse();
  }

  void startSonarPulse() async {
    _sonarTimer?.cancel();
    final style = mapboxMap.style;

    _sonarTimer = Timer.periodic(const Duration(milliseconds: 2400), (
      timer,
    ) async {
      _triggerSinglePulse(style, _pulseLayerId);

      Future.delayed(const Duration(milliseconds: 600), () {
        _triggerSinglePulse(style, _pulseLayerInnerId);
      });
    });
  }

  Future<void> _triggerSinglePulse(StyleManager style, String layerId) async {
    try {
      await style.setStyleLayerProperty(
        layerId,
        "circle-radius-transition",
        jsonEncode({"duration": 0}),
      );
      await style.setStyleLayerProperty(layerId, "circle-radius", 0.0);
      await style.setStyleLayerProperty(
        layerId,
        "circle-opacity",
        0.6,
      ); // Slightly dimmer

      await Future.delayed(const Duration(milliseconds: 100));

      await style.setStyleLayerProperty(
        layerId,
        "circle-radius-transition",
        jsonEncode({"duration": 1800}),
      );
      await style.setStyleLayerProperty(
        layerId,
        "circle-opacity-transition",
        jsonEncode({"duration": 1800}),
      );

      await style.setStyleLayerProperty(layerId, "circle-radius", 90.0);
      await style.setStyleLayerProperty(layerId, "circle-opacity", 0.0);
    } catch (e) {
      debugPrint("Layer $layerId sync error: $e");
    }
  }

  Future<void> updatePulseLocation(double lat, double lng) async {
    final source =
        await mapboxMap.style.getSource(_pulseSourceId) as GeoJsonSource;
    await source.updateGeoJSON(
      jsonEncode({
        "type": "Feature",
        "geometry": {
          "type": "Point",
          "coordinates": [lng, lat],
        },
      }),
    );
  }

  Future<void> _setupPulse() async {
    final style = mapboxMap.style;
    if (await style.styleSourceExists(_pulseSourceId)) return;

    await style.addSource(GeoJsonSource(id: _pulseSourceId));

    await _createPulseLayer(style, _pulseLayerId);

    await _createPulseLayer(style, _pulseLayerInnerId);
  }

  Future<void> _createPulseLayer(StyleManager style, String id) async {
    await style.addLayer(
      CircleLayer(
        id: id,
        sourceId: _pulseSourceId,
        circleColor: const Color(0xFF0A84FF).toARGB32(),
        circleRadius: 0.0,
        circleOpacity: 0.8,
        circleStrokeWidth: 1.5,
        circleStrokeColor: const Color(0xFF5A5A5A).toARGB32(),
        circlePitchAlignment: CirclePitchAlignment.MAP,
      ),
    );
  }
}

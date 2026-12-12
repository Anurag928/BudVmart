import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../core/theme.dart';

/// Free OpenStreetMap view with the rider, the customer's door and the store.
/// The camera follows the rider as new positions arrive.
class LiveMap extends StatefulWidget {
  final LatLng? rider, home, store;
  final double height;
  const LiveMap({super.key, this.rider, this.home, this.store, this.height = 240});
  @override
  State<LiveMap> createState() => _LiveMapState();
}

class _LiveMapState extends State<LiveMap> {
  final ctrl = MapController();
  bool ready = false;

  List<LatLng> get pts => [widget.rider, widget.home, widget.store].whereType<LatLng>().toList();

  @override
  void didUpdateWidget(LiveMap old) {
    super.didUpdateWidget(old);
    if (ready && widget.rider != null && widget.rider != old.rider) _fit();
  }

  void _fit() {
    final p = pts;
    if (p.isEmpty) return;
    if (p.length == 1) {
      ctrl.move(p.first, 15);
    } else {
      ctrl.fitCamera(CameraFit.coordinates(coordinates: p, padding: const EdgeInsets.all(48), maxZoom: 16));
    }
  }

  Marker _pin(LatLng at, IconData icon, Color color, {bool pulse = false}) => Marker(
        point: at, width: 46, height: 46,
        child: Stack(alignment: Alignment.center, children: [
          if (pulse) const _Pulse(),
          Container(
            width: 34, height: 34,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 3),
                boxShadow: [BoxShadow(color: color.withOpacity(.4), blurRadius: 10, offset: const Offset(0, 4))]),
            child: Icon(icon, color: Colors.white, size: 17),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final p = pts;
    if (p.isEmpty) return const SizedBox.shrink();
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: widget.height,
        child: FlutterMap(
          mapController: ctrl,
          options: MapOptions(
            initialCenter: p.first, initialZoom: 14,
            initialCameraFit: p.length > 1 ? CameraFit.coordinates(coordinates: p, padding: const EdgeInsets.all(48), maxZoom: 16) : null,
            onMapReady: () => ready = true,
            interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
          ),
          children: [
            TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'com.budvmart.budvmart'),
            if (widget.rider != null && widget.home != null)
              PolylineLayer(polylines: [
                Polyline(points: [widget.rider!, widget.home!], strokeWidth: 4, color: C.leaf600.withOpacity(.7), pattern: StrokePattern.dashed(segments: const [10, 8])),
              ]),
            MarkerLayer(markers: [
              if (widget.store != null) _pin(widget.store!, Icons.storefront_rounded, C.marigold),
              if (widget.home != null) _pin(widget.home!, Icons.home_rounded, C.petal),
              if (widget.rider != null) _pin(widget.rider!, Icons.delivery_dining_rounded, C.leaf600, pulse: true),
            ]),
            const SimpleAttributionWidget(source: Text('OpenStreetMap contributors')),
          ],
        ),
      ),
    );
  }
}

class _Pulse extends StatefulWidget {
  const _Pulse();
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();
  @override
  void dispose() { c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: c,
        builder: (_, __) => Container(
          width: 20 + 26 * c.value, height: 20 + 26 * c.value,
          decoration: BoxDecoration(shape: BoxShape.circle, color: C.leaf500.withOpacity(.35 * (1 - c.value))),
        ),
      );
}

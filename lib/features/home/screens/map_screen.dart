import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/app_avatar.dart';
import '../../../core/utils/formatters.dart';
import '../../discovery/models/provider_model.dart';
import '../../../core/widgets/workin_icon.dart';

class MapItem {
  final String id;
  final String title;
  final String initials;
  final String label;
  final String? imageUrl;
  final LatLng location;
  final Color color;

  const MapItem({
    required this.id,
    required this.title,
    required this.initials,
    required this.label,
    this.imageUrl,
    required this.location,
    required this.color,
  });
}

class MapScreen extends StatefulWidget {
  final List<ProviderModel> providers;
  final bool embedded;
  final bool showFallbackMarkers;
  final double? radiusKm;
  final bool showRadiusCircle;
  final bool showProviderMarkers;
  final bool showUserLocationMarker;

  const MapScreen({
    super.key,
    this.providers = const [],
    this.embedded = false,
    this.showFallbackMarkers = true,
    this.radiusKm,
    this.showRadiusCircle = false,
    this.showProviderMarkers = true,
    this.showUserLocationMarker = false,
  });

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen>
    with AutomaticKeepAliveClientMixin {
  static const _initialCenter = LatLng(-23.5505, -46.6333);
  static const _initialZoom = 13.0;
  static const _markerColors = [
    AppColors.primary,
    Color(0xFF1ABC9C),
    Color(0xFF3498DB),
    Color(0xFFE67E22),
    Color(0xFF2D7FF9),
    Color(0xFF16A085),
    Color(0xFFB33771),
    Color(0xFF34495E),
  ];
  static const _fallbackLocations = [
    LatLng(-23.5489, -46.6388),
    LatLng(-23.5538, -46.6264),
    LatLng(-23.5572, -46.6417),
    LatLng(-23.5448, -46.6301),
    LatLng(-23.5625, -46.6352),
    LatLng(-23.5511, -46.6204),
    LatLng(-23.5464, -46.6469),
    LatLng(-23.5651, -46.6255),
  ];

  late final MapController _mapController;
  late List<MapItem> _items;
  late List<Marker> _markers;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _refreshMarkers();
  }

  @override
  void didUpdateWidget(covariant MapScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameProviders(oldWidget.providers, widget.providers) ||
        oldWidget.showFallbackMarkers != widget.showFallbackMarkers ||
        oldWidget.showProviderMarkers != widget.showProviderMarkers) {
      _refreshMarkers();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    final map = FlutterMap(
      mapController: _mapController,
      options: const MapOptions(
        initialCenter: _initialCenter,
        initialZoom: _initialZoom,
        interactionOptions: InteractionOptions(
          flags:
              InteractiveFlag.drag |
              InteractiveFlag.pinchMove |
              InteractiveFlag.pinchZoom,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
          subdomains: const ['a', 'b', 'c'],
          userAgentPackageName: 'com.workin.workin',
          keepBuffer: 1,
          panBuffer: 0,
          retinaMode: false,
          tileDisplay: const TileDisplay.instantaneous(),
        ),
        if (widget.showRadiusCircle && widget.radiusKm != null)
          CircleLayer(
            circles: [
              CircleMarker(
                point: _initialCenter,
                radius: widget.radiusKm! * 1000,
                useRadiusInMeter: true,
                color: AppColors.primary.withValues(alpha: 0.14),
                borderColor: AppColors.primary.withValues(alpha: 0.55),
                borderStrokeWidth: 2,
              ),
            ],
          ),
        MarkerLayer(
          markers: [
            if (widget.showUserLocationMarker)
              Marker(
                point: _initialCenter,
                width: 92,
                height: 92,
                alignment: Alignment.center,
                child: const _UserLocationMarker(),
              ),
            ..._markers,
          ],
        ),
      ],
    );

    final optimizedMap = RepaintBoundary(child: map);
    if (widget.embedded) return optimizedMap;
    return Scaffold(body: optimizedMap);
  }

  @override
  bool get wantKeepAlive => true;

  void _refreshMarkers() {
    if (!widget.showProviderMarkers) {
      _items = const [];
      _markers = const [];
      return;
    }

    _items = _itemsFromProviders(widget.providers);
    _markers = [
      for (final item in _items)
        Marker(
          point: item.location,
          width: 96,
          height: 44,
          alignment: Alignment.center,
          child: _MapMarker(item: item, onTap: () => _openItemDetails(item)),
        ),
    ];
  }

  bool _sameProviders(List<ProviderModel> a, List<ProviderModel> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id ||
          a[i].nome != b[i].nome ||
          a[i].precoFrom != b[i].precoFrom ||
          a[i].distanciaKm != b[i].distanciaKm ||
          a[i].location != b[i].location) {
        return false;
      }
    }
    return true;
  }

  List<MapItem> _itemsFromProviders(List<ProviderModel> providers) {
    if (providers.isEmpty && widget.showFallbackMarkers) {
      return const [
        MapItem(
          id: 'demo-cm',
          title: 'Carlos Mendes',
          initials: 'CM',
          label: 'R\$ 120',
          location: LatLng(-23.5489, -46.6388),
          color: AppColors.primary,
        ),
        MapItem(
          id: 'demo-ml',
          title: 'Mariana Lima',
          initials: 'ML',
          label: 'R\$ 95',
          location: LatLng(-23.5538, -46.6264),
          color: Color(0xFF1ABC9C),
        ),
      ];
    }

    if (providers.isEmpty) return const [];

    return [
      for (var i = 0; i < providers.length; i++)
        MapItem(
          id: providers[i].id,
          title: providers[i].nome,
          initials: _initials(providers[i].nome),
          label: _providerMapLabel(providers[i]),
          imageUrl: providers[i].fotoPerfil,
          location:
              providers[i].location ??
              _fallbackLocations[i % _fallbackLocations.length],
          color: _markerColors[i % _markerColors.length],
        ),
    ];
  }

  String _providerMapLabel(ProviderModel provider) {
    if (provider.categorias.isNotEmpty) return provider.categorias.first;
    if (provider.precoFrom != null) {
      return AppFormatters.currency(provider.precoFrom!);
    }
    if (provider.distanciaLabel.isNotEmpty) return provider.distanciaLabel;
    return provider.nome.split(' ').first;
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    if (parts.isEmpty) return 'PR';
    return parts.first
        .substring(0, parts.first.length.clamp(0, 2))
        .toUpperCase();
  }

  void _openItemDetails(MapItem item) {
    if (item.id.startsWith('demo-')) return;
    context.push('/providers/${item.id}');
  }
}

class _MapMarker extends StatelessWidget {
  final MapItem item;
  final VoidCallback onTap;

  const _MapMarker({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 20,
            top: 7,
            child: Container(
              constraints: const BoxConstraints(minWidth: 84, maxWidth: 112),
              padding: const EdgeInsets.fromLTRB(22, 6, 8, 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.black.withValues(alpha: 0.08)),
              ),
              child: Text(
                item.label.isEmpty ? item.title.split(' ').first : item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1A1A1A),
                ),
              ),
            ),
          ),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: item.color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2.5),
            ),
            child: ClipOval(
              child: AppAvatar(
                name: item.title,
                imageUrl: item.imageUrl,
                radius: 18,
              ),
            ),
          ),
          Positioned(
            left: 24,
            top: 26,
            child: WorkinIcon(
              WorkinIcons.localizacao,
              color: item.color,
              size: 18,
            ),
          ),
        ],
      ),
    );
  }
}

class _UserLocationMarker extends StatelessWidget {
  const _UserLocationMarker();

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 74,
          height: 74,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary, width: 3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: const WorkinIcon(
            WorkinIcons.minhaLocalizacao,
            color: AppColors.primary,
            size: 22,
          ),
        ),
      ],
    );
  }
}

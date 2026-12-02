import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

import '../../../core/util/formato.dart';
import '../../../domain/catalogo/local.dart';
import '../../state/ui_state.dart';
import '../../viewmodel/mapa/mapa_view_model.dart';
import '../../viewmodel/ubicacion/ubicacion_view_model.dart';
import '../../widgets/components.dart';
import '../../widgets/permiso_ubicacion.dart';
import '../catalogo/catalogo_screen.dart';

/// Mapa de comercios aliados (google_maps_flutter) con la ubicación del usuario (geolocator).
/// Si el usuario niega el permiso, el mapa sigue funcionando y se muestra una tarjeta que explica
/// cómo activarlo.
class MapaScreen extends StatefulWidget {
  const MapaScreen({super.key});

  @override
  State<MapaScreen> createState() => _MapaScreenState();
}

class _MapaScreenState extends State<MapaScreen> {
  GoogleMapController? _mapa;

  @override
  void initState() {
    super.initState();
    // Se pide el permiso al abrir la app (una vez); el resultado queda en el ViewModel.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<UbicacionViewModel>().actualizar();
    });
  }

  @override
  void dispose() {
    _mapa?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MapaViewModel>();
    final ubic = context.watch<UbicacionViewModel>();
    final e = vm.estado;

    return AlReanudar(
      // Volver de Ajustes: se vuelve a consultar el permiso sin mostrar diálogos.
      alReanudar: () => context.read<UbicacionViewModel>().actualizar(),
      hijo: switch (e.locales) {
        UiCargando<List<Local>>() => const LoadingState(),
        UiError<List<Local>>(:final error) => ErrorState(error: error, alReintentar: vm.cargar),
        UiVacio<List<Local>>() => Column(children: [
            PermisoUbicacionAviso(vm: ubic),
            const Expanded(
              child: EmptyState(
                titulo: 'Sin ubicaciones',
                mensaje: 'Los comercios aún no publicaron su ubicación.',
                icono: Icons.location_off_outlined,
              ),
            ),
          ]),
        UiExito<List<Local>>(:final datos, :final desdeCache) => _construirMapa(context, vm, ubic, datos, desdeCache),
      },
    );
  }

  Widget _construirMapa(BuildContext context, MapaViewModel vm, UbicacionViewModel ubic, List<Local> locales,
      bool desdeCache) {
    final e = vm.estado;
    final seleccionado = e.seleccionado;
    final posicion = ubic.estado.posicion;
    final inicio = posicion != null
        ? LatLng(posicion.latitud, posicion.longitud)
        : LatLng(locales.first.latitud!, locales.first.longitud!);

    final marcadores = {
      for (final l in locales)
        Marker(
          markerId: MarkerId('${l.id}'),
          position: LatLng(l.latitud!, l.longitud!),
          infoWindow: InfoWindow(title: l.nombre, snippet: l.categoria),
          icon: BitmapDescriptor.defaultMarkerWithHue(
              l.id == e.seleccionadoId ? BitmapDescriptor.hueGreen : BitmapDescriptor.hueOrange),
          onTap: () => vm.seleccionar(l.id),
        ),
    };

    return Column(
      children: [
        if (desdeCache)
          const Padding(padding: EdgeInsets.fromLTRB(12, 12, 12, 0), child: CachedDataNotice()),
        PermisoUbicacionAviso(vm: ubic),
        Expanded(
          child: Stack(
            children: [
              GoogleMap(
                initialCameraPosition: CameraPosition(target: inicio, zoom: 14),
                onMapCreated: (c) => _mapa = c,
                markers: marcadores,
                // Solo se activa el punto azul si hay permiso: evita excepciones de seguridad.
                myLocationEnabled: ubic.estado.concedido,
                myLocationButtonEnabled: ubic.estado.concedido,
                zoomControlsEnabled: false,
                onTap: (_) => vm.seleccionar(null),
              ),
              if (seleccionado != null)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: _TarjetaLocal(local: seleccionado, ubic: ubic),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TarjetaLocal extends StatelessWidget {
  const _TarjetaLocal({required this.local, required this.ubic});

  final Local local;
  final UbicacionViewModel ubic;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final metros = ubic.distanciaMetrosA(local.latitud!, local.longitud!);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(local.nombre, style: t.titleMedium)),
              if (metros != null) Pill('A ${Formato.distancia(metros)}'),
            ]),
            const SizedBox(height: 6),
            InfoRow(Icons.place_outlined, local.direccion),
            const SizedBox(height: 4),
            InfoRow(Icons.schedule, local.horario),
            const SizedBox(height: 4),
            InfoRow(Icons.shopping_bag_outlined, '${local.productosActivos} productos activos'),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => LocalScreen(local: local)),
                ),
                child: const Text('Ver productos'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


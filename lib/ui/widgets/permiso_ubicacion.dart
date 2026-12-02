import 'package:flutter/material.dart';

import '../../core/ubicacion/servicio_ubicacion.dart';
import '../theme/huella_theme.dart';
import '../viewmodel/ubicacion/ubicacion_view_model.dart';

/// Interfaz para cuando la ubicación no está disponible. Cubre cada caso del permiso:
/// - sin consultar / cargando: indicador,
/// - denegado: explica para qué se usa y vuelve a pedirlo,
/// - denegado permanente: lleva a los Ajustes de la app,
/// - GPS apagado: lleva a los Ajustes de ubicación.
/// Devuelve `SizedBox.shrink()` si el permiso está concedido.
class PermisoUbicacionAviso extends StatelessWidget {
  const PermisoUbicacionAviso({super.key, required this.vm, this.compacto = false});

  final UbicacionViewModel vm;
  final bool compacto;

  @override
  Widget build(BuildContext context) {
    final e = vm.estado;
    final permiso = e.permiso;
    if (e.concedido) return const SizedBox.shrink();

    if (permiso == null || e.cargando) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: Row(children: [
          SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2)),
          SizedBox(width: 12),
          Text('Buscando tu ubicación…'),
        ]),
      );
    }

    final (String mensaje, String boton, VoidCallback accion) = switch (permiso) {
      EstadoPermisoUbicacion.denegado => (
          'Sin el permiso de ubicación no podemos mostrarte los comercios cercanos ni la distancia. '
              'El mapa y el resto de la app siguen funcionando.',
          'Permitir ubicación',
          vm.actualizar,
        ),
      EstadoPermisoUbicacion.denegadoPermanente => (
          'Bloqueaste el permiso de ubicación. Actívalo en los Ajustes de la app para ver tu '
              'posición y la distancia a cada comercio.',
          'Abrir ajustes de la app',
          vm.abrirAjustesApp,
        ),
      EstadoPermisoUbicacion.servicioDeshabilitado => (
          'El GPS de tu teléfono está apagado. Enciéndelo para ver tu posición en el mapa.',
          'Abrir ajustes de ubicación',
          vm.abrirAjustesUbicacion,
        ),
      EstadoPermisoUbicacion.concedido => ('', '', () {}),
    };

    return Container(
      width: double.infinity,
      margin: compacto ? EdgeInsets.zero : const EdgeInsets.all(12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: HuellaColores.mint,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: HuellaColores.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.location_off_outlined, color: HuellaColores.forest),
              const SizedBox(width: 10),
              Expanded(child: Text(mensaje)),
            ],
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonal(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
              onPressed: accion,
              child: Text(boton),
            ),
          ),
        ],
      ),
    );
  }
}

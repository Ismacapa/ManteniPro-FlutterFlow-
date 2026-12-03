// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/backend/schema/structs/index.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/actions/index.dart'; // Imports other custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart';
// Begin custom action code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'package:cloud_firestore/cloud_firestore.dart';

/// Custom Action: actualizarEstadoSolicitud
///
/// Cambia el estado de una solicitud de mantenimiento respetando el flujo
///   Pendiente -> En proceso -> Finalizada
/// dentro de una TRANSACCIÓN de Firestore, de modo que:
///   * Dos encargados no pueden asignarse la misma solicitud a la vez.
///   * No se puede saltar de Pendiente a Finalizada ni retroceder.
///   * Solo el encargado asignado puede finalizarla.
///   * Al finalizar es obligatorio un comentario del trabajo realizado.
///
/// Argumentos (configurar igual en FlutterFlow):
///   solicitudRef  -> Document Reference (solicitudes), obligatorio
///   nuevoEstado   -> String, obligatorio ("En proceso" o "Finalizada")
///   encargadoRef  -> Document Reference (usuarios), obligatorio
///   comentario    -> String, nullable (solo se usa al finalizar)
///
/// Retorna un String: "OK" si se actualizó; en otro caso, un mensaje de
/// error legible para mostrar en un SnackBar.
Future<String> actualizarEstadoSolicitud(
  DocumentReference solicitudRef,
  String nuevoEstado,
  DocumentReference encargadoRef,
  String? comentario,
) async {
  const pendiente = 'Pendiente';
  const enProceso = 'En proceso';
  const finalizada = 'Finalizada';

  final estadoDestino = nuevoEstado.trim();
  final comentarioLimpio = (comentario ?? '').trim();

  try {
    return await solicitudRef.firestore.runTransaction<String>(
      (transaction) async {
        // 1) Lecturas (en una transacción todas las lecturas van primero).
        final solicitudSnap = await transaction.get(solicitudRef);
        if (!solicitudSnap.exists) {
          return 'La solicitud ya no existe.';
        }
        final datos =
            (solicitudSnap.data() as Map<String, dynamic>?) ?? const {};
        final estadoActual = (datos['estado'] as String?) ?? pendiente;
        final encargadoActual = datos['encargado_id'] as DocumentReference?;

        final encargadoSnap = await transaction.get(encargadoRef);
        final datosEncargado =
            (encargadoSnap.data() as Map<String, dynamic>?) ?? const {};
        final rol =
            ((datosEncargado['rol'] as String?) ?? '').trim().toLowerCase();
        if (!rol.contains('encargado')) {
          return 'Solo un encargado de mantenimiento puede atender solicitudes.';
        }

        // 2) Validación de la transición y escritura.
        if (estadoDestino == enProceso) {
          if (estadoActual != pendiente) {
            return 'Solo se pueden asignar solicitudes en estado Pendiente '
                '(estado actual: $estadoActual).';
          }
          if (encargadoActual != null &&
              encargadoActual.path != encargadoRef.path) {
            return 'La solicitud ya fue asignada a otro encargado.';
          }
          final nombre = ((datosEncargado['display_name'] as String?) ?? '')
              .trim();
          transaction.update(solicitudRef, {
            'estado': enProceso,
            'encargado_id': encargadoRef,
            'encargado_nombre': nombre.isNotEmpty
                ? nombre
                : ((datosEncargado['email'] as String?) ?? 'Encargado'),
            'fecha_inicio': FieldValue.serverTimestamp(),
          });
          return 'OK';
        }

        if (estadoDestino == finalizada) {
          if (estadoActual != enProceso) {
            return 'Solo se pueden finalizar solicitudes En proceso '
                '(estado actual: $estadoActual).';
          }
          if (encargadoActual == null ||
              encargadoActual.path != encargadoRef.path) {
            return 'Solo el encargado asignado puede finalizar esta solicitud.';
          }
          if (comentarioLimpio.length < 5) {
            return 'Escribe un comentario sobre el trabajo realizado '
                '(mínimo 5 caracteres).';
          }
          transaction.update(solicitudRef, {
            'estado': finalizada,
            'comentario': comentarioLimpio,
            'fecha_finalizacion': FieldValue.serverTimestamp(),
          });
          return 'OK';
        }

        return 'Transición no permitida: $estadoActual -> $estadoDestino.';
      },
    );
  } on FirebaseException catch (e) {
    if (e.code == 'permission-denied') {
      return 'No tienes permisos para modificar esta solicitud.';
    }
    if (e.code == 'unavailable') {
      return 'Sin conexión. Verifica tu internet e inténtalo de nuevo.';
    }
    return 'Error al actualizar la solicitud: ${e.message ?? e.code}';
  } catch (e) {
    return 'Error inesperado: $e';
  }
}

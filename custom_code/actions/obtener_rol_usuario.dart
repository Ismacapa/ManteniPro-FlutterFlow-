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

/// Custom Action: obtenerRolUsuario
///
/// Lee directamente el documento del usuario autenticado en Firestore y
/// devuelve su rol normalizado: "encargado" o "solicitante".
///
/// Se usa justo después de iniciar sesión (página Inicio) para decidir a qué
/// pantalla navegar. Se lee desde el servidor porque, inmediatamente después
/// del login, el documento del usuario que FlutterFlow mantiene en memoria
/// (Authenticated User) puede no haberse cargado todavía.
///
/// Argumentos (configurar igual en FlutterFlow):
///   usuarioRef -> Document Reference (usuarios), nullable
///                 (pasar: Authenticated User > User Reference)
///
/// Retorna: "encargado" | "solicitante" (valor por defecto).
Future<String> obtenerRolUsuario(DocumentReference? usuarioRef) async {
  if (usuarioRef == null) {
    return 'solicitante';
  }
  try {
    DocumentSnapshot snap;
    try {
      snap = await usuarioRef.get(const GetOptions(source: Source.server));
    } catch (_) {
      // Sin conexión: se intenta con la caché local.
      snap = await usuarioRef.get();
    }
    final datos = snap.data() as Map<String, dynamic>?;
    final rol = ((datos?['rol'] as String?) ?? '').trim().toLowerCase();
    return rol.contains('encargado') ? 'encargado' : 'solicitante';
  } catch (_) {
    return 'solicitante';
  }
}

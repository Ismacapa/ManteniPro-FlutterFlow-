import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:TU_PROYECTO/custom_code/actions/actualizar_estado_solicitud.dart';
import 'package:TU_PROYECTO/custom_code/actions/obtener_rol_usuario.dart';

void main() {
  late FakeFirebaseFirestore db;
  setUp(() async {
    db = FakeFirebaseFirestore();
    await db.doc('usuarios/enc1').set({'display_name': 'Ana Encargada', 'rol': 'encargado'});
    await db.doc('usuarios/enc2').set({'display_name': 'Luis', 'rol': 'encargado'});
    await db.doc('usuarios/sol1').set({'display_name': 'Pepe', 'rol': 'solicitante'});
    await db.doc('usuarios/sinrol').set({'display_name': 'X'});
    await db.doc('solicitudes/s1').set({'titulo': 'Fuga', 'estado': 'Pendiente', 'solicitante_id': db.doc('usuarios/sol1')});
  });

  test('obtenerRolUsuario', () async {
    expect(await obtenerRolUsuario(db.doc('usuarios/enc1')), 'encargado');
    expect(await obtenerRolUsuario(db.doc('usuarios/sol1')), 'solicitante');
    expect(await obtenerRolUsuario(db.doc('usuarios/sinrol')), 'solicitante');
    expect(await obtenerRolUsuario(db.doc('usuarios/noexiste')), 'solicitante');
    expect(await obtenerRolUsuario(null), 'solicitante');
  });

  test('flujo Pendiente -> En proceso -> Finalizada', () async {
    final s = db.doc('solicitudes/s1');
    final e1 = db.doc('usuarios/enc1'), e2 = db.doc('usuarios/enc2'), sol = db.doc('usuarios/sol1');
    expect(await actualizarEstadoSolicitud(s, 'Finalizada', e1, 'listo ya'), startsWith('Solo se pueden finalizar'));
    expect(await actualizarEstadoSolicitud(s, 'En proceso', sol, null), startsWith('Solo un encargado'));
    expect(await actualizarEstadoSolicitud(s, 'En proceso', e1, null), 'OK');
    var d = (await s.get()).data()!;
    expect(d['estado'], 'En proceso');
    expect((d['encargado_id']).path, 'usuarios/enc1');
    expect(d['encargado_nombre'], 'Ana Encargada');
    expect(await actualizarEstadoSolicitud(s, 'En proceso', e2, null), startsWith('Solo se pueden asignar'));
    expect(await actualizarEstadoSolicitud(s, 'Finalizada', e2, 'otro coment'), startsWith('Solo el encargado asignado'));
    expect(await actualizarEstadoSolicitud(s, 'Finalizada', e1, '  '), startsWith('Escribe un comentario'));
    expect(await actualizarEstadoSolicitud(s, 'Finalizada', e1, ' Se cambió el tubo '), 'OK');
    d = (await s.get()).data()!;
    expect(d['estado'], 'Finalizada');
    expect(d['comentario'], 'Se cambió el tubo');
    expect(await actualizarEstadoSolicitud(s, 'Pendiente', e1, null), startsWith('Transición no permitida'));
    expect(await actualizarEstadoSolicitud(db.doc('solicitudes/nada'), 'En proceso', e1, null), 'La solicitud ya no existe.');
  });
}

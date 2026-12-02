import 'package:flutter_test/flutter_test.dart';
import 'package:huella_t3/core/resultado/app_error.dart';
import 'package:huella_t3/core/resultado/resultado.dart';
import 'package:huella_t3/data/repository/autenticacion_repositorio.dart';
import 'package:huella_t3/ui/viewmodel/auth/auth_view_model.dart';
import 'package:mockito/mockito.dart';

import '../helpers/mocks.dart';

void main() {
  late MockAutenticacionRepositorio repositorio;

  const usuario = UsuarioSesion(uid: 'u1', correo: 'ana@correo.com');

  setUp(() {
    repositorio = MockAutenticacionRepositorio();
  });

  test('sin sesión previa muestra el formulario de ingreso', () {
    final vm = AuthViewModel(repositorio);

    expect(vm.estado.sesion, isNull);
    expect(vm.estado.registrar, isFalse);
    vm.dispose();
  });

  test('si Firebase ya tiene una sesión, arranca con ella', () {
    when(repositorio.usuarioActual).thenReturn(usuario);

    final vm = AuthViewModel(repositorio);

    expect(vm.estado.sesion, usuario);
    vm.dispose();
  });

  test('alternarModo cambia entre ingresar y crear cuenta', () {
    final vm = AuthViewModel(repositorio);

    vm.alternarModo();
    expect(vm.estado.registrar, isTrue);
    vm.alternarModo();
    expect(vm.estado.registrar, isFalse);
    vm.dispose();
  });

  test('campos vacíos muestran un mensaje y no llaman a Firebase', () async {
    final vm = AuthViewModel(repositorio);

    await vm.enviar('  ', '');

    expect(vm.estado.mensaje, 'Escribe tu correo y tu contraseña.');
    verifyNever(repositorio.iniciarSesion('', ''));
    vm.dispose();
  });

  test('al registrarse exige 6 caracteres de contraseña', () async {
    final vm = AuthViewModel(repositorio);
    vm.alternarModo();

    await vm.enviar('ana@correo.com', '12345');

    expect(vm.estado.mensaje, contains('6 caracteres'));
    verifyNever(repositorio.registrar('ana@correo.com', '12345'));
    vm.dispose();
  });

  test('inicio de sesión correcto guarda la sesión', () async {
    when(repositorio.iniciarSesion('ana@correo.com', 'secreto1'))
        .thenAnswer((_) async => const Exito(usuario));
    final vm = AuthViewModel(repositorio);

    await vm.enviar(' ana@correo.com ', 'secreto1');

    expect(vm.estado.sesion, usuario);
    expect(vm.estado.cargando, isFalse);
    expect(vm.estado.mensaje, isNull);
    vm.dispose();
  });

  test('credenciales incorrectas muestran el mensaje traducido', () async {
    when(repositorio.iniciarSesion('ana@correo.com', 'mala')).thenAnswer((_) async =>
        const Fallo<UsuarioSesion>(ErrorAutenticacion('Correo o contraseña incorrectos.')));
    final vm = AuthViewModel(repositorio);

    await vm.enviar('ana@correo.com', 'mala');

    expect(vm.estado.sesion, isNull);
    expect(vm.estado.mensaje, 'Correo o contraseña incorrectos.');
    expect(vm.estado.cargando, isFalse);
    vm.dispose();
  });

  test('registro correcto llama a registrar, no a iniciarSesion', () async {
    when(repositorio.registrar('ana@correo.com', 'secreto1'))
        .thenAnswer((_) async => const Exito(usuario));
    final vm = AuthViewModel(repositorio);
    vm.alternarModo();

    await vm.enviar('ana@correo.com', 'secreto1');

    expect(vm.estado.sesion, usuario);
    verify(repositorio.registrar('ana@correo.com', 'secreto1')).called(1);
    verifyNever(repositorio.iniciarSesion('ana@correo.com', 'secreto1'));
    vm.dispose();
  });

  test('cerrarSesion delega en el repositorio', () async {
    final vm = AuthViewModel(repositorio);

    await vm.cerrarSesion();

    verify(repositorio.cerrarSesion()).called(1);
    vm.dispose();
  });
}

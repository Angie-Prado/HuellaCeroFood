import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../theme/huella_theme.dart';
import '../../viewmodel/auth/auth_view_model.dart';
import '../../widgets/components.dart';
import '../../../core/config/app_config.dart';

/// Inicio de sesión y registro (Firebase Authentication).
class AutenticacionScreen extends StatefulWidget {
  const AutenticacionScreen({super.key});

  @override
  State<AutenticacionScreen> createState() => _AutenticacionScreenState();
}

class _AutenticacionScreenState extends State<AutenticacionScreen> {
  String _correo = '';
  String _contrasena = '';
  bool _verContrasena = false;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();
    final e = vm.estado;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.eco, size: 56, color: HuellaColores.forest),
                  const SizedBox(height: 12),
                  Text(AppConfig.nombreApp, style: t.headlineMedium, textAlign: TextAlign.center),
                  const SizedBox(height: 6),
                  Text(AppConfig.lema,
                      style: t.bodyMedium?.copyWith(color: HuellaColores.muted),
                      textAlign: TextAlign.center),
                  const SizedBox(height: 28),
                  Text(e.registrar ? 'Crear cuenta' : 'Iniciar sesión', style: t.titleLarge),
                  const SizedBox(height: 14),
                  AppField(
                    etiqueta: 'Correo electrónico',
                    valor: _correo,
                    teclado: TextInputType.emailAddress,
                    habilitado: !e.cargando,
                    alCambiar: (v) => _correo = v,
                  ),
                  const SizedBox(height: 12),
                  Stack(
                    alignment: Alignment.centerRight,
                    children: [
                      AppField(
                        etiqueta: 'Contraseña',
                        valor: _contrasena,
                        oculto: !_verContrasena,
                        habilitado: !e.cargando,
                        ayuda: e.registrar ? 'Mínimo 6 caracteres.' : null,
                        alCambiar: (v) => _contrasena = v,
                      ),
                      Padding(
                        padding: EdgeInsets.only(right: 4, bottom: e.registrar ? 22 : 0),
                        child: IconButton(
                          tooltip: _verContrasena ? 'Ocultar contraseña' : 'Mostrar contraseña',
                          icon: Icon(_verContrasena ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setState(() => _verContrasena = !_verContrasena),
                        ),
                      ),
                    ],
                  ),
                  if (e.mensaje != null) ...[
                    const SizedBox(height: 12),
                    Notice(e.mensaje!, esError: true),
                  ],
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: e.cargando ? null : () => vm.enviar(_correo, _contrasena),
                    child: e.cargando
                        ? const SizedBox(
                            height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
                        : Text(e.registrar ? 'Crear cuenta' : 'Entrar'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: e.cargando ? null : vm.alternarModo,
                    child: Text(e.registrar
                        ? '¿Ya tienes cuenta? Inicia sesión'
                        : '¿Eres nuevo? Crea tu cuenta'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

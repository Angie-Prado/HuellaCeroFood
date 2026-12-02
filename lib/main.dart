import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'di/contenedor.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Lee android/app/google-services.json (Firebase Auth, Firestore y Storage).
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await initializeDateFormatting('es_PE');
  final contenedor = await Contenedor.crear();
  runApp(HuellaApp(contenedor: contenedor));
}

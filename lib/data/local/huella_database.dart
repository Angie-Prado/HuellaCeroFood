import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Base SQLite (sqflite) que guarda la copia local del servidor para el modo sin conexión.
/// Reemplaza a Room: es una copia, así que ante un cambio de esquema se reconstruye desde la API.
class HuellaDatabase {
  HuellaDatabase._();

  static const String nombre = 'huellacero_cache.db';
  // 1. CAMBIO: Sube de 1 a 2 para que onUpgrade recree las tablas con las nuevas columnas
  static const int version = 2;

  static Future<Database> abrir({String? ruta}) async {
    final archivo = ruta ?? p.join(await getDatabasesPath(), nombre);
    return openDatabase(
      archivo,
      version: version,
      onCreate: (db, _) => _crearTablas(db),
      onUpgrade: (db, _, _) async {
        for (final tabla in ['locales', 'productos', 'pedidos', 'favoritos']) {
          await db.execute('DROP TABLE IF EXISTS $tabla');
        }
        await _crearTablas(db);
      },
    );
  }

  static Future<void> _crearTablas(Database db) async {
    await db.execute('''
      CREATE TABLE locales(
        id INTEGER PRIMARY KEY,
        nombre TEXT NOT NULL,
        direccion TEXT NOT NULL,
        horario TEXT NOT NULL,
        categoria TEXT NOT NULL,
        productosActivos INTEGER NOT NULL,
        latitud REAL,
        longitud REAL
      )''');
    await db.execute('''
      CREATE TABLE productos(
        id INTEGER PRIMARY KEY,
        localId INTEGER NOT NULL,
        localNombre TEXT NOT NULL,
        nombre TEXT NOT NULL,
        descripcion TEXT NOT NULL,
        categoria TEXT NOT NULL,
        dieta TEXT NOT NULL,
        precioOriginalCentimos INTEGER NOT NULL,
        precioFinalCentimos INTEGER NOT NULL,
        descuentoPorcentaje INTEGER NOT NULL,
        stock INTEGER NOT NULL,
        pesoGramos INTEGER NOT NULL,
        actualizadoEn TEXT NOT NULL,
        pendiente INTEGER NOT NULL DEFAULT 0 -- 2. CAMBIO: 0 = sincronizado, 1 = pendiente de subir
      )''');
    await db.execute('CREATE INDEX idx_productos_local ON productos(localId)');
    await db.execute('CREATE INDEX idx_productos_categoria ON productos(categoria)');
    await db.execute('CREATE INDEX idx_productos_dieta ON productos(dieta)');
    await db.execute('''
      CREATE TABLE pedidos(
        id INTEGER PRIMARY KEY,
        productoId INTEGER NOT NULL,
        productoNombre TEXT NOT NULL,
        localId INTEGER NOT NULL,
        localNombre TEXT NOT NULL,
        cantidad INTEGER NOT NULL,
        precioUnitarioCentimos INTEGER NOT NULL,
        totalCentimos INTEGER NOT NULL,
        tipoEntrega TEXT NOT NULL,
        direccionEntrega TEXT,
        comentario TEXT NOT NULL,
        estado TEXT NOT NULL,
        creadoEn TEXT NOT NULL,
        pendiente INTEGER NOT NULL DEFAULT 0 -- 3. CAMBIO: 0 = sincronizado, 1 = creado/editado offline
      )''');
    // favorito = valor que ve el usuario; pendiente = aún no enviado al servidor.
    await db.execute('''
      CREATE TABLE favoritos(
        localId INTEGER PRIMARY KEY,
        favorito INTEGER NOT NULL,
        pendiente INTEGER NOT NULL
      )''');
  }
}
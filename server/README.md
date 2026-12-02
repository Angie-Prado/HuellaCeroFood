# HuellaCero Food · API REST

Servidor de la app: **Node.js + Express + SQLite** (módulo `node:sqlite` integrado en Node, sin dependencias nativas). Expone el catálogo, las reservas con stock real, los favoritos y el panel del comercio.

## Requisitos

- Node.js **22.5 o superior** (recomendado: la versión LTS actual). Comprueba con `node -v`.

## Ejecutar

```bash
cd server
npm install
npm start
```

Salida esperada:

```
HuellaCero API escuchando en http://localhost:8080/api/v1
Desde el emulador de Android: http://10.0.2.2:8080/api/v1
```

La base de datos se crea en `server/data/huellacero.db` con 3 locales y 7 productos de ejemplo. Para empezar de cero, detén el servidor y borra esa carpeta.

Variables opcionales:

| Variable | Uso | Valor por defecto |
| --- | --- | --- |
| `PORT` | Puerto HTTP | `8080` |
| `DB_PATH` | Archivo SQLite (`:memory:` para no guardar) | `server/data/huellacero.db` |
| `SIMULAR_LATENCIA_MS` | Retraso en cada respuesta, para ver los estados de carga en la app | `0` |

En PowerShell: `$env:SIMULAR_LATENCIA_MS=1500; npm start`

## Probar

```bash
npm test
```

Ejecuta 37 pruebas automáticas (`test/api.test.js`): validaciones, códigos HTTP, regla del 40 %, stock con reservas, permisos por comercio, paginación y favoritos.

Prueba rápida desde el navegador: <http://localhost:8080/api/v1/productos>

## Contrato

El contrato completo está en **`openapi.yaml`** (OpenAPI 3). Se puede abrir en <https://editor.swagger.io> (File → Import file) para verlo como documentación interactiva.

| Método | Ruta | Descripción | Códigos |
| --- | --- | --- | --- |
| GET | `/salud` | Estado del servicio | 200 |
| GET | `/catalogos` | Categorías, dietas y descuento mínimo | 200 |
| GET | `/locales` | Comercios aliados | 200 |
| GET | `/locales/{id}` | Detalle de un comercio | 200, 404 |
| GET | `/locales/{id}/productos` | Productos del comercio, incluidos agotados | 200, 404 |
| GET | `/productos` | Catálogo paginado con filtros `categoria`, `dieta`, `localId`, `q` | 200, 400 |
| GET | `/productos/{id}` | Detalle | 200, 404 |
| POST | `/productos` | Publicar (cabecera `X-Local-Id`) | 201, 400, 401, 403, 422 |
| PUT | `/productos/{id}` | Editar producto propio | 200, 400, 403, 404, 422 |
| DELETE | `/productos/{id}` | Retirar producto propio | 204, 403, 404, 409 |
| GET | `/pedidos` | Pedidos del usuario (cabecera `X-Usuario-Id`) | 200, 401 |
| GET | `/pedidos/{id}` | Detalle de un pedido propio | 200, 404 |
| POST | `/pedidos` | Reservar y descontar stock | 201, 400, 404, 409 |
| PUT | `/pedidos/{id}` | Modificar cantidad, entrega o comentario | 200, 400, 404, 409 |
| DELETE | `/pedidos/{id}` | Cancelar y devolver stock | 204, 404, 409 |
| GET | `/favoritos` | Locales favoritos | 200, 401 |
| PUT | `/favoritos/{localId}` | Agregar (idempotente) | 204, 404 |
| DELETE | `/favoritos/{localId}` | Quitar (idempotente) | 204 |

Formato de error, igual en toda la API:

```json
{ "error": { "codigo": "DESCUENTO_INSUFICIENTE",
             "mensaje": "El descuento es 25 %; el mínimo permitido es 40 %.",
             "campos": { "precioFinalCentimos": "El descuento mínimo es 40 %." } } }
```

Los importes viajan en céntimos de sol (`1100` = S/ 11.00) para evitar errores de redondeo.

## Reglas de negocio aplicadas en el servidor

1. Descuento mínimo de 40 % sobre el precio original (regla 1 de la propuesta). Responde 422.
2. Stock real: la reserva descuenta stock dentro de una transacción. Si no alcanza, responde 409 y no modifica nada (regla 2).
3. Cancelar o reducir un pedido devuelve las unidades al stock.
4. Un comercio solo edita o retira sus propios productos (regla 7). Responde 403.
5. No se retira un producto con reservas activas. Responde 409.
6. Cada usuario solo ve sus pedidos; un pedido ajeno responde 404 para no revelar que existe.

## Alcance

La identificación con cabeceras `X-Usuario-Id` y `X-Local-Id` simula la autenticación de este incremento. En el MVP se reemplaza por autenticación con token y HTTPS (RNF-02).

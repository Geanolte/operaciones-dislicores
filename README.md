# Operaciones Dislicores

Aplicación web de una sola página (`index.html`) para la operación de bodega de las ciudades del Eje Cafetero y Tolima: alistamiento, enrutador, despacho, recibo, conteo cíclico, ubicaciones y las bases de apoyo (maestro de productos, matriz de asignación, ofertas, vehículos y rutas). **Semáforos de vencimiento** se abre dentro de esta misma app.

Se usa desde el celular (cámara) y con pistolas RF (lector en modo teclado). Los datos viven en **Supabase**; este repositorio solo contiene el código.

## Qué hay en este repositorio
- `app.html`: la fuente de la app, **sin claves**. Se genera a partir de los archivos `src/` de la carpeta de trabajo.
- `index.html`: lo que se publica en GitHub Pages. Es `app.html` con la URL y la clave **publicable** de Supabase (pública por diseño) inyectadas por `publicar.ps1`.
- `publicar.ps1`: genera `index.html` y publica (commit y push). La autenticación de GitHub la hace la persona que publica.
- `supabase_setup.sql`: referencia del estado de seguridad aplicado en Supabase (políticas, funciones de clave y bloqueo de intentos).

## Reglas para este repositorio (es público)
- **Nunca** subir archivos de SIESA, planillas, facturas ni ningún dato de la empresa o de clientes: los Excel, CSV, PDF, ZIP y Word están en `.gitignore`.
- **Nunca** subir claves `sb_secret_...` ni `service_role`. `publicar.ps1` se detiene si encuentra una. Solo va la clave publicable.
- Los datos reales no están aquí: están en Supabase.

## Cómo funciona
- Los Excel se leen en el dispositivo. De cada archivo solo se conserva lo necesario para operar: referencia, descripción, código de barras, empaque, cantidades, bodega, grupo shopper, línea de proveedor y número de documento; además el nombre del cliente y el valor del documento (para despacho y su reporte). NIT y correos se descartan al cargar. La dirección, el barrio, las notas, la condición de pago, el pedido y el valor de cada documento sí se guardan (para enrutar y para el reporte de despacho) y se depuran a los 10 días.
- Las tareas, sesiones y avances se comparten entre dispositivos a través de la tabla `documentos` de Supabase.

## Seguridad: estado actual y pendientes
- Las claves de usuario se guardan cifradas (bcrypt) en una tabla que no se puede leer desde la API. Tras 5 intentos fallidos seguidos, el usuario se bloquea 15 minutos.
- **La base de datos aún no exige ingreso real.** Hoy los dispositivos acceden como visitante anónimo: pueden leer y editar. Lo que ya se cerró: el visitante **no puede borrar** maestro, matriz, ofertas, vehículos, poblaciones, usuarios ni configuración.
- Hay un respaldo diario de la base y una depuración semanal de lo operativo (scripts fuera de este repositorio).
- **Pendiente:** ingreso real (Supabase Auth) para coordinadores y administrador, con permisos por rol y ciudad; hasta entonces, no cargar información sensible.

## Publicar
```powershell
cd C:\Users\german.oliveros\repos\operaciones-dislicores
powershell -ExecutionPolicy Bypass -File .\publicar.ps1
```
Después, recargar con Ctrl+F5 en cada equipo (los RF también).
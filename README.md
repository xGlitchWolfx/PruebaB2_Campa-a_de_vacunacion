# Vacunacion Canina y Felina

Aplicacion Flutter para gestionar una campana municipal de vacunacion de perros y gatos.

## Funcionalidades

- Login con roles: coordinador de campana, coordinador de brigada y vacunador.
- Cambio obligatorio de contrasena en el primer inicio de sesion.
- Recuperacion de contrasena simulada por correo.
- Creacion de sectores por coordinador de campana.
- Creacion de coordinadores de brigada y vacunadores segun permisos.
- Asignacion de usuarios a sectores.
- Registro y correccion de vacunaciones.
- Dashboard con total, perros, gatos, registros por sector, registros por vacunador y pendientes de sincronizacion.
- Persistencia local en JSON.
- Sincronizacion offline simulada para marcar registros pendientes como sincronizados.

## Credenciales de prueba

Todas las cuentas usan la contrasena inicial `Ecuador2026.` y piden cambiarla en el primer inicio.

- `campana@demo.com`
- `brigada@demo.com`
- `vacunador@demo.com`

## Comandos

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Nota tecnica

La captura de fotografia y GPS esta implementada en modo demostracion para evitar dependencias externas de plugins en Windows. En una version de produccion, esos dos botones se reemplazan por `image_picker` y `geolocator`, o por una integracion nativa, y se conecta el repositorio local con Firebase o Supabase para autenticacion, base de datos y storage.

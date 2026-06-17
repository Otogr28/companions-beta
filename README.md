# Custom Companions - Beta Modpack

Mini modpack de **Minecraft Forge 1.20.1** para hacer **beta-testing del mod Custom Companions**.
Trae solo Custom Companions + sus dependencias (nada del modpack grande de summerBuddies),
asi que es liviano y arranca rapido. Es un servidor de pruebas aparte.

## Que trae

- **Custom Companions** (el mod que estamos probando)
- Sus dependencias (todas obligatorias en cliente y servidor):
  GeckoLib, Ars Nouveau, Curios, Epic Fight, LDLib, More Bows and Arrows, MonoLib, PK-Craft, MixinExtras.

Total: 10 mods. Forge **1.20.1-47.4.0**.

## Instalacion (Windows) - una sola linea

Abri **PowerShell** y pega esto:

```powershell
iwr -useb https://raw.githubusercontent.com/Otogr28/companions-beta/master/install.ps1 | iex
```

Eso instala Git si hace falta, clona el modpack en `%USERPROFILE%\companionsBeta` y deja todo listo.
Despues apunta tu launcher de **Forge 1.20.1** a esa carpeta (o copia `mods/` a tu instancia) y a jugar.

### Manual (cualquier launcher)

1. Instala **Forge 1.20.1-47.4.0** en tu launcher (Modrinth App, Prism, CurseForge, vanilla launcher...).
2. Clona este repo:
   ```
   git clone https://github.com/Otogr28/companions-beta.git
   ```
3. Copia la carpeta `mods/` de este repo a la carpeta `mods/` de tu instancia Forge 1.20.1.

## Actualizar cuando el admin saque una version nueva

- **Facil:** doble click en `sync.bat`.
- **O en PowerShell**, dentro de la carpeta del modpack:
  ```powershell
  powershell -ExecutionPolicy Bypass -File .\sync.ps1
  ```

`sync.ps1` fuerza esta carpeta a coincidir EXACTO con el server (mods incluidos). Tu mundo, opciones,
capturas y tus configs personales `*-client` (microfono, idioma, etc.) NO se tocan.

Si tu instancia es una carpeta separada, pasa su ruta:
```powershell
.\sync.ps1 -Instance "C:\ruta\a\tu\instancia"
```

## Conectarse al server de beta

El admin te pasa la **IP y el puerto** del servidor de pruebas (es distinto al server normal de summerBuddies).
El server esta en **offline-mode** (no hace falta cuenta premium) y con **whitelist**: pasale tu nick exacto
al admin para que te agregue.

> Nota: el server de beta y el server principal comparten la misma maquina (VPS) y no corren a la vez;
> el admin lo enciende cuando hacemos una sesion de pruebas.

# Distribución de GymFit Manager

**Alumno:** Alejandro Sastre García  
**Usuario de GitHub:** alesasgar  
**Módulo:** Desarrollo de Interfaces · 2.º DAM · Tema 11, Distribución de aplicaciones

GymFit Manager es la aplicación JavaFX de recepción de GymFit rediseñada en la Tarea 6-7 con Scene Builder en IntelliJ. Código fuente: https://github.com/alesasgar/GymFit-Manager

## Descargas

| Qué | Enlace |
|---|---|
| **Instalador para Windows** (asistente de Inno Setup, 40 MB) | [GymFitManager-3.0-instalador.exe](https://github.com/alesasgar/Aplicacion-Gymfit/releases/latest/download/GymFitManager-3.0-instalador.exe) |
| Página de la versión | https://github.com/alesasgar/Aplicacion-Gymfit/releases |
| **JAR firmado** | [entrega/GymFitManager.jar](entrega/GymFitManager.jar) |

El instalador lleva su propio Java, así que funciona en un equipo que no tenga Java instalado. El JAR suelto necesita Java 21 o superior.

## Cómo se construye

Todo el proceso está en [`construir.ps1`](construir.ps1). Hace en orden los pasos que se explican abajo y deja el instalador en `salida/`:

```powershell
.\construir.ps1
```

| Carpeta o fichero | Contenido |
|---|---|
| `construir.ps1` | Script que hace los pasos 1 a 4 |
| `entrega/GymFitManager.jar` | JAR ejecutable y firmado |
| `launch4j/gymfit.xml` | Configuración de Launch4j |
| `inno/GymFitManager.iss` | Script del instalador de Inno Setup |
| `linux/` | Ficheros para crear el paquete `.deb` con checkinstall |
| `recursos/` | Icono de la aplicación (`.ico` y `.png`) |
| `LICENSE.txt` | Licencia MIT que muestra el instalador |
| `capturas/` | Capturas del asistente, la instalación y la desinstalación |

---

## 1. JAR ejecutable

El proyecto es Maven, así que el JAR se exporta con el plugin **maven-shade-plugin** (en el `pom.xml` de la aplicación). Mete en un solo fichero:

- las clases de la aplicación,
- los ficheros **FXML** y **CSS** y los iconos (`src/main/resources`),
- las **librerías de JavaFX** (`javafx-base`, `javafx-graphics`, `javafx-controls` y `javafx-fxml`), con sus DLL nativas de Windows.

En el `MANIFEST.MF` queda indicada la clase con el método `main`:

```
Main-Class: com.gymfit.manager.Lanzador
```

`Lanzador` es una clase pequeña que solo llama a `GymFitApp.main()`. Hace falta porque si la clase principal hereda de `javafx.application.Application`, Java exige JavaFX como módulo y el JAR no arranca («faltan los componentes de JavaFX»). Con una clase intermedia, JavaFX se carga desde el propio JAR.

```powershell
cd GymFit-Manager
mvn package
java -jar target\GymFitManager.jar
```

El JAR también arranca con doble clic si Java 21 está instalado y asociado a los `.jar`.

> En IntelliJ se puede hacer lo mismo con la ventana **Maven › Lifecycle › package**.

## 2. Firma digital con jarsigner

### Conceptos

| Concepto | Qué es |
|---|---|
| **Keystore** (almacén de claves) | Fichero protegido con contraseña que guarda las claves privadas y sus certificados. Lo creé con `keytool` en formato PKCS12 (`gymfit-keystore.p12`). |
| **Alias** | Nombre con el que se identifica cada clave dentro del keystore. Un keystore puede tener varias; para firmar se indica cuál con el alias (aquí `gymfit`). |
| **`META-INF/MANIFEST.MF`** | Al firmar, jarsigner añade al manifiesto un resumen (hash SHA-256) de cada fichero del JAR. |
| **`META-INF/GYMFIT.SF`** | *Signature file*. Contiene el hash del manifiesto completo y de cada una de sus entradas. Su nombre sale del alias. |
| **`META-INF/GYMFIT.DSA`** | Bloque de firma. Guarda la firma digital del `.SF` hecha con la clave privada **DSA**, y el certificado con la clave pública para comprobarla. Con una clave RSA la extensión sería `.RSA`. |

Al verificar, Java comprueba la firma del `.DSA` contra el `.SF`, el `.SF` contra el manifiesto y el manifiesto contra cada fichero. Si alguien cambia un solo byte del JAR, la verificación falla.

### Comandos

```powershell
# Crear el keystore con un par de claves DSA y el alias «gymfit» (pide la contraseña)
keytool -genkeypair -alias gymfit -keyalg DSA -keysize 2048 -sigalg SHA256withDSA -validity 3650 `
  -storetype PKCS12 -keystore gymfit-keystore.p12 `
  -dname "CN=Alejandro Sastre Garcia, OU=2 DAM, O=GymFit, L=Sevilla, ST=Sevilla, C=ES"

# Firmar el JAR (pide la contraseña del keystore)
jarsigner -keystore gymfit-keystore.p12 -signedjar entrega\GymFitManager.jar target\GymFitManager.jar gymfit

# Comprobar la firma
jarsigner -verify -verbose -certs entrega\GymFitManager.jar
```

Resultado de la verificación: `jar verified.` El aviso de que el certificado es autofirmado es normal: no lo ha emitido una autoridad de certificación.

**Seguridad:** el keystore y su contraseña están fuera del repositorio, y el `.gitignore` impide subir ficheros `*.p12`, `*.jks` o `*.keystore` por error. `construir.ps1` pide la contraseña por teclado y no la guarda en ningún sitio.

## 3. Ejecutable EXE con Launch4j

Launch4j 3.50 crea `GymFitManager.exe`, un lanzador de Windows para el JAR. La configuración está en [`launch4j/gymfit.xml`](launch4j/gymfit.xml) y se puede abrir con la interfaz de Launch4j:

| Pestaña | Opción | Valor |
|---|---|---|
| Basic | Output file (carpeta de salida) | `salida\app\GymFitManager.exe` |
| Basic | Jar | `GymFitManager.jar`, con **Don't wrap the jar** marcado: el JAR firmado queda junto al `.exe` y conserva su firma |
| Basic | Icon | `recursos\gymfit.ico` |
| Header | Header type | **GUI** (ventana sin consola) |
| JRE | JRE paths | `runtime;%JAVA_HOME%;%PATH%`: primero el Java que trae la instalación |
| JRE | Min JRE version | **21** |
| JRE | 64-bit required | Sí |
| Version Info | Versión, producto, autor | 3.0 · GymFit Manager · Alejandro Sastre García |

`runtime\` es un Java 21 reducido que genera `jlink` solo con los módulos que necesita la aplicación (los da `jdeps --print-module-deps`). Ocupa unos 47 MB y permite que el programa funcione en equipos sin Java.

## 4. Asistente de instalación con Inno Setup

El script [`inno/GymFitManager.iss`](inno/GymFitManager.iss) se compila con Inno Setup 6 (`ISCC.exe`) y genera `GymFitManager-3.0-instalador.exe`.

- **Datos de la aplicación:** nombre, versión 3.0, autor, web, copyright e icono.
- **Ficheros:** copia en la carpeta de instalación el `.exe`, el **JAR** firmado junto a él, las **librerías** de Java (`runtime\`) y la licencia.
- **Carpeta:** por defecto `C:\Program Files\GymFit Manager`, y el asistente deja **elegir otra ruta**.
- **Páginas del asistente:** idioma (español o inglés), bienvenida, **licencia** (hay que aceptarla), carpeta de destino, tareas (acceso directo en el escritorio), resumen, **progreso** y final con la casilla **Ejecutar GymFit Manager**.
- **Accesos:** menú Inicio, escritorio (opcional) y desinstalador en **Configuración › Aplicaciones**.
- **Aplicación abierta:** antes de instalar o desinstalar, el instalador comprueba si GymFit Manager está abierto y pide cerrarlo. Si siguiera abierto, Windows no dejaría borrar sus ficheros y quedarían restos en la carpeta.

### Capturas del asistente

| | |
|---|---|
| ![Idioma](capturas/01-idioma.png) | ![Bienvenida](capturas/02-bienvenida.png) |
| ![Licencia](capturas/03-licencia.png) | ![Carpeta de destino](capturas/04-carpeta.png) |
| ![Tareas](capturas/05-tareas.png) | ![Progreso](capturas/06-progreso.png) |
| ![Listo para instalar](capturas/05b-preparado.png) | ![Final](capturas/07-final.png) |

## 5. Paquete Linux (.deb) con checkinstall

No tengo Linux en este equipo, así que describo el proceso. Los ficheros necesarios están en [`linux/`](linux/):

- `gymfit-manager`: script que lanza la aplicación con `java -jar`.
- `gymfit-manager.desktop`: entrada para el menú de aplicaciones.
- `Makefile`: regla `install` que copia todo en su sitio. checkinstall la ejecuta y registra cada fichero copiado.
- `description-pak`: descripción del paquete.

Pasos en Ubuntu o Debian:

```bash
# 1. Herramientas: checkinstall y Java 21
sudo apt-get install checkinstall openjdk-21-jre

# 2. JAR con las librerías nativas de JavaFX para Linux, firmado igual que el de Windows
mvn -Djavafx.platform=linux package
jarsigner -keystore gymfit-keystore.p12 -signedjar linux/GymFitManager.jar target/GymFitManager.jar gymfit
cp recursos/icono-256.png linux/gymfit.png

# 3. Crear el paquete: checkinstall ejecuta «make install» y genera el .deb
cd linux
sudo checkinstall --pkgname=gymfit-manager --pkgversion=3.0 --pkgrelease=1 --arch=amd64 \
  --pkglicense=MIT --maintainer="Alejandro Sastre García" --requires="openjdk-21-jre" \
  --nodoc --default make install
```

Resultado: `gymfit-manager_3.0-1_amd64.deb`, que instala el JAR en `/opt/gymfit-manager`, el comando `gymfit-manager` en `/usr/bin` y el acceso en el menú de aplicaciones.

### Comandos del paquete

| Acción | Comando | Efecto |
|---|---|---|
| Instalar | `sudo dpkg -i gymfit-manager_3.0-1_amd64.deb` | Instala el paquete y copia sus ficheros en el sistema. Si falta alguna dependencia, `sudo apt-get install -f` la descarga. |
| Desinstalar | `sudo apt-get remove gymfit-manager` | Quita el programa, pero conserva sus ficheros de configuración. |
| Limpiar | `sudo apt-get clean` | Vacía la caché de paquetes descargados (`/var/cache/apt/archives`). No toca los programas instalados. |
| Purgar | `sudo apt-get purge gymfit-manager` | Quita el programa **y** sus ficheros de configuración, sin dejar rastro. |

## 6. Distribución y prueba

El instalador está publicado en **GitHub Releases**: [descargar GymFitManager-3.0-instalador.exe](https://github.com/alesasgar/Aplicacion-Gymfit/releases/latest/download/GymFitManager-3.0-instalador.exe).

La prueba la hice en mi portátil con Windows 11, no en una máquina virtual. Para que se parezca a un equipo limpio, el programa instalado no usa el Java del sistema: Launch4j arranca el untime\ que trae la instalación (se comprueba en el Administrador de tareas, el proceso es C:\Program Files\GymFit Manager\runtime\bin\javaw.exe).

1. Descargué el instalador desde el enlace de Releases. Su SHA-256 coincide con el que muestra GitHub.
2. Lo ejecuté y completé el asistente con las opciones por defecto (capturas del apartado 4).
3. GymFit Manager se abrió desde la casilla final del asistente.
4. Lo desinstalé con **Desinstalar GymFit Manager**. Es el mismo desinstalador que abre **Configuración › Aplicaciones**.
5. Comprobé que ya no existen C:\Program Files\GymFit Manager, el acceso del escritorio ni la entrada en Aplicaciones.
| | |
|---|---|
| ![Descarga desde Releases](capturas/08-descarga.png) | ![Aplicación en marcha](capturas/09-aplicacion.png) |
| ![Desinstalar](capturas/10-desinstalar.png) | ![Desinstalación terminada](capturas/11-desinstalado.png) |

## Uso de IA

He usado IA (Claude, de Anthropic) como ayuda para preparar la configuración de Maven, Launch4j e Inno Setup, el script `construir.ps1` y la redacción de este README. También me ayudó con la prueba de instalación y desinstalación y con varias de las capturas; las del asistente las hice yo.

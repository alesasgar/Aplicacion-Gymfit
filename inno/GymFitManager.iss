; Instalador de GymFit Manager con Inno Setup 6.
; Se compila con: ISCC.exe GymFitManager.iss   (o desde construir.ps1)
; Las rutas son relativas a esta carpeta (inno\).

#define AppNombre   "GymFit Manager"
#define AppVersion  "3.0"
#define AppAutor    "Alejandro Sastre García"
#define AppExe      "GymFitManager.exe"
#define Origen      "..\salida\app"

[Setup]
; Identificador único de la aplicación: Windows lo usa para reconocer
; actualizaciones y para la entrada de «Aplicaciones instaladas»
AppId={{92329629-B1F0-4892-B77E-4ED579D7210F}
AppName={#AppNombre}
AppVersion={#AppVersion}
AppVerName={#AppNombre} {#AppVersion}
AppPublisher={#AppAutor}
AppPublisherURL=https://github.com/alesasgar/GymFit-Manager
AppSupportURL=https://github.com/alesasgar/GymFit-Manager
AppCopyright=© 2026 {#AppAutor}
VersionInfoVersion=3.0.0.0
VersionInfoDescription=Instalador de {#AppNombre}

; Se instala en Archivos de programa (Program Files), pero el asistente
; deja cambiar la carpeta
DefaultDirName={autopf}\{#AppNombre}
DisableDirPage=no
DefaultGroupName={#AppNombre}
DisableProgramGroupPage=yes
PrivilegesRequired=admin
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

; Páginas del asistente: idioma, bienvenida, licencia, carpeta, tareas, progreso y final
ShowLanguageDialog=yes
DisableWelcomePage=no
LicenseFile=..\LICENSE.txt
DisableReadyPage=no

; Aspecto
WizardStyle=modern
SetupIconFile=..\recursos\gymfit.ico
UninstallDisplayIcon={app}\{#AppExe}
UninstallDisplayName={#AppNombre}

; Salida: un único instalador .exe comprimido
OutputDir=..\salida
OutputBaseFilename=GymFitManager-{#AppVersion}-instalador
Compression=lzma2/max
SolidCompression=yes

[Languages]
Name: "spanish"; MessagesFile: "compiler:Languages\Spanish.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "escritorio"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
; El lanzador .exe de Launch4j, el JAR firmado junto a él y las librerías de Java (runtime)
Source: "{#Origen}\{#AppExe}";          DestDir: "{app}"; Flags: ignoreversion
Source: "{#Origen}\GymFitManager.jar";  DestDir: "{app}"; Flags: ignoreversion
Source: "{#Origen}\runtime\*";          DestDir: "{app}\runtime"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\LICENSE.txt";               DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\{#AppNombre}";                     Filename: "{app}\{#AppExe}"
Name: "{group}\{cm:UninstallProgram,{#AppNombre}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#AppNombre}";               Filename: "{app}\{#AppExe}"; Tasks: escritorio

[Run]
; Casilla final «Ejecutar GymFit Manager»
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppNombre}}"; Flags: nowait postinstall skipifsilent

[Code]
// Si GymFit Manager está abierto, sus ficheros están en uso y Windows no deja
// sustituirlos ni borrarlos. Antes de instalar o desinstalar se pide cerrarlo.
const
  TituloVentana = 'GymFit Manager — Alta de socio';

function AplicacionCerrada(): Boolean;
begin
  Result := True;
  while FindWindowByWindowName(TituloVentana) <> 0 do
  begin
    if MsgBox('GymFit Manager está abierto. Ciérralo y pulsa Aceptar para continuar.',
              mbInformation, MB_OKCANCEL) = IDCANCEL then
    begin
      Result := False;
      Exit;
    end;
  end;
end;

function InitializeSetup(): Boolean;
begin
  Result := AplicacionCerrada();
end;

function InitializeUninstall(): Boolean;
begin
  Result := AplicacionCerrada();
end;

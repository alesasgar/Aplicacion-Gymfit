<#
  Construye la distribución de GymFit Manager de principio a fin:
    1. JAR ejecutable con Maven (aplicación + FXML/CSS + librerías de JavaFX)
    2. Firma del JAR con jarsigner
    3. Java reducido con jlink (runtime\) para equipos sin Java
    4. Lanzador .exe con Launch4j
    5. Instalador con Inno Setup

  Uso:
    .\construir.ps1
  La contraseña del keystore se pide por teclado (no se guarda en ningún fichero del repositorio).
  También se puede pasar en la variable de entorno GF_KEYSTORE_PASS.
#>
param(
    [string]$Proyecto  = 'C:\Users\Usuario\Documents\gymfit\GymFit-Manager',
    [string]$Keystore  = 'C:\Users\Usuario\Documents\gymfit\claves-privadas\gymfit-keystore.p12',
    [string]$Alias     = 'gymfit',
    [string]$Jdk       = 'C:\Program Files\Java\jdk-21.0.12.1',
    [string]$Maven     = 'C:\Program Files\JetBrains\IntelliJ IDEA 2026.2.3\plugins\maven-plugin\lib\maven3\bin\mvn.cmd',
    [string]$Launch4j  = 'C:\Users\Usuario\herramientas\launch4j\launch4jc.exe',
    [string]$InnoSetup = "$env:LOCALAPPDATA\Programs\Inno Setup 6\ISCC.exe"
)
$ErrorActionPreference = 'Stop'
$aqui = $PSScriptRoot
$app = Join-Path $aqui 'salida\app'

function Paso($texto) { Write-Host "`n== $texto" -ForegroundColor Cyan }

if (-not $env:GF_KEYSTORE_PASS) {
    $segura = Read-Host "Contraseña del keystore ($Keystore)" -AsSecureString
    $env:GF_KEYSTORE_PASS = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($segura))
}

try {
    Paso '1. JAR ejecutable (mvn package)'
    Push-Location $Proyecto
    & $Maven -q package
    if ($LASTEXITCODE -ne 0) { throw 'Maven no ha podido generar el JAR' }
    Pop-Location
    $jarSinFirmar = Join-Path $Proyecto 'target\GymFitManager.jar'

    Paso '2. Firma con jarsigner'
    if (Test-Path $app) { Remove-Item $app -Recurse -Force }
    New-Item -ItemType Directory -Force $app | Out-Null
    $jarFirmado = Join-Path $app 'GymFitManager.jar'
    & "$Jdk\bin\jarsigner.exe" -keystore $Keystore -storepass:env GF_KEYSTORE_PASS -signedjar $jarFirmado $jarSinFirmar $Alias
    if ($LASTEXITCODE -ne 0) { throw 'jarsigner no ha podido firmar el JAR' }
    $verificacion = & "$Jdk\bin\jarsigner.exe" -verify $jarFirmado 2>&1 | Out-String
    if ($verificacion -notmatch 'jar verified') { throw "La firma no se verifica:`n$verificacion" }
    Write-Host 'jar verified.'
    New-Item -ItemType Directory -Force (Join-Path $aqui 'entrega') | Out-Null
    Copy-Item $jarFirmado (Join-Path $aqui 'entrega\GymFitManager.jar') -Force

    Paso '3. Java reducido con jlink (runtime\)'
    # Módulos que pide la aplicación según «jdeps --print-module-deps», más idiomas y cifrado
    & "$Jdk\bin\jlink.exe" --add-modules java.base,java.desktop,java.scripting,jdk.jfr,jdk.unsupported,jdk.charsets,jdk.localedata,jdk.crypto.ec `
        --include-locales es,en --strip-debug --no-header-files --no-man-pages --compress zip-6 --output (Join-Path $app 'runtime')
    if ($LASTEXITCODE -ne 0) { throw 'jlink ha fallado' }

    Paso '4. Lanzador .exe con Launch4j'
    & $Launch4j (Join-Path $aqui 'launch4j\gymfit.xml')
    if ($LASTEXITCODE -ne 0) { throw 'Launch4j ha fallado' }

    Paso '5. Instalador con Inno Setup'
    & $InnoSetup /Q (Join-Path $aqui 'inno\GymFitManager.iss')
    if ($LASTEXITCODE -ne 0) { throw 'Inno Setup ha fallado' }

    Paso 'Listo'
    Get-ChildItem (Join-Path $aqui 'salida') -File | ForEach-Object { '{0}  ({1:N1} MB)' -f $_.FullName, ($_.Length / 1MB) }
}
finally {
    Remove-Item Env:GF_KEYSTORE_PASS -ErrorAction SilentlyContinue
}

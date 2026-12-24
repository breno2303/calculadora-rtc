; Compile com: iscc instalador.iss  (Inno Setup 6)
[Setup]
AppName=Calculadora da Reforma Tributaria
AppVersion=0.1.0
AppPublisher=Prototipo - nao e um produto oficial da Receita Federal
DefaultDirName={autopf}\CalculadoraRTC
DefaultGroupName=Calculadora RTC
; Padrao: instalar em Program Files (somente administradores alteram os arquivos). O usuario pode escolher "somente para mim" na janela inicial.
PrivilegesRequired=admin
PrivilegesRequiredOverridesAllowed=dialog
OutputDir=dist
OutputBaseFilename=Instalador-CalculadoraRTC
Compression=lzma2
SolidCompression=yes
ArchitecturesInstallIn64BitMode=x64compatible
UninstallDisplayIcon={app}\CalculadoraRTC.exe

[Tasks]
Name: "icone"; Description: "Criar atalho na area de trabalho"

[Files]
Source: "dist\app\CalculadoraRTC\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{group}\Calculadora RTC"; Filename: "{app}\CalculadoraRTC.exe"
Name: "{group}\Diagnostico (suporte)"; Filename: "{app}\diagnostico.bat"
Name: "{autodesktop}\Calculadora RTC"; Filename: "{app}\CalculadoraRTC.exe"; Tasks: icone

[Run]
Filename: "{app}\CalculadoraRTC.exe"; Description: "Abrir a calculadora"; Flags: nowait postinstall skipifsilent

# Relatorio de suporte da Calculadora da Reforma Tributaria. Nao envia nada pela internet: grava um arquivo na Area de Trabalho.
$ErrorActionPreference = 'Continue'
$raiz = $PSScriptRoot
$java = Join-Path $raiz 'runtime\bin\java.exe'
$app = Join-Path $raiz 'app'
$saida = Join-Path ([Environment]::GetFolderPath('Desktop')) 'diagnostico-calculadora-rtc.txt'
$o = New-Object System.Collections.Generic.List[string]
function L([string]$t) { $o.Add($t); Write-Host $t }

L "Diagnostico da Calculadora da Reforma Tributaria - $(Get-Date)"
L "Pasta do aplicativo: $raiz"
$os = Get-CimInstance Win32_OperatingSystem
L "Windows: $($os.Caption) $($os.Version) $($os.OSArchitecture)"
L ("Memoria: total {0:N0} MB, livre {1:N0} MB" -f ($os.TotalVisibleMemorySize / 1024), ($os.FreePhysicalMemory / 1024))
L "Usuario: $env:USERNAME | Perfil: $env:USERPROFILE"
foreach ($v in 'JAVA_TOOL_OPTIONS', '_JAVA_OPTIONS', 'JDK_JAVA_OPTIONS', 'JAVA_HOME') {
  $x = [Environment]::GetEnvironmentVariable($v)
  if ($x) { L "Variavel de ambiente $v = $x" }
}
$vc = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64' -ErrorAction SilentlyContinue).Installed
L "Visual C++ 2015-2022 (x64) instalado: $vc"
L "--- Arquivos"
foreach ($f in 'CalculadoraRTC.exe', 'runtime\bin\java.exe', 'runtime\bin\server\jvm.dll', 'app\launcher.jar', 'app\bin\api-regime-geral.jar', 'app\bin\api-simples-nacional.jar', 'app\calculadora\db\calculadora-pro.db', 'app\web\index.html', 'app\integridade.sha256') {
  L ("  {0}: {1}" -f $f, (Test-Path (Join-Path $raiz $f)))
}

if (Test-Path $java) {
  L "--- java -version (Java embutido)"
  (& $java -version 2>&1) | ForEach-Object { L "  $_" }
  L "--- modulos do Java embutido"
  ((& $java --list-modules 2>&1) -join ', ') | ForEach-Object { L "  $_" }
  L "--- teste de inicializacao (ate 90 segundos)"
  $env:CALCRTC_HEADLESS = '1'
  $out = Join-Path $env:TEMP 'diag-launcher-out.txt'
  $err = Join-Path $env:TEMP 'diag-launcher-err.txt'
  $p = Start-Process -FilePath $java -ArgumentList @("-Dapp.home=`"$app`"", '-Djava.awt.headless=true', '-jar', "`"$app\launcher.jar`"") -PassThru -RedirectStandardOutput $out -RedirectStandardError $err -WindowStyle Hidden
  $ok = $false; $porta = $null
  for ($i = 0; $i -lt 45 -and -not $ok; $i++) {
    Start-Sleep 2
    foreach ($pt in 9000..9010) {
      try { $r = Invoke-WebRequest -UseBasicParsing -TimeoutSec 2 "http://localhost:$pt/api/regime/calculadora/dados-abertos/ufs"; if ($r.StatusCode -eq 200) { $ok = $true; $porta = $pt; break } } catch { }
    }
    if ($p.HasExited) { break }
  }
  L "Servicos responderam: $ok (porta $porta)"
  if ($p.HasExited) { L "O launcher encerrou com o codigo $($p.ExitCode)" }
  if ($porta) {
    foreach ($rota in 'integridade', 'saude') { try { L "  /${rota}: $((Invoke-WebRequest -UseBasicParsing -TimeoutSec 5 "http://localhost:$porta/$rota").Content)" } catch { L "  /${rota}: falhou" } }
  }
  L "--- saida do launcher"
  foreach ($f in $out, $err) { if (Test-Path $f) { Get-Content $f -Tail 30 | ForEach-Object { L "  $_" } } }
  if (-not $p.HasExited) { & taskkill /PID $p.Id /T /F 2>&1 | Out-Null }
  Remove-Item Env:\CALCRTC_HEADLESS -ErrorAction SilentlyContinue
} else {
  L "ERRO: o Java embutido nao foi encontrado em $java (instalacao incompleta ou arquivo removido por antivirus)."
}

L "--- logs em $env:USERPROFILE\.calculadora-rtc\logs"
Get-ChildItem "$env:USERPROFILE\.calculadora-rtc\logs\*.log" -ErrorAction SilentlyContinue | ForEach-Object {
  L "== $($_.Name)"
  Get-Content $_.FullName -Tail 40 | ForEach-Object { L "  $_" }
}
$o | Set-Content -Path $saida -Encoding UTF8
Write-Host ""
Write-Host "Relatorio salvo em: $saida"

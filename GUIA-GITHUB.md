# Guia: colocar a automação no GitHub

Resultado final: toda segunda-feira o GitHub baixa as versões novas dos repositórios da Receita, reconstrói o aplicativo,
roda a verificação e, se tudo passar, publica o instalador. O aplicativo instalado avisa o usuário da nova versão.

## 0. Antes de começar
1. Conta no GitHub (https://github.com, gratuita).
2. Git para Windows (https://git-scm.com/download/win), instalação com as opções padrão. Confira no Prompt: `git --version`.
3. A pasta do projeto atualizada com o zip mais recente (precisa conter `.github\workflows`, `config`, `testes` e este `.gitignore`).

## 1. Criar o repositório
1. No GitHub, clique em **+** (canto superior direito) > **New repository**.
2. Nome: por exemplo `calculadora-rtc`. Em **Public** (veja o aviso abaixo) ou Private.
3. **Não** marque "Add a README", ".gitignore" nem licença (o projeto já tem seus arquivos).
4. Clique em **Create repository**. Copie o endereço que aparece (`https://github.com/SEU_USUARIO/calculadora-rtc.git`).

Público ou privado? O aviso de atualização do aplicativo baixa o `versao.json` das "Releases". Em repositório **privado** esse arquivo exige login, e o aviso não funciona para os usuários. Para distribuir com aviso automático, use repositório público (ele contém só o nosso código; os repositórios da Receita são baixados no momento do build) ou hospede o `versao.json` e o instalador em outro endereço https.

## 2. Enviar o projeto
No Prompt de Comando, dentro da pasta do projeto:
```
cd C:\calculadora-impostos-prototipo
git init -b main
git add .
git status
```
Confira no `git status` que NÃO aparecem `regime-regular`, `simples-nacional`, `danfse`, `bin\*.jar`, `calculadora\db\*.db` nem `dist` (o `.gitignore` os exclui). Depois:
```
git commit -m "Primeira versão"
git remote add origin https://github.com/SEU_USUARIO/calculadora-rtc.git
git push -u origin main
```
Na primeira vez o Windows abre uma janela para você entrar no GitHub pelo navegador; autorize. Atualize a página do repositório: os arquivos devem aparecer, inclusive a pasta `.github\workflows`.
Se o Git pedir seu nome e e-mail: `git config --global user.name "Seu Nome"` e `git config --global user.email "voce@exemplo.com"`, e repita o `git commit`.

## 3. Ativar e rodar o fluxo pela primeira vez
1. No repositório, aba **Actions**. Se aparecer um botão verde de ativação, clique nele.
2. Na coluna da esquerda, escolha **Atualizar dados e gerar instalador**.
3. Botão **Run workflow** (à direita) > branch `main` > **Run workflow**.
4. Clique na execução que aparecer (ícone amarelo girando) para acompanhar os passos. Estimativa: de 10 a 25 minutos na primeira vez.
5. Verde = sucesso. Vermelho = falha: clique no passo vermelho para ver o log (veja "Se algo falhar").

Permissão: o fluxo já declara que precisa escrever no repositório (para publicar a versão). Se der erro 403 ao publicar, vá em **Settings > Actions > General > Workflow permissions** e marque **Read and write permissions**.

## 4. Onde está o resultado
Aba **Code**, coluna da direita, **Releases**. Cada execução bem-sucedida cria uma versão (`v0.1.N`) com:
- `Instalador-CalculadoraRTC.exe` (o que você entrega ao usuário);
- `versao.json` (lido pelo aviso de atualização).
O link permanente do último instalador é `https://github.com/SEU_USUARIO/calculadora-rtc/releases/latest/download/Instalador-CalculadoraRTC.exe`.
O fluxo configura sozinho o `urlVersao` do aplicativo gerado, então não há ajuste manual: quem instalar uma versão antiga verá "Nova versão disponível" quando sair uma nova.

## 5. Assinar o instalador (opcional, depois de ter o certificado)
1. Converta o certificado para Base64 e copie (PowerShell): `[Convert]::ToBase64String([IO.File]::ReadAllBytes("C:\caminho\certificado.pfx")) | Set-Clipboard`
2. No repositório: **Settings > Secrets and variables > Actions > New repository secret**.
3. Crie `CERT_PFX_BASE64` (cole o texto copiado) e `CERT_SENHA` (a senha do certificado).
4. Rode o fluxo de novo. Nunca coloque o arquivo .pfx nem a senha dentro do repositório.

## 6. Rotina do dia a dia
- **Automático:** toda segunda-feira o fluxo roda sozinho. Todo dia 1º o GitHub abre um chamado (aba **Issues**) com a lista de conferência de alíquotas e normas. Clique em **Watch > All activity** para receber e-mail.
- **Quando sair uma resolução do Senado ou do CGSN:** no GitHub, abra `config/aliquotas.json` (ou `simples.json`), clique no lápis (Edit), altere valor, status, fonte e data, e clique **Commit changes**. Depois, **Actions > Run workflow**. Em poucos minutos há um instalador novo, já testado.
- **Se um caso de verificação falhar:** nada é publicado. Veja o log: pode ser um erro novo nos dados da Receita ou um exemplo oficial que mudou. Se for mudança legítima, ajuste `config/casos-teste.json`.

## 7. Se algo falhar
| Sintoma no log | Causa provável | O que fazer |
|---|---|---|
| "Repository not found" ao baixar um repositório | Nome ou organização errados | Corrija `repository:` em `.github/workflows/atualizar.yml` (organização `ReceitaFederal`; o nome do repositório do DANFSe foi deduzido) |
| "Unable to find Go version" | O `go.mod` pede uma versão de Go que o `setup-go` não tem | Mude `go-version-file` para uma versão fixa (`go-version: '1.2x'`) |
| Falha em `construir.bat` | JDK, Maven ou migração do banco | Leia a mensagem acima do erro; compare com sua execução local |
| "As APIs não iniciaram" | Aplicação demorou ou caiu | O log imprime `launcher.out` e `launcher.err` |
| "FALHOU" na verificação | Divergência real | Leia o caso e o valor obtido; decida se é erro ou mudança legítima |
| 403 ao publicar a Release | Permissão do fluxo | Veja o passo 3 (Workflow permissions) |
| Fluxo semanal parou de rodar | O GitHub desativa agendamentos de repositórios sem atividade por cerca de 60 dias | Em **Actions**, reative o fluxo ou faça qualquer commit |

## 8. Custos e cuidados
- Repositório público: Actions gratuito. Privado: há cota mensal de minutos, e os executores Windows consomem o dobro.
- Tudo o que é enviado a um repositório público é visível a todos: não envie XMLs de notas reais, senhas, certificados nem dados de clientes. A pasta `dados-de-teste` só tem exemplos.
- Mantenha os avisos de licença dos repositórios da Receita (já copiados no instalador) e escolha uma licença para o seu código (Add file > Create new file > `LICENSE`).

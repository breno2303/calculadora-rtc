# Calculadora da Reforma Tributária — protótipo local

Simulador local de CBS, IBS e Imposto Seletivo (Regime Geral), Simples Nacional e DANFSe, montado sobre as
APIs oficiais da Receita Federal/SERPRO (repositórios regime-regular, simples-nacional e danfse).
Abre em http://localhost:9000. **Resultados são simulações, sem valor legal; não é um produto oficial da Receita Federal.**
O Launcher.java sobe as APIs, serve o front-end (web\) e faz o proxy (sem CORS). Nenhum dado sai do computador.

## Estrutura
```
calculadora-impostos-prototipo\
  regime-regular\  simples-nacional\  danfse\      repositórios da Receita
  Launcher.java  iniciar.bat  construir.bat  empacotar.bat  assinar.bat  instalador.iss
  web\  config\  dados-de-teste\  recursos\
  bin\ (JARs)    calculadora\db\ (banco)           gerados por construir.bat
```

## Preparar (uma vez) e usar
- `construir.bat`: gera o banco SQLite (Flyway), compila os 2 JARs e, se houver Go, o `danfse.wasm`. Requer JDK 25 com JAVA_HOME (pasta do JDK, sem `\bin`).
- `iniciar.bat` (Windows) ou `./iniciar.sh`: abre o aplicativo. O navegador só abre quando as APIs estão respondendo; a tela mostra "Serviços prontos" na barra lateral.
- Portas: o aplicativo usa 9000 (ou a próxima livre até 9010) e escolhe portas livres para as APIs. Logs em `%USERPROFILE%\.calculadora-rtc\logs`.

## Funções

### Regime Geral
Cálculo de CBS, IBS (estadual e municipal) e IS por item. Informe data do fato gerador, UF, município e itens (NCM/NBS, CST, cClassTrib, base, quantidade). Autocomplete de UF, município, NCM, NBS e cClassTrib; ao preencher NCM/NBS e cClassTrib, o sistema valida a combinação antes de calcular (contorno vermelho). O resultado mostra, por item, alíquota, redução, alíquota efetiva e valor, a memória de cálculo e os totais. Os erros indicam o campo e contornam o campo errado.

### Imposto Seletivo
No Regime Geral, abra "Imposto Seletivo (opcional)" e informe, por número de item, CST IS, cClassTrib IS, base, quantidade, unidade, alíquota ad valorem (%) e imposto informado. O botão "Exemplo oficial com IS" carrega o exemplo da documentação.

### Comparar cenários de alíquota
Card no fim da aba Regime Geral. Recalcula os mesmos itens com outras alíquotas nominais (CBS, IBS estadual e municipal) e mostra total e diferença em relação à alíquota atual. Os cenários iniciais vêm de `config\aliquotas.json` (campo `cenarios`). Vale a partir de 2027 e mostra o imposto bruto, sem créditos de compras.

### Alíquotas padrão
`config\aliquotas.json` define as alíquotas nominais por período, com status (`oficial`, `a_confirmar`, `exemplo`), fonte e data. Em 09/12/2026 o valor de CBS para 2027 está em **10,4% (a confirmar)**: a CAE do Senado aprovou a referência de 10,5% e a CBS cobrada em 2027–2028 é a referência menos 0,1 p.p.; falta a votação do plenário (prazo legal 15/12/2026; sem resolução, vale o cálculo do TCU, 11,3%, que resulta em 11,2%). O cenário de 11,2% está no comparador. Edite o arquivo e reabra o aplicativo quando a resolução for publicada (veja "Rotina de atualização").

### Rotina de atualização
1. **Alíquotas** (`config\aliquotas.json`): ao ser publicada a Resolução do Senado, calcule CBS nominal = referência − 0,1 p.p. (2027–2028), ajuste `cbs`, troque `status` para `oficial`, preencha `fonte` com o número e a data da resolução e atualize `atualizadoEm`. Reabra o aplicativo.
2. **Dados oficiais** (NCM, NBS, cClassTrib, reduções, municípios): substitua as pastas dos repositórios pelas versões novas, apague os arquivos `.db` (em `regime-regular\calculadora\db` e `calculadora\db`), rode `construir.bat` e confira a versão exibida na barra lateral.
3. **Tabelas do Simples** (`config\simples.json`): atualize quando o CGSN alterar tabelas ou repartições; complete os Anexos III a V.
4. Após qualquer atualização, rode a aba **Verificação** e, em seguida, `empacotar.bat`.
5. Periodicidade sugerida: conferir mensalmente e a cada publicação oficial relevante; registrar a data e o responsável.
### Simples Nacional
Cálculo de CBS e IBS para optantes, com tipo de documento (NFS-e usa opSimpNac, regApIBSCBSSN e regApTribSN; os demais usam CRT e tpRegimeIBSCBS), alíquotas efetivas por anexo (PGDAS-D), fator r, impedimento do sublimite e atividade (autocomplete). Mostra regime de apuração, valores por item e totais. Não há geração de XML para o Simples na API.

### Calculadora da alíquota efetiva (Simples)
Na aba Simples: informe a receita dos últimos 12 meses (RBT12) e o anexo. Calcula faixa, alíquota nominal, valor a deduzir e alíquota efetiva `(RBT12 × nominal − dedução) / RBT12`. As tabelas dos Anexos I a V ficam em `config\simples.json`. O percentual de CBS e IBS usa a repartição do anexo: só estão cadastrados os Anexos I e II (2027–2028, status "a confirmar"); para os demais, informe a repartição do Anexo da Resolução CGSN 196/2026. "Usar nos campos abaixo" preenche a tabela de alíquotas efetivas. **Confirme sempre com o PGDAS-D**, que prevalece. A 6ª faixa do Anexo I (nominal de 18,9% em 2027–2028, segundo fontes públicas) está com 19,0% e há um aviso na tela.

### Cálculo em lote
Aba "Cálculo em lote": arraste vários XMLs (NF-e, NFC-e, NFS-e) e/ou CSVs (use "Baixar modelo CSV"; decimais com vírgula são aceitos). Regime Geral: data, UF e município vêm de cada nota (padrões do lote se ausentes) e as alíquotas vêm de `config\aliquotas.json`. Simples: o tipo de documento vem do XML; regime, alíquotas efetivas e ISS vêm da aba Simples; atividade e cClassTrib padrão são informados no lote. Resultado com totais, tabela por nota e detalhes por item; exporta PDF, CSV e JSON.

### Base de cálculo unificada
Mostra a base do Regime Geral, do Imposto Seletivo e do Simples Nacional a partir dos componentes da nota (valor do produto, frete, seguro, outras despesas, desconto, IS, PIS, COFINS, ICMS, FCP), com os avisos da API.

### DANFSe
Gera o PDF do DANFSe a partir do XML da NFS-e, no navegador (WebAssembly; o XML não sai do computador) ou, se faltar o WASM, pelo serviço Go em `bin\danfse-service`.

### Exportação
Após calcular: **Imprimir / salvar PDF** (use "Salvar como PDF" na impressão), **Exportar CSV** (`;` e vírgula decimal, abre no Excel), **Salvar JSON** (requisição e resposta, para auditoria) e **Gerar XML** (grupo de tributação IBS/CBS, validado pela API; exige itens sem inconsistência; só Regime Geral).

### Histórico e cenários salvos
Cada cálculo (Regime Geral e Simples) é gravado automaticamente; o sistema mantém os 100 mais recentes. "Salvar cenário" guarda um registro com nome, que não é apagado. Aba "Histórico": abrir (restaura o formulário), salvar/desafixar, excluir, baixar CSV de lotes. Os dados ficam em arquivos em `%USERPROFILE%\.calculadora-rtc\dados`, e não no navegador, então não se perdem se a porta mudar. Só a própria página consegue gravar (origem verificada).

### Versão dos dados e aviso de atualização
A barra lateral mostra a versão dos dados oficiais em uso; com internet, a API compara com a versão remota e avisa se houver uma mais nova (atualize os repositórios e gere o aplicativo de novo). A versão também sai no PDF e nos JSONs.
Para avisar sobre uma nova versão do próprio aplicativo, publique em um endereço https um JSON `{"versao":"0.2.0","url":"https://.../Instalador-CalculadoraRTC.exe"}` e informe o endereço em `urlVersao` de `config\atualizacao.json` (mantenha `versaoAtual` igual à AppVersion de `instalador.iss`). O aplicativo apenas avisa e oferece o link; a instalação é feita pelo usuário.

### Ajuda
Aba "Ajuda": glossário (CBS, IBS, IS, NCM, NBS, CST, cClassTrib, alíquotas, Simples), significado dos estados e erros frequentes (REG-011, VSN-018/019) e botão para carregar o catálogo de erros da API. Os cabeçalhos da tabela de itens têm dicas ao passar o mouse.

### Verificação (casos de teste automáticos)
Aba "Verificação": executa os casos de `config\casos-teste.json`, com resultados dos exemplos e dos testes oficiais dos repositórios (exemplo do Regime Geral, base unificada, regimes e erros do Simples) e de fórmulas locais (alíquotas efetivas nos tetos das faixas e as fixtures de CBS/IBS do Anexo I e II). Mostra passou/falhou com o valor obtido e o esperado. Rode após atualizar os repositórios ou o banco; novos casos podem ser acrescentados ao arquivo.


## Automação das atualizações
O que **pode** ser automatizado (dados, build, testes, publicação) e o que **não deve** (decisão sobre alíquotas e normas):

| Etapa | Automática? | Como |
|---|---|---|
| Baixar as versões novas dos repositórios da Receita | Sim | `atualizar-local.bat` (local) ou o fluxo semanal do GitHub |
| Regenerar banco, JARs e WASM | Sim | `construir.bat` (chamado pelos dois acima) |
| Testar contra os casos oficiais | Sim | `node testes/verificar.mjs [url]` (código de saída 1 se algum caso falhar) |
| Gerar, assinar e publicar o instalador | Sim | `.github/workflows/atualizar.yml` (toda segunda-feira, e sob demanda) |
| Avisar o usuário de nova versão | Sim | `config\atualizacao.json` aponta para o `versao.json` publicado |
| Detectar que a base oficial já traz a alíquota da CBS | Sim | a tela mostra "Base oficial da API (CBS)" sob as alíquotas |
| Lembrar de conferir normas | Sim | `.github/workflows/lembrete.yml` abre um chamado mensal com a lista de conferência |
| Fixar a alíquota (Resolução do Senado) e as tabelas do CGSN | **Não** | decisão humana: edite `config\aliquotas.json` / `config\simples.json` |

**Atualização local (sem GitHub):** com JDK 25 e internet, rode `atualizar-local.bat`. Ele baixa os três repositórios (organização `ReceitaFederal`, ajuste `ORG` no script se mudar), apaga o banco antigo e roda `construir.bat`. Depois abra o aplicativo e rode a aba Verificação.

**Atualização na nuvem (GitHub Actions):**
1. Crie um repositório no GitHub e envie esta pasta (sem as pastas dos três repositórios da Receita nem `bin`, `calculadora\db` e `dist`; o fluxo as baixa sozinho).
2. Em Settings > Actions, permita a execução e a escrita no repositório. Rode "Atualizar dados e gerar instalador" manualmente uma vez (Actions > Run workflow).
3. Opcional, para assinar: crie os segredos `CERT_PFX_BASE64` (o .pfx em Base64) e `CERT_SENHA`.
4. A cada execução bem-sucedida o fluxo publica uma versão (Releases) com o instalador e o `versao.json`, e o aplicativo instalado passa a avisar o usuário. Se os casos de verificação falharem, nada é publicado.
O passo a passo completo está em `GUIA-GITHUB.md`. Os fluxos não foram executados no GitHub ainda: confira o primeiro resultado em Actions e ajuste se algum passo falhar.

## Instalador, assinatura e distribuição (Windows)
- `empacotar.bat`: compila o launcher, cria o Java embutido (jlink), gera `dist\app\CalculadoraRTC\CalculadoraRTC.exe` (jpackage, com ícone) e, com o Inno Setup 6 instalado, `dist\Instalador-CalculadoraRTC.exe` (instalação por usuário, sem administrador). Se faltar módulo Java em execução, use `set MODULOS=ALL-MODULE-PATH` antes.
- O aplicativo instalado mostra uma pequena janela com "Abrir no navegador" e "Encerrar" (fechar no X só minimiza).
- **Assinatura digital:** defina `CERT_PFX` (caminho do .pfx) e `CERT_SENHA`; o `empacotar.bat` chama `assinar.bat` para assinar o .exe e o instalador (signtool do Windows SDK, carimbo de tempo DigiCert). É necessário um certificado de assinatura de código emitido por uma autoridade certificadora. Sem assinatura, o Windows SmartScreen pode alertar.
- Licenças dos repositórios (MIT, conforme os READMEs) são copiadas para `app\licencas`.

## Limitações conhecidas
- Não testado ainda com notas reais nem em Windows no aplicativo empacotado; rode a aba Verificação e confira lotes com casos conhecidos.
- Comparador e lote mostram imposto bruto (sem créditos de compras).
- Faltam: modo "assistido" do Simples, instalação automática de atualizações e cobertura das tabelas de repartição CBS/IBS dos Anexos III a V.

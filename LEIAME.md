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

### MEI (DAS e limite de receita)
Aba "MEI", com tabelas em `config\mei.json` (editáveis, com status e fonte em cada valor):
- **Calculadora do DAS-MEI:** informe a competência, a atividade (comércio/indústria, serviços ou ambos), o salário mínimo vigente e o percentual de INSS (5%, ou 12% para o MEI caminhoneiro). O sistema soma INSS, ICMS, ISS, CBS e IBS conforme o ano. Valores de 2027 e 2028: ICMS R$ 1,00, ISS R$ 5,00, CBS R$ 0,994 e IBS R$ 0,006; a tabela segue até 2033 (CBS R$ 1,00 e IBS R$ 2,00). Exemplo com salário mínimo de R$ 1.621,00: comércio R$ 83,05 e serviços R$ 87,05 em 2027. Os valores de 2027 em diante estão como **"a confirmar"** (Anexo XIII da Resolução CGSN 190/2026, conforme fontes secundárias); o texto da resolução ainda deve ser conferido.
- **Controle do limite:** limite anual de R$ 81 mil (até 2026), R$ 110 mil (2027) e R$ 140 mil (a partir de 2028), pela LC 238/2026 (fontes indicam que a ampliação depende do cumprimento do art. 3º: confirme). Para quem abre o MEI no ano, o limite é proporcional aos meses de atividade (por exemplo, abertura em julho de 2027 dá R$ 55 mil). Informe a receita mensal e veja uso do limite, saldo, projeção do ano e a situação: dentro do limite, excesso de até 20% (excedente tributado e desenquadramento a partir de janeiro do ano seguinte) ou acima de 20% (desenquadramento retroativo). As regras de desenquadramento vêm de fontes secundárias: confirme na LC 123/2006 (art. 18-A).
- O salário mínimo de 2027 ainda não está em `config\mei.json`: edite quando for publicado.
- É uma conferência e um planejamento: a guia oficial é emitida no PGMEI/Portal do Empreendedor.

### Qual é o meu caso? (enquadramento) e limites de MEI e pessoa física
Aba "Qual é o meu caso?": o usuário responde quem é (empresa, MEI, pessoa física com atividade ou consumidora) e, para empresas, o regime (Simples, Simples com opção pelo regime regular, Lucro Presumido/Real). O sistema indica a aba certa ou informa que o caso está **fora do escopo**, com a base e um aviso para confirmar com o contador. As abas Regime Geral e Simples Nacional têm um link para esse assistente.
- **MEI:** sem cálculo de CBS e IBS por item (a API oficial do Simples recusa CRT 4 e opSimpNac 2): o DAS é fixo. O assistente leva à aba **MEI**, que calcula o DAS e controla o limite de receita.
- **Pessoa física consumidora:** fora do escopo (não apura tributo; o cashback ainda não é tratado pela calculadora oficial).
- **Pessoa física com atividade:** pode ser contribuinte do regime regular; nesse caso use o Regime Geral, que não distingue pessoa física de jurídica. Os limites de receita que definem a condição de contribuinte **não** estão no sistema: confirme na LC 214.
- O erro **VSN-019** (operação fora do escopo do Simples: MEI, regime regular ou regime normal puro) agora vem com orientação para o assistente.
- Não há API própria para MEI ou pessoa física: seria uma interpretação própria da lei, e exigiria validação de um tributarista e testes oficiais. Se a Receita passar a calcular esses casos, a automação de atualização trará a novidade.

### Ajuda
Aba "Ajuda": glossário (CBS, IBS, IS, NCM, NBS, CST, cClassTrib, alíquotas, Simples), significado dos estados e erros frequentes (REG-011, VSN-018/019) e botão para carregar o catálogo de erros da API. Os cabeçalhos da tabela de itens têm dicas ao passar o mouse.

### Verificação (casos de teste automáticos)
Aba "Verificação": executa os casos de `config\casos-teste.json`, com resultados dos exemplos e dos testes oficiais dos repositórios (exemplo do Regime Geral, base unificada, regimes e erros do Simples) e de fórmulas locais (alíquotas efetivas nos tetos das faixas e as fixtures de CBS/IBS do Anexo I e II). Mostra passou/falhou com o valor obtido e o esperado. Rode após atualizar os repositórios ou o banco; novos casos podem ser acrescentados ao arquivo.



## Ambiente de construção: JDK 25 e Go
**O usuário final não precisa de nada disso:** o aplicativo instalado leva o Java embutido (jlink) e não usa Go (o `danfse.wasm` é gerado na construção). JDK e Go só são necessários na máquina que **constrói** o programa (`construir.bat`, `empacotar.bat`, `atualizar-local.bat`).
- `ambiente.bat` (chamado automaticamente pelos três scripts): corrige o `JAVA_HOME` nesta janela (remove aspas e `\bin`, e se estiver inválido procura um JDK 25 em `ferramentas\jdk`, `Program Files\Java`, Eclipse Adoptium, Microsoft, Corretto e Zulu), confere se é o Java 25 e encontra o Go. Não altera o Windows.
- `preparar-ambiente.bat` (rodar uma vez, como administrador): instala o JDK 25 e o Go a partir dos instaladores colocados em `ferramentas\` (`jdk-25*.msi` ou `.exe`, e `go*.windows-amd64.msi`) e define o `JAVA_HOME` para todo o computador, substituindo valores antigos ou errados. Abra um terminal novo depois.
- Se o JDK for instalado por MSI, o script o coloca em `C:\Program Files\Java\jdk-25`. Os logs ficam em `%TEMP%\instalacao-jdk.log` e `instalacao-go.log`.
- Licença: o aplicativo distribuído carrega um Java gerado a partir do seu JDK. Prefira um OpenJDK de licença livre para redistribuição (por exemplo, o Temurin, usado pelo CI oficial dos repositórios) e confira os termos do JDK que você usa; o JDK da Oracle tem termos próprios.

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

## Versão instalada: botões de exemplo, requisitos e testes antes de distribuir
- **Botões "Preencher exemplo":** existem só para testes internos. `config\recursos.json` (`botoesExemplo`) os liga; o `empacotar.bat` grava `false` na cópia instalada, e sem o arquivo eles ficam ocultos. Nada a remover manualmente antes de empacotar.
- **Requisitos para instalar:** Windows 10 ou 11 de 64 bits; um navegador atual (Edge, Chrome ou Firefox) como padrão; memória livre de cerca de 2 GB (estimativa: duas aplicações Java rodam em paralelo) e espaço em disco para o instalador; permissão de administrador para o padrão (Program Files) ou escolha "somente para mim"; as portas locais 9000 a 9010 e as portas dinâmicas das APIs liberadas; a pasta temporária do Windows com permissão de gravar e executar arquivos. Não precisa de internet, Java, Go nem das APIs instaladas.
- **Não há garantia de funcionar "sem exceções".** Riscos conhecidos: antivírus ou SmartScreen (instalador sem assinatura), políticas corporativas que bloqueiam executáveis ou servidores locais, computadores antigos (abertura de 30 a 90 s, estimativa), Windows em ARM (não testado), nome de usuário com acentos (não testado) e instalação por usuário sem permissão de gravar na pasta de logs.
- **Teste de aceitação antes de entregar:** (1) o fluxo do GitHub verde, com o teste do aplicativo empacotado sem Java no PATH; (2) instalação no Windows Sandbox ou em máquina virtual limpa, sem Java nem Go, rodando todas as abas e a Verificação; (3) pelo menos um notebook antigo, uma máquina com antivírus corporativo e uma conta de usuário comum (sem administrador); (4) uma conta com acento no nome. Registre os resultados.
- **XML e DANFSe:** o gerador de XML da API oficial **não gera NFS-e** (só valida); gera o grupo IBS/CBS de NF-e, NFC-e, CT-e, BP-e e NF3e. O DANFSe imprime o bloco de IBS/CBS lendo o XML de uma NFS-e **já emitida** (`infNFSe/IBSCBS`, calculado pelo ambiente nacional). Um XML de NFS-e criado aqui não teria validade jurídica.

## Segurança e distribuição
Veja `SEGURANCA.md`. Resumo: o aplicativo instalado leva Java, APIs, banco e DANFSe (WASM) embutidos (o usuário não precisa de Java, Go ou das APIs); confere a integridade dos arquivos a cada abertura e não sobe as APIs se algo foi alterado; as APIs escutam só em 127.0.0.1; o servidor local recusa Host/Origin externos; o instalador vai para Program Files (administrador) por padrão e publica o SHA-256; o fluxo do GitHub só publica depois da sua aprovação (ambiente `publicacao`) e testa o aplicativo empacotado sem Java no PATH. `empacotar.bat` para com erro se faltar o `danfse.wasm` (use `SEM_DANFSE=1` para dispensar).

## Instalador, assinatura e distribuição (Windows)
- `empacotar.bat`: compila o launcher, cria o Java embutido (jlink), gera `dist\app\CalculadoraRTC\CalculadoraRTC.exe` (jpackage, com ícone) e, com o Inno Setup 6 instalado, `dist\Instalador-CalculadoraRTC.exe` (instalação por usuário, sem administrador). Se faltar módulo Java em execução, use `set MODULOS=ALL-MODULE-PATH` antes.
- O aplicativo instalado mostra uma pequena janela com "Abrir no navegador" e "Encerrar" (fechar no X só minimiza).
- **Assinatura digital:** defina `CERT_PFX` (caminho do .pfx) e `CERT_SENHA`; o `empacotar.bat` chama `assinar.bat` para assinar o .exe e o instalador (signtool do Windows SDK, carimbo de tempo DigiCert). É necessário um certificado de assinatura de código emitido por uma autoridade certificadora. Sem assinatura, o Windows SmartScreen pode alertar.
- Licenças dos repositórios (MIT, conforme os READMEs) são copiadas para `app\licencas`.

## Limitações conhecidas
- Não testado ainda com notas reais nem em Windows no aplicativo empacotado; rode a aba Verificação e confira lotes com casos conhecidos.
- Comparador e lote mostram imposto bruto (sem créditos de compras).
- Fora do escopo: cálculo por item de nota para o MEI e pessoa física consumidora (veja "Qual é o meu caso?").
- Faltam: modo "assistido" do Simples, instalação automática de atualizações e cobertura das tabelas de repartição CBS/IBS dos Anexos III a V.

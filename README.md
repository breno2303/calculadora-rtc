Simulador local da reforma tributária (CBS, IBS e Imposto Seletivo), Simples Nacional, MEI e DANFSe, sobre as calculadoras oficiais da Receita Federal/SERPRO. Roda offline no Windows, com cálculo em lote, histórico e verificação automática. Simulação sem valor fiscal; não é produto oficial.

Topics (os marcadores do repositório):

reforma-tributaria  cbs  ibs  imposto-seletivo  simples-nacional  mei  danfse  nfse  calculadora  java  javascript  brasil

Texto de abertura para o README (ou para a seção "About"):

# Calculadora da Reforma Tributária

Aplicativo desktop (Windows) que simula o impacto da reforma tributária brasileira
sobre operações de empresas, usando como motor de cálculo as APIs oficiais de código
aberto da Receita Federal/SERPRO. Tudo roda no computador do usuário: nenhum dado
fiscal sai da máquina.

O que faz
- Regime Geral: CBS, IBS e Imposto Seletivo por item, com autocomplete de NCM, NBS e
  classificação tributária, validação antecipada e comparador de cenários de alíquota.
- Simples Nacional: CBS e IBS com as alíquotas efetivas do PGDAS-D e calculadora da
  alíquota efetiva a partir da receita de 12 meses.
- MEI: DAS-MEI com as parcelas de CBS e IBS e controle do limite anual de receita.
- Cálculo em lote a partir de XMLs de NF-e, NFC-e e NFS-e ou de planilhas CSV.
- Base de cálculo unificada, geração e validação do XML do grupo IBS/CBS e DANFSe.
- Histórico e cenários salvos, exportação em PDF, CSV e JSON, e assistente
  "Qual é o meu caso?".
- Verificação automática com casos dos exemplos e testes oficiais.

Como é feito
- Interface em HTML e JavaScript, servida por um launcher em Java que também sobe as
  APIs oficiais, confere a integridade dos arquivos e restringe tudo ao computador local.
- Instalador com Java embutido (jlink e jpackage) e fluxo no GitHub Actions que baixa as
  versões novas dos repositórios oficiais, testa e publica a versão após aprovação.

Aviso: este é um simulador de apoio e planejamento. Os resultados não têm valor legal,
não substituem a apuração oficial nem a orientação de um contador, e o projeto não é um
produto da Receita Federal. Parte das alíquotas e tabelas está marcada como "a confirmar"
até a publicação das normas definitivas. Consulte o LEIAME.md e o SEGURANCA.md.

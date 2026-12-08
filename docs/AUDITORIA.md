# Auditoria das análises e correspondência com o TCC

Data da revisão: 8 de dezembro de 2026. Base: seis CSVs oficiais recebidos, base consolidada CSV/XLSX, script R, projeto RStudio, histórico/estados R e versão fornecida do TCC. Os dados foram recalculados a partir das fontes; não apenas renomeados.

## Síntese

Os totais educacionais territorializados das 27 UFs do CSV legado conferem com os microdados. A base legada, porém, contém 28 linhas: há uma linha adicional sem UF, com 1.497 ingressantes e 473 concluintes em 2024. Ela é auditada como exclusão territorial, não como 28ª UF. O TCC utiliza concluintes/ingressantes, enquanto a base antiga usa concluintes/matriculados sob nomes semelhantes. O workspace `.RData` contém uma versão posterior, com a razão correta, mas denominadores populacionais afetados pela importação conjunta de pessoas e percentuais do SIDRA.

As conclusões descritivas principais se mantêm: aumento do acesso nas cinco regiões, queda regional da relação concluintes/ingressantes e heterogeneidade racial. Não se declara efeito causal da Lei de Cotas.

## Problemas e correções aplicadas

| Achado | Evidência | Correção |
| --- | --- | --- |
| Duas fórmulas sob o mesmo nome | Em AC/2011, `6489/29919 = 21,69%` na base antiga; o TCC usa `6489/8505 = 76,30%` | Fórmula canônica concluintes/ingressantes, com nome e unidade explícitos |
| Blocos SIDRA em unidades diferentes | 9606 contém um bloco em pessoas e outro em percentual do total geral; a leitura sem delimitar bloco incorpora os dois | Leitor valida cabeçalho, encerra no primeiro `Fonte:` e exige oito idades simples por UF; duplicatas são erro |
| Junção duplicável com 9605 | Também há dois blocos nessa tabela; a importação antiga pode produzir duas linhas por UF | A tabela 9605 não é necessária aos três indicadores finais; fica contextual e inventariada, fora da junção canônica |
| IES públicas/privadas nulas em 2011 | Todas as 27 UFs aparecem com zero em ambas as contagens da base antiga | Classificação pelos códigos administrativos; 284 públicas e 2.081 privadas em 2011 |
| Categoria especial misturada em 2024 | Base legada registra 317 públicas; há 28 instituições de categoria 7 | Separar 289 públicas, 2.244 privadas e 28 especiais; total 2.561 |
| 28ª linha sem UF | CSV legado inclui dados sem UF válida | Base principal tem exatamente 27 UFs × 2 anos; exclusões ficam na tabela de cobertura |
| Unidades ambiguamente formatadas | Variação e diferencial exibidos como `%` nos gráficos antigos e em trechos do TCC | Calcular diferenças em p.p.; conclusão em %; acesso por 10 mil residentes |
| Regressões fora do escopo final | Seção 13 do R e exportação de p-valores/resíduos | Remover do fluxo principal; script histórico fica isolado e rotulado |
| Dependência de estado da sessão | `dir_saida` é usado mas não definido no script; caminho absoluto do computador; restauração de `.RData` | Diretórios relativos, saídas criadas explicitamente, entrada limpa e sem instalação automática de pacotes |
| Escolha silenciosa de cópias | Busca recursiva escolhe o arquivo mais recente pelo mtime | Contrato de nomes e hashes; correspondência ambígua interrompe a ETL |
| Redundâncias e rótulos enganosos | `ganho_real` e `ganho_real_taxa_conclusao` idênticos; bases wide e múltiplos objetos intermediários | Base longa, unidades explícitas e variações nomeadas; sem linguagem de ganho causal ou correção monetária |
| Ausência convertida silenciosamente em zero | `sum(..., na.rm=TRUE)` pode devolver zero para grupo sem valores | Validar contagens territoriais; ausência não vira evidência de zero |

## Efeito numérico da correção do SIDRA

O workspace mistura pequenas parcelas percentuais à população. A diferença máxima foi de **16,43 pessoas no denominador de 2011** e **15,00 no de 2024**. Na escala do acesso, as maiores diferenças foram em RR: cerca de **0,283** (2011) e **0,269** (2024) ingressantes por 10 mil. A correção pode mudar o último decimal impresso, sem inverter a conclusão geral. O arquivo `auditoria_sidra_workspace.csv` apresenta a conferência por UF/ano.

Exemplos de médias regionais corrigidas: Norte/2011 = 853,5, antes 853,4 na Tabela 2; Centro-Oeste/2024 = 2.462,2, antes 2.462,1. Os dados completos, sem arredondamento intermediário, estão em `resumo_regional.csv`.

O diferencial racial de conclusão não usa população como denominador; a correção do SIDRA não altera sua fórmula. A razão de conclusão do TCC permanece distinta da razão concluintes/matriculados da base legada.

## Casos preservados, com leitura correta

- RR/2011, brancos: 1.139/681 × 100 = 167,2540%, arredondado a 167,3%. O valor não foi truncado, removido ou substituído por 100%. Não é taxa individual de coorte.
- Diferenças raciais: calcular cada grupo com seu próprio denominador educacional; o resultado é uma diferença entre relações, não uma composição racial somável.
- Médias regionais: simples entre UFs. Síntese nacional: calcular pelos totais das UFs identificadas. Nunca chamar a média de 27 razões de taxa nacional.

## Dimensões, EAD e cobertura

Não foi encontrado duplicado na chave `CO_CURSO + CO_MUNICIPIO + TP_DIMENSAO`. Há numerosas linhas com as mesmas contagens ou com o mesmo curso em municípios diferentes; elas são registros territoriais legítimos. Remover por curso ou por um subconjunto numérico causaria perda indevida. O pipeline usa dimensões 1/2 com UF válida e inventaria as demais.

Em 2024 ficam fora da análise por UF 1.497 ingressantes e 473 concluintes sem UF identificada. O resumo nacional é explicitamente do recorte territorial e não é anunciado como o total integral oficial. A tabela `cobertura_registros.csv` permite rastrear as dimensões e modalidades excluídas.

O escopo recebido mistura níveis acadêmicos 1/2. Não se alterou silenciosamente o universo do TCC: há uma base histórica `superior` e outra de sensibilidade `graduacao`. Nos dois recortes, o acesso cresce e a conclusão agregada cai nas cinco médias regionais. Se o texto for reformulado para tratar exclusivamente de graduação, usar as saídas `_graduacao` e atualizar o TCC de forma consistente.

A não declaração racial é expressiva: 1.598.307 de 2.359.409 ingressantes territorializados em 2011 (67,7%) e 991.896 de 5.009.116 em 2024 (19,8%). Isso limita comparações raciais intertemporais, sem autorizar imputação de raça/cor ou de condição de cotista.

## Conferência dos arquivos auxiliares

- CSV/XLSX legado: 28 linhas na base, com estrutura redundante; os totais territorializados conferem. O Excel contém dez abas derivadas e não é tratado como fonte independente do CSV.
- `.RData`: 64 objetos identificáveis pelo leitor, com bases, tabelas e resíduos de versões distintas. Os objetos tabulares foram usados para conferência, sem restaurar ou executar funções/ambientes salvos. Nenhum caminho pessoal foi publicado.
- `.RDataTmp`: o leitor disponível não conseguiu interpretar esse estado temporário. Isso não o torna fonte canônica; ficou fora do projeto reproduzível. Não se afirma recuperação integral.
- `.Rhistory`: histórico de comandos e geração manual de relatórios, não um pipeline confiável. Não foi executado nem publicado.
- `.Rproj`: substituído por projeto com restauração e gravação automática de sessão/histórico desativadas.

## Recomendações de revisão do TCC

O TCC original foi preservado como versão recebida. As bases e o código foram corrigidos; o documento não foi reescrito nesta entrega.

1. Usar “indicador agregado de conclusão” para a razão anual concluintes/ingressantes; explicitar que não acompanha uma coorte.
2. Corrigir `%` para **p.p.** em diferenças e variações, inclusive +3,5 em SE, −58,5 em TO e −51,0 em AC. Preservar % para o nível da conclusão.
3. Atualizar os últimos decimais de acesso após a correção dos denominadores SIDRA. Regenerar os mapas do TCC antes de apresentar uma versão com resultados atualizados.
4. Especificar a localização do registro territorial do curso/EAD, distinguindo-a da UF da sede da IES; explicitar os níveis acadêmicos incluídos.
5. Tratar 18–25 anos como referência populacional do acesso, sem afirmar que todos os ingressantes têm essa idade.
6. Identificar médias simples regionais e razão nacional por totais; reconhecer registros sem UF e incompletude racial.
7. Usar linguagem descritiva e comparativa: os dados de dois momentos não identificam efeito causal da Lei de Cotas nem a condição individual de cotista.

## Reprodução, testes e publicação

A ETL foi executada com os arquivos brutos recebidos e novamente com a base curada. Foram configurados testes de fórmulas, divisores inválidos, pessoas versus percentuais no SIDRA, completude territorial/etária, classificação administrativa, caso RR, médias e alternativa de graduação. Os seis hashes de entrada foram verificados.

Há entrada R/RStudio para chamar o motor Python e uma validação independente em R base. **R não está instalado neste ambiente**; a validação R está preparada para GitHub Actions e não é descrita como executada localmente. O workflow também depende de publicação e execução remota; não se antecipa um resultado de CI.

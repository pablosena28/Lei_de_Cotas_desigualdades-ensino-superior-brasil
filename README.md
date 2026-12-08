# Ensino superior brasileiro: acesso, conclusão e desigualdades

**Pablo Matheus Sena dos Santos** · Análise de dados para políticas públicas · UFRRJ

Projeto de portfólio baseado no TCC, com pesquisa aplicada que integra os microdados do Censo da Educação Superior (Inep) e os Censos Demográficos (IBGE) para comparar **27 UFs em 2011 e 2024**. A análise é **descritiva e comparativa**: não estima efeito causal da Lei de Cotas, não acompanha coortes e não mede evasão individual.

![Acesso relativo por região](reports/figures/acesso_regional.png)

## Pergunta e principais resultados

Como os indicadores de acesso e conclusão se distribuíram entre territórios e grupos raciais nos dois anos?

- O acesso relativo aumentou nas cinco regiões, com contrastes territoriais persistentes.
- A relação anual entre concluintes e ingressantes caiu nas médias regionais.
- O diferencial racial da conclusão varia em sinal e magnitude entre as UFs.

| Região | Acesso 2011¹ | Acesso 2024¹ | Variação da conclusão² |
| --- | ---: | ---: | ---: |
| Norte | 853.5 | 1712.8 | -25.5 |
| Nordeste | 576.8 | 1387.2 | -11.4 |
| Sudeste | 935.7 | 2317.7 | -20.0 |
| Sul | 1081.6 | 2588.8 | -18.6 |
| Centro-Oeste | 1173.2 | 2462.2 | -15.7 |

¹ Ingressantes por 10 mil residentes de 18–25 anos, médias simples das UFs. ² Pontos percentuais, calculados antes do arredondamento. Os ingressantes não estão todos nessa faixa etária. Os números usam os denominadores corrigidos após a auditoria.

**Resultado acima de 100% não é truncado:** em RR/2011, 1.139 concluintes brancos ÷ 681 ingressantes brancos × 100 = **167,3%**. São fluxos anuais de coortes distintas, não uma probabilidade individual de conclusão.

## O que este projeto demonstra

Integração de dados oficiais, validação de chaves territoriais, tratamento de exportações do SIDRA, auditoria de fórmulas, análise descritiva e comunicação de limitações. O motor de reprodução foi organizado em Python; o projeto mantém entrada pelo R/RStudio e conferência independente das fórmulas em R base.

## Reproduzir em poucos passos

Requisitos: Python 3.11 ou superior. A partir da raiz do repositório:

```bash
python -m venv .venv
# Linux/macOS: source .venv/bin/activate
# Windows PowerShell: .venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
python -m unittest discover -s tests -v
python -m src.analysis
```

Esse modo verifica a base curada, recalcula os indicadores e gera tabelas CSV e figuras **sem baixar os microdados grandes**.

Para refazer a ETL a partir dos arquivos oficiais:

```bash
python scripts/verificar_fontes.py /caminho/para/arquivos_originais
python -m src.analysis --raw-dir /caminho/para/arquivos_originais
```

Veja [como obter os dados e identificar versões](data/raw/README.md). Nenhum arquivo é escolhido pela data de modificação: mais de uma correspondência gera erro. Não é preciso restaurar `.RData` nem executar `.Rhistory`.

### R/RStudio

Abra `ensino-superior.Rproj`, instale as dependências Python e execute:

```r
Sys.setenv(PYTHON_BIN = "python") # ou o caminho do Python da sua .venv
source("scripts/Indicadores_acesso_conclusao.R")
# Conferência independente, sem executar a ETL:
source("R/validar_indicadores.R")
```

Uma única ETL evita manter dois cálculos divergentes. O R serve como entrada no fluxo e verificação independente. Os testes locais executados e as limitações do ambiente estão em [validação](docs/VALIDACAO.md).

## Dados e entregas

| Caminho | Conteúdo |
| --- | --- |
| `src/` | ETL, indicadores e geração das figuras |
| `data/processed/indicadores_uf.csv` | Base corrigida, 54 observações UF/ano |
| `data/processed/*_graduacao.csv` | Sensibilidade com graduação exclusivamente |
| `data/processed/cobertura_registros.csv` | Dimensões, modalidades e registros sem UF |
| `data/processed/instituicoes_por_uf_sede.csv` | IES públicas, privadas e especiais por sede |
| `data/reference/base_legada.csv` | Base antiga, preservada somente para auditoria |
| `archive/indicadores_original_sanitizado.R` | Script histórico, com caminho pessoal removido |
| `reports/produtos/` | Versão recebida do TCC, com ressalvas da auditoria |
| `tests/` | Contratos científicos e testes de regressão |

[Dicionário de dados](docs/DICIONARIO.csv) · [Metodologia](docs/METODOLOGIA.md) · [Auditoria e errata](docs/AUDITORIA.md)

## Cuidados que mudam a leitura

- O denominador correto da conclusão do TCC é **ingressantes**, e não matriculados. A razão concluintes/matriculados da base antiga não deve receber o mesmo nome.
- Percentual é diferente de pontos percentuais. Variações e diferenciais raciais são apresentados em **p.p.**
- A soma das UFs identificadas é uma síntese nacional do recorte territorial; não inclui registros sem UF. Uma média simples de UFs não é uma taxa nacional calculada pelos totais.
- `TP_DIMENSAO` separa registros territoriais e outras dimensões. Linhas de EAD com o mesmo curso, mas municípios diferentes, são legítimas: não remover por `CO_CURSO` nem por igualdade de contagens.
- O escopo histórico inclui os níveis acadêmicos 1 e 2. A alternativa apenas de graduação está separada; o universo não é alterado silenciosamente.
- Em 2011, 67,7% dos ingressantes territorializados não têm cor/raça declarada. A comparação racial exige especial cautela e não permite imputar cotistas.

## Figuras e TCC

![Variação da conclusão](reports/figures/variacao_conclusao_regional.png)

[Ver diferencial racial de 2024](reports/figures/diferencial_racial_2024.png)

As figuras acima são regeneradas pela base corrigida. O TCC permanece identificado como versão recebida; consultar a [errata](docs/AUDITORIA.md) antes de reutilizar números, unidades ou texto. O documento original não foi reescrito e ainda não incorpora as correções editoriais recomendadas.

## Fontes, autoria e direitos

- Inep, Censo da Educação Superior: [microdados oficiais](https://www.gov.br/inep/pt-br/acesso-a-informacao/dados-abertos/microdados/censo-da-educacao-superior), 2011 e 2024.
- IBGE/SIDRA: [Tabela 9606](https://sidra.ibge.gov.br/tabela/9606), população por idade/cor/sexo, e [Tabela 9605](https://sidra.ibge.gov.br/tabela/9605), população total por cor/raça, Censos 2010 e 2022.
- Pesquisa e portfólio: **Pablo Matheus Sena dos Santos**.
- Código original deste repositório sob licença MIT. Fontes oficiais, textos acadêmicos, imagens institucionais e arquivos históricos mantêm seus direitos e condições próprios; a licença de código não os abrange.

[GitHub](https://github.com/pablosena28) · [LinkedIn](https://www.linkedin.com/in/pablo-sena/)

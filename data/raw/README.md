# Dados de entrada e arquivos grandes

Para refazer a ETL, coloque os **seis arquivos oficiais** aqui ou informe outra pasta com `--raw-dir`. Não execute a partir de um diretório com várias versões do mesmo arquivo. O programa recusa correspondências ambíguas.

| Origem | Padrão de nome aceito | Utilização |
| --- | --- | --- |
| Inep 2011 | `MICRODADOS_CADASTRO_CURSOS_2011*.CSV` | contagens educacionais por território |
| Inep 2024 | `MICRODADOS_CADASTRO_CURSOS_2024*.CSV` | contagens educacionais por território |
| Inep 2011 | `MICRODADOS_CADASTRO_IES_2011*.CSV` | contagem de IES por sede e categoria |
| Inep 2024 | `MICRODADOS_ED_SUP_IES_2024*.CSV` | contagem de IES por sede e categoria |
| SIDRA 9606 | `tabela9606*.csv` | população 18–25 por raça/cor, 2010 e 2022 |
| SIDRA 9605 | `tabela9605*.csv` | origem contextual inventariada, sem uso no denominador etário |

As grafias, tamanhos e SHA-256 das cópias auditadas estão em [fontes_manifesto.json](../../docs/fontes_manifesto.json). O verificador exige esses nomes exatos. A ETL aceita os padrões acima. O formato e o leiaute também são validados: não basta renomear um arquivo de conteúdo diferente.

Fontes: [microdados Inep](https://www.gov.br/inep/pt-br/acesso-a-informacao/dados-abertos/microdados/censo-da-educacao-superior), [SIDRA 9606](https://sidra.ibge.gov.br/tabela/9606) e [SIDRA 9605](https://sidra.ibge.gov.br/tabela/9605). Nos arquivos SIDRA usados, manter o CSV original com os dois blocos: o leitor seleciona apenas população em pessoas e oito idades simples, sem somar percentuais.

O cadastro de cursos de 2024 recebido tem cerca de 432 MiB, acima do limite de 100 MiB por arquivo do GitHub. Não é colocado em Git comum. O repositório versiona a base curada e o manifesto, suficientes para refazer os indicadores e figuras. Os arquivos brutos devem permanecer em `data/raw` localmente ou em um serviço de arquivos/release adequado, preservando os hashes. Não existe uma cópia remota de microdados cuja publicação não tenha sido confirmada.

Os arquivos `.RData`, `.RDataTmp`, `.Rhistory` e `.Rproj.user` ficam fora do Git: são estados/históricos locais, não fontes canônicas de reprodução.

# Metodologia e decisões de escopo

## Unidade, população e território

Cada observação representa uma UF e um ano: 27 UFs × 2 anos = 54 linhas. O agrupamento usa `SG_UF` do cadastro de cursos, associado à localização do curso/registro territorial de oferta. Para EAD, não se deve substituir esse território pela UF da sede da IES. O cadastro de IES usa `SG_UF_IES`, apresentado em uma tabela auxiliar distinta.

As dimensões 1 e 2 com UF válida compõem o recorte principal. Outras dimensões e registros sem UF são inventariados em `cobertura_registros.csv`, sem realocação ou imputação. As chaves curso/município/dimensão são verificadas antes de qualquer soma. Não se aplica `drop_duplicates` a um subconjunto de colunas numéricas.

O escopo histórico do TCC inclui níveis acadêmicos 1 e 2. Foram observados 12.714 ingressantes e 5.998 concluintes de nível 2 em 2011 e 180 ingressantes e 160 concluintes desse nível em 2024. A comparação exclusiva de graduação é calculada separadamente. Não há mudança silenciosa do universo usado no TCC.

## Denominadores e raça/cor

A população de 18–25 anos é a soma de oito idades simples em 2010 para o ano educacional 2011, e em 2022 para 2024. As faixas agregadas de 20–24 anos são excluídas para evitar contagem dupla. Os anos demográficos e educacionais não coincidem. O numerador educacional não tem o mesmo filtro etário; o acesso é um indicador relativo de oferta/ingresso padronizado, não uma taxa de ingresso individual dessa faixa etária.

A importação do SIDRA aceita apenas o bloco cuja variável é população em pessoas; o segundo bloco, percentual do total geral, é excluído. O cabeçalho ano/cor/sexo é validado. Dados ausentes não viram zero. A Tabela 9605 é contextual, não substitui os denominadores etários da Tabela 9606.

Pretos/pardos correspondem à soma das categorias preta e parda, no numerador e no denominador próprios. Os indicadores de brancos e pretos/pardos não são parcelas somáveis do indicador geral. Outras categorias e não declaração não são reclassificadas.

## Fórmulas e unidades

| Indicador | Fórmula | Unidade |
| --- | --- | --- |
| Acesso relativo | ingressantes / população 18–25 × 10.000 | ingressantes por 10 mil residentes de 18–25 anos |
| Conclusão agregada | concluintes / ingressantes × 100 | % |
| Diferencial racial | conclusão de pretos/pardos − conclusão de brancos | pontos percentuais |
| Variação temporal | indicador 2024 − indicador 2011 | p.p. para indicadores em %; por 10 mil para acesso |

Denominador nulo/negativo ou número ausente produz ausência, não infinito nem zero. Valores acima de 100% são possíveis, auditáveis e não truncados. Não acompanham os mesmos estudantes; portanto não são taxas longitudinais de conclusão, evasão ou permanência.

As sínteses regionais são médias simples das UFs. O resumo nacional do recorte é calculado pelos totais das UFs identificadas; os registros sem UF não são incorporados ao denominador de uma UF arbitrária. Cálculos são feitos antes do arredondamento.

## Instituições

Categorias administrativas 1, 2 e 3 são públicas; 4 e 5, privadas; 7 fica separada como especial. Isso corrige as contagens nulas de 2011 e evita classificar automaticamente a categoria especial de 2024 como pública. Organização acadêmica 1 identifica universidade. As somas fecham em pública + privada + especial = total.

## Interpretação e limites

Estudo descritivo/comparativo, sem regressões, identificação causal ou acompanhamento de coortes. A Lei de Cotas é o contexto, e não uma variável de tratamento identificada. O universo não isola beneficiários nem instituições federais. A incompletude racial, a defasagem demográfica e a composição da oferta podem alterar os indicadores. A perspectiva é territorial e agregada; não inferir trajetórias individuais das médias estaduais.

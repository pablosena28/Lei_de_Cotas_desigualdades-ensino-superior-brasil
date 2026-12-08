# ARQUIVO HISTÓRICO, NÃO EXECUTAR COMO PIPELINE CORRIGIDO.
# Caminho pessoal removido. Erros documentados em docs/AUDITORIA.md.
# =========================================================
# Relatório -Indicadores de acesso e conclusão
# =========================================================
# =========================================================
# 1. PACOTES
# =========================================================

pkgs <- c(
  "data.table", "readr", "dplyr", "stringr", "stringi",
  "janitor", "writexl", "ggplot2", "scales", "tibble",
  "broom", "geobr", "sf", "viridis"
)

faltando <- pkgs[!pkgs %in% installed.packages()[, "Package"]]

if (length(faltando) > 0) {
  install.packages(faltando, dependencies = TRUE)
}

suppressPackageStartupMessages({
  library(data.table)
  library(readr)
  library(dplyr)
  library(stringr)
  library(stringi)
  library(janitor)
  library(writexl)
  library(ggplot2)
  library(scales)
  library(tibble)
  library(broom)
  library(geobr)
  library(sf)
  library(viridis)
})

# =========================================================
# 2. DIRETÓRIO
# =========================================================
base_dir <- "data/raw" # Caminho pessoal removido

if (!dir.exists(base_dir)) {
  stop("Diretório não encontrado. Ajuste o caminho em 'base_dir'.")
}

# =========================================================
# 3. FUNÇÕES AUXILIARES
# =========================================================

div_segura <- function(num, den) {
  ifelse(!is.na(num) & !is.na(den) & den > 0, num / den, NA_real_)
}

to_num <- function(x) {
  if (is.numeric(x)) return(x)
  readr::parse_number(
    as.character(x),
    locale = readr::locale(decimal_mark = ",", grouping_mark = ".")
  )
}

limpar_nome <- function(x) {
  x |>
    as.character() |>
    stringr::str_trim() |>
    stringi::stri_trans_general("Latin-ASCII") |>
    stringr::str_to_upper()
}

padronizar_uf <- function(x) {
  toupper(stringr::str_trim(as.character(x)))
}

definir_regiao <- function(uf) {
  dplyr::case_when(
    uf %in% c("AC", "AP", "AM", "PA", "RO", "RR", "TO") ~ "Norte",
    uf %in% c("AL", "BA", "CE", "MA", "PB", "PE", "PI", "RN", "SE") ~ "Nordeste",
    uf %in% c("DF", "GO", "MT", "MS") ~ "Centro-Oeste",
    uf %in% c("ES", "MG", "RJ", "SP") ~ "Sudeste",
    uf %in% c("PR", "RS", "SC") ~ "Sul",
    TRUE ~ NA_character_
  )
}

encontrar_arquivo <- function(padrao) {
  arquivos <- list.files(base_dir, full.names = TRUE, recursive = TRUE, ignore.case = TRUE)
  achado <- arquivos[stringr::str_detect(basename(arquivos), regex(padrao, ignore_case = TRUE))]
  if (length(achado) == 0) return(NA_character_)
  achado[order(file.info(achado)$mtime, decreasing = TRUE)][1]
}

media_segura <- function(x) {
  if (all(is.na(x))) NA_real_ else mean(x, na.rm = TRUE)
}

formata_p <- function(p) {
  ifelse(
    is.na(p),
    NA_character_,
    ifelse(p < 0.001, "<0,001", format(round(p, 3), decimal.mark = ",", nsmall = 3))
  )
}

# =========================================================
# 4. ARQUIVOS NECESSÁRIOS
# =========================================================

arq_cursos_2011 <- encontrar_arquivo("^MICRODADOS_CADASTRO_CURSOS_2011.*\\.csv$")
arq_cursos_2024 <- encontrar_arquivo("^MICRODADOS_CADASTRO_CURSOS_2024.*\\.csv$")
arq_tabela9605 <- encontrar_arquivo("^tabela9605.*\\.csv$")
arq_tabela9606 <- encontrar_arquivo("^tabela9606.*\\.csv$")

cat("\nArquivos localizados:\n")
cat("Cursos 2011:", arq_cursos_2011, "\n")
cat("Cursos 2024:", arq_cursos_2024, "\n")
cat("Tabela 9605:", arq_tabela9605, "\n")
cat("Tabela 9606:", arq_tabela9606, "\n\n")

if (any(is.na(c(arq_cursos_2011, arq_cursos_2024, arq_tabela9605, arq_tabela9606)))) {
  stop("Um ou mais arquivos obrigatórios não foram encontrados no diretório.")
}

# =========================================================
# 5. MAPA DE UFS
# =========================================================

ufs_validas <- c(
  "AC", "AL", "AP", "AM", "BA", "CE", "DF", "ES", "GO",
  "MA", "MT", "MS", "MG", "PA", "PB", "PR", "PE", "PI",
  "RJ", "RN", "RS", "RO", "RR", "SC", "SP", "SE", "TO"
)

mapa_uf <- tibble(
  nome = c(
    "Rondônia", "Acre", "Amazonas", "Roraima", "Pará", "Amapá", "Tocantins",
    "Maranhão", "Piauí", "Ceará", "Rio Grande do Norte", "Paraíba",
    "Pernambuco", "Alagoas", "Sergipe", "Bahia", "Minas Gerais",
    "Espírito Santo", "Rio de Janeiro", "São Paulo", "Paraná",
    "Santa Catarina", "Rio Grande do Sul", "Mato Grosso do Sul",
    "Mato Grosso", "Goiás", "Distrito Federal"
  ),
  uf = c(
    "RO", "AC", "AM", "RR", "PA", "AP", "TO",
    "MA", "PI", "CE", "RN", "PB",
    "PE", "AL", "SE", "BA", "MG",
    "ES", "RJ", "SP", "PR",
    "SC", "RS", "MS",
    "MT", "GO", "DF"
  )
) |>
  mutate(
    nome_limpo = limpar_nome(nome),
    regiao = definir_regiao(uf)
  )

# =========================================================
# 6. POPULAÇÃO 18 A 25 ANOS POR UF, RAÇA/COR
# =========================================================

nomes_9606 <- c(
  "local", "idade",
  "pop_2010_total", "pop_2010_total_homens", "pop_2010_total_mulheres",
  "pop_2010_branca", "pop_2010_branca_homens", "pop_2010_branca_mulheres",
  "pop_2010_preta", "pop_2010_preta_homens", "pop_2010_preta_mulheres",
  "pop_2010_parda", "pop_2010_parda_homens", "pop_2010_parda_mulheres",
  "pop_2022_total", "pop_2022_total_homens", "pop_2022_total_mulheres",
  "pop_2022_branca", "pop_2022_branca_homens", "pop_2022_branca_mulheres",
  "pop_2022_preta", "pop_2022_preta_homens", "pop_2022_preta_mulheres",
  "pop_2022_parda", "pop_2022_parda_homens", "pop_2022_parda_mulheres"
)

pop_idade_raca <- readr::read_delim(
  arq_tabela9606,
  delim = ";",
  skip = 6,
  col_names = nomes_9606,
  col_types = cols(.default = "c"),
  show_col_types = FALSE,
  locale = locale(encoding = "UTF-8")
) |>
  mutate(
    local_limpo = limpar_nome(local),
    idade_num = as.numeric(str_extract(idade, "^\\d+"))
  ) |>
  filter(
    local_limpo %in% mapa_uf$nome_limpo,
    str_detect(idade, "^\\d+ anos$"),
    idade_num >= 18,
    idade_num <= 25
  ) |>
  left_join(mapa_uf |> select(nome_limpo, uf), by = c("local_limpo" = "nome_limpo")) |>
  mutate(across(starts_with("pop_"), to_num))

pop_18_25_uf <- pop_idade_raca |>
  group_by(uf) |>
  summarise(
    pop_18_25_ref2011 = sum(pop_2010_total, na.rm = TRUE),
    pop_branca_18_25_ref2011 = sum(pop_2010_branca, na.rm = TRUE),
    pop_preta_18_25_ref2011 = sum(pop_2010_preta, na.rm = TRUE),
    pop_parda_18_25_ref2011 = sum(pop_2010_parda, na.rm = TRUE),

    pop_18_25_ref2024 = sum(pop_2022_total, na.rm = TRUE),
    pop_branca_18_25_ref2024 = sum(pop_2022_branca, na.rm = TRUE),
    pop_preta_18_25_ref2024 = sum(pop_2022_preta, na.rm = TRUE),
    pop_parda_18_25_ref2024 = sum(pop_2022_parda, na.rm = TRUE),
    .groups = "drop"
  ) |>
  mutate(
    pop_preta_parda_18_25_ref2011 = pop_preta_18_25_ref2011 + pop_parda_18_25_ref2011,
    pop_preta_parda_18_25_ref2024 = pop_preta_18_25_ref2024 + pop_parda_18_25_ref2024,

    prop_branca_18_25_ref2011 = div_segura(pop_branca_18_25_ref2011, pop_18_25_ref2011),
    prop_preta_parda_18_25_ref2011 = div_segura(pop_preta_parda_18_25_ref2011, pop_18_25_ref2011),

    prop_branca_18_25_ref2024 = div_segura(pop_branca_18_25_ref2024, pop_18_25_ref2024),
    prop_preta_parda_18_25_ref2024 = div_segura(pop_preta_parda_18_25_ref2024, pop_18_25_ref2024)
  )

# =========================================================
# 7. POPULAÇÃO TOTAL POR RAÇA/COR
# =========================================================

nomes_9605 <- c(
  "local",
  "pop_total_2010", "pop_branca_2010", "pop_preta_2010", "pop_parda_2010",
  "pop_total_2022", "pop_branca_2022", "pop_preta_2022", "pop_parda_2022"
)

pop_racial_uf <- readr::read_delim(
  arq_tabela9605,
  delim = ";",
  skip = 5,
  col_names = nomes_9605,
  col_types = cols(.default = "c"),
  show_col_types = FALSE,
  locale = locale(encoding = "UTF-8")
) |>
  mutate(local_limpo = limpar_nome(local)) |>
  filter(local_limpo %in% mapa_uf$nome_limpo) |>
  left_join(mapa_uf |> select(nome_limpo, uf), by = c("local_limpo" = "nome_limpo")) |>
  mutate(across(starts_with("pop_"), to_num)) |>
  transmute(
    uf,
    pop_total_2010,
    pop_branca_2010,
    pop_preta_2010,
    pop_parda_2010,
    pop_preta_parda_2010 = pop_preta_2010 + pop_parda_2010,
    prop_branca_total_2010 = div_segura(pop_branca_2010, pop_total_2010),
    prop_preta_parda_total_2010 = div_segura(pop_preta_parda_2010, pop_total_2010),

    pop_total_2022,
    pop_branca_2022,
    pop_preta_2022,
    pop_parda_2022,
    pop_preta_parda_2022 = pop_preta_2022 + pop_parda_2022,
    prop_branca_total_2022 = div_segura(pop_branca_2022, pop_total_2022),
    prop_preta_parda_total_2022 = div_segura(pop_preta_parda_2022, pop_total_2022)
  )

# =========================================================
# 8. CENSO DA EDUCAÇÃO SUPERIOR - CURSOS POR UF
# =========================================================

cols_cursos <- c(
  "SG_UF",
  "QT_ING", "QT_CONC",
  "QT_ING_BRANCA", "QT_ING_PRETA", "QT_ING_PARDA",
  "QT_CONC_BRANCA", "QT_CONC_PRETA", "QT_CONC_PARDA"
)

ler_cursos_uf <- function(arq, ano) {

  cabecalho <- names(data.table::fread(arq, nrows = 0, encoding = "Latin-1"))
  ausentes <- setdiff(cols_cursos, cabecalho)

  if (length(ausentes) > 0) {
    stop(
      "O arquivo ", basename(arq),
      " não possui as colunas: ",
      paste(ausentes, collapse = ", ")
    )
  }

  data.table::fread(
    arq,
    sep = ";",
    encoding = "Latin-1",
    select = cols_cursos,
    na.strings = c("", "NA", "NULL")
  ) |>
    as_tibble() |>
    janitor::clean_names() |>
    mutate(
      uf = padronizar_uf(sg_uf),
      across(
        c(
          qt_ing, qt_conc,
          qt_ing_branca, qt_ing_preta, qt_ing_parda,
          qt_conc_branca, qt_conc_preta, qt_conc_parda
        ),
        to_num
      )
    ) |>
    filter(uf %in% ufs_validas) |>
    group_by(uf) |>
    summarise(
      qt_ing = sum(qt_ing, na.rm = TRUE),
      qt_conc = sum(qt_conc, na.rm = TRUE),

      qt_ing_branca = sum(qt_ing_branca, na.rm = TRUE),
      qt_ing_preta = sum(qt_ing_preta, na.rm = TRUE),
      qt_ing_parda = sum(qt_ing_parda, na.rm = TRUE),

      qt_conc_branca = sum(qt_conc_branca, na.rm = TRUE),
      qt_conc_preta = sum(qt_conc_preta, na.rm = TRUE),
      qt_conc_parda = sum(qt_conc_parda, na.rm = TRUE),
      .groups = "drop"
    ) |>
    mutate(
      qt_ing_pretos_pardos = qt_ing_preta + qt_ing_parda,
      qt_conc_pretos_pardos = qt_conc_preta + qt_conc_parda
    ) |>
    rename_with(~ paste0(.x, "_", ano), -uf)
}

cursos_2011_uf <- ler_cursos_uf(arq_cursos_2011, 2011)
cursos_2024_uf <- ler_cursos_uf(arq_cursos_2024, 2024)

# =========================================================
# 9. BASE FINAL POR UF
# =========================================================

base_final <- cursos_2011_uf |>
  full_join(cursos_2024_uf, by = "uf") |>
  left_join(pop_18_25_uf, by = "uf") |>
  left_join(pop_racial_uf, by = "uf") |>
  mutate(
    regiao = definir_regiao(uf)
  ) |>
  filter(uf %in% ufs_validas) |>
  distinct(uf, .keep_all = TRUE) |>
  arrange(uf)

if (nrow(base_final) != 27) {
  stop("A base final não tem 27 UFs. Verifique os arquivos de entrada.")
}

# =========================================================
# 10. INDICADORES DE ACESSO
# =========================================================
# Acesso relativo = ingressantes / população de 18 a 25 anos * 10.000

base_final <- base_final |>
  mutate(
    acesso_jovem_2011 = div_segura(qt_ing_2011, pop_18_25_ref2011) * 10000,
    acesso_jovem_2024 = div_segura(qt_ing_2024, pop_18_25_ref2024) * 10000,
    variacao_acesso_jovem = acesso_jovem_2024 - acesso_jovem_2011,

    acesso_brancos_jovens_2011 =
      div_segura(qt_ing_branca_2011, pop_branca_18_25_ref2011) * 10000,
    acesso_pretos_pardos_jovens_2011 =
      div_segura(qt_ing_pretos_pardos_2011, pop_preta_parda_18_25_ref2011) * 10000,

    acesso_brancos_jovens_2024 =
      div_segura(qt_ing_branca_2024, pop_branca_18_25_ref2024) * 10000,
    acesso_pretos_pardos_jovens_2024 =
      div_segura(qt_ing_pretos_pardos_2024, pop_preta_parda_18_25_ref2024) * 10000,

    diferencial_racial_acesso_2011 =
      acesso_pretos_pardos_jovens_2011 - acesso_brancos_jovens_2011,
    diferencial_racial_acesso_2024 =
      acesso_pretos_pardos_jovens_2024 - acesso_brancos_jovens_2024
  )

# =========================================================
# 11. PROXY DE CONCLUSÃO
# =========================================================
# Proxy de conclusão = concluintes / ingressantes
base_final <- base_final |>
  mutate(
    proxy_conclusao_2011 = div_segura(qt_conc_2011, qt_ing_2011),
    proxy_conclusao_2024 = div_segura(qt_conc_2024, qt_ing_2024),
    variacao_proxy_conclusao = proxy_conclusao_2024 - proxy_conclusao_2011,

    proxy_conclusao_brancos_2011 =
      div_segura(qt_conc_branca_2011, qt_ing_branca_2011),
    proxy_conclusao_pretos_pardos_2011 =
      div_segura(qt_conc_pretos_pardos_2011, qt_ing_pretos_pardos_2011),

    proxy_conclusao_brancos_2024 =
      div_segura(qt_conc_branca_2024, qt_ing_branca_2024),
    proxy_conclusao_pretos_pardos_2024 =
      div_segura(qt_conc_pretos_pardos_2024, qt_ing_pretos_pardos_2024),

    diferencial_racial_conclusao_2011 =
      proxy_conclusao_pretos_pardos_2011 - proxy_conclusao_brancos_2011,
    diferencial_racial_conclusao_2024 =
      proxy_conclusao_pretos_pardos_2024 - proxy_conclusao_brancos_2024
  )

# =========================================================
# 12. TABELAS DESCRITIVAS
# =========================================================

dicionario_indicadores <- tribble(
  ~indicador, ~formula, ~observacao,
  "Acesso relativo", "QT_ING / população de 18 a 25 anos * 10.000", "Ingressantes por 10 mil jovens.",
  "Acesso racial", "QT_ING do grupo racial / população jovem do grupo * 10.000", "Comparação proporcional entre brancos e pretos+pardos.",
  "Proxy de conclusão", "QT_CONC / QT_ING", "Aproximação agregada; não acompanha coorte.",
  "Proxy racial de conclusão", "QT_CONC do grupo / QT_ING do grupo", "Calculada separadamente para brancos e pretos+pardos.",
  "Variação da proxy", "proxy_2024 - proxy_2011", "Diferença temporal simples.",
  "Diferencial racial da conclusão", "proxy pretos+pardos - proxy brancos", "Valor positivo favorece pretos+pardos; negativo favorece brancos."
)

tabela_uf <- base_final |>
  transmute(
    uf,
    regiao,

    qt_ing_2011,
    qt_ing_2024,
    qt_conc_2011,
    qt_conc_2024,

    pop_18_25_ref2011,
    pop_18_25_ref2024,

    acesso_jovem_2011,
    acesso_jovem_2024,
    variacao_acesso_jovem,

    acesso_brancos_jovens_2011,
    acesso_pretos_pardos_jovens_2011,
    diferencial_racial_acesso_2011,

    acesso_brancos_jovens_2024,
    acesso_pretos_pardos_jovens_2024,
    diferencial_racial_acesso_2024,

    proxy_conclusao_2011,
    proxy_conclusao_2024,
    variacao_proxy_conclusao,

    proxy_conclusao_brancos_2011,
    proxy_conclusao_pretos_pardos_2011,
    diferencial_racial_conclusao_2011,

    proxy_conclusao_brancos_2024,
    proxy_conclusao_pretos_pardos_2024,
    diferencial_racial_conclusao_2024,

    prop_preta_parda_18_25_ref2024
  )

resumo_regional <- base_final |>
  group_by(regiao) |>
  summarise(
    n_ufs = n(),
    acesso_2011 = media_segura(acesso_jovem_2011),
    acesso_2024 = media_segura(acesso_jovem_2024),
    variacao_acesso = media_segura(variacao_acesso_jovem),

    proxy_2011 = media_segura(proxy_conclusao_2011),
    proxy_2024 = media_segura(proxy_conclusao_2024),
    variacao_proxy = media_segura(variacao_proxy_conclusao),

    diferencial_racial_conclusao_2011 = media_segura(diferencial_racial_conclusao_2011),
    diferencial_racial_conclusao_2024 = media_segura(diferencial_racial_conclusao_2024),
    .groups = "drop"
  )

ranking_variacao_proxy <- base_final |>
  arrange(desc(variacao_proxy_conclusao)) |>
  select(
    uf, regiao,
    proxy_conclusao_2011,
    proxy_conclusao_2024,
    variacao_proxy_conclusao
  )

ranking_diferencial_racial_2024 <- base_final |>
  arrange(desc(diferencial_racial_conclusao_2024)) |>
  select(
    uf, regiao,
    proxy_conclusao_brancos_2024,
    proxy_conclusao_pretos_pardos_2024,
    diferencial_racial_conclusao_2024
  )

# =========================================================
# 13. MODELOS DE REGRESSÃO LINEAR
# =========================================================
# Modelos exploratórios, sem interpretação causal.

base_modelo <- base_final |>
  mutate(
    log_pop_18_25_2024 = log(pop_18_25_ref2024),
    prop_pp_18_25_2024 = prop_preta_parda_18_25_ref2024
  )

ajustar_modelo <- function(nome_modelo, formula_modelo, dados) {

  dados_mod <- dados |>
    select(uf, regiao, all_of(all.vars(formula_modelo))) |>
    filter(if_all(all_of(all.vars(formula_modelo)), ~ !is.na(.x) & is.finite(.x)))

  mod <- lm(formula_modelo, data = dados_mod)
  sm <- summary(mod)
  fstat <- sm$fstatistic

  p_global <- pf(fstat[1], fstat[2], fstat[3], lower.tail = FALSE)

  resumo <- tibble(
    modelo = nome_modelo,
    n = nobs(mod),
    r2 = sm$r.squared,
    r2_ajustado = sm$adj.r.squared,
    p_global = as.numeric(p_global)
  )

  coeficientes <- broom::tidy(mod) |>
    mutate(modelo = nome_modelo) |>
    select(
      modelo,
      termo = term,
      estimativa = estimate,
      erro_padrao = std.error,
      estatistica_t = statistic,
      p_valor = p.value
    )

  residuos <- dados_mod |>
    mutate(
      modelo = nome_modelo,
      ajustado = fitted(mod),
      residuo = resid(mod)
    ) |>
    select(modelo, uf, regiao, ajustado, residuo)

  list(
    modelo = mod,
    resumo = resumo,
    coeficientes = coeficientes,
    residuos = residuos
  )
}

m1 <- ajustar_modelo(
  "Acesso relativo 2024",
  acesso_jovem_2024 ~ log_pop_18_25_2024 + prop_pp_18_25_2024,
  base_modelo
)

m2 <- ajustar_modelo(
  "Proxy de conclusão 2024",
  proxy_conclusao_2024 ~ log_pop_18_25_2024 + prop_pp_18_25_2024,
  base_modelo
)

m3 <- ajustar_modelo(
  "Diferencial racial da conclusão 2024",
  diferencial_racial_conclusao_2024 ~ log_pop_18_25_2024 + prop_pp_18_25_2024,
  base_modelo
)

m4 <- ajustar_modelo(
  "Variação da proxy de conclusão 2011-2024",
  variacao_proxy_conclusao ~ log_pop_18_25_2024 + prop_pp_18_25_2024,
  base_modelo
)

tabela_modelos <- bind_rows(
  m1$resumo,
  m2$resumo,
  m3$resumo,
  m4$resumo
) |>
  mutate(p_global_formatado = formata_p(p_global))

tabela_coeficientes <- bind_rows(
  m1$coeficientes,
  m2$coeficientes,
  m3$coeficientes,
  m4$coeficientes
) |>
  mutate(p_valor_formatado = formata_p(p_valor))

tabela_residuos <- bind_rows(
  m1$residuos,
  m2$residuos,
  m3$residuos,
  m4$residuos
)

residuos_diferencial_racial_2024 <- tabela_residuos |>
  filter(modelo == "Diferencial racial da conclusão 2024") |>
  arrange(desc(residuo))

# =========================================================
# 14. MAPAS
# =========================================================

brasil_uf <- geobr::read_state(year = 2020, showProgress = FALSE) |>
  sf::st_make_valid() |>
  rename(uf = abbrev_state) |>
  left_join(base_final, by = "uf")

salvar_mapa <- function(dados, variavel, titulo, legenda, nome_arquivo) {

  p <- ggplot(dados) +
    geom_sf(aes(fill = .data[[variavel]]), color = "white", linewidth = 0.2) +
    scale_fill_viridis_c(
      option = "C",
      labels = label_number(decimal.mark = ",", big.mark = "."),
      na.value = "grey90"
    ) +
    labs(
      title = titulo,
      fill = legenda
    ) +
    theme_minimal(base_size = 11) +
    theme(
      axis.text = element_blank(),
      axis.title = element_blank(),
      panel.grid = element_blank(),
      plot.title = element_text(face = "bold")
    )

  caminho <- file.path(dir_saida, nome_arquivo)
  ggsave(caminho, p, width = 8, height = 7, dpi = 300)
  caminho
}

mapa_acesso_2024 <- salvar_mapa(
  brasil_uf,
  "acesso_jovem_2024",
  "Ingressantes por 10 mil jovens de 18 a 25 anos, 2024",
  "Acesso",
  "mapa_acesso_jovem_2024.png"
)

mapa_proxy_2024 <- salvar_mapa(
  brasil_uf,
  "proxy_conclusao_2024",
  "Proxy de conclusão no ensino superior, 2024",
  "Proxy",
  "mapa_proxy_conclusao_2024.png"
)

mapa_variacao_proxy <- salvar_mapa(
  brasil_uf,
  "variacao_proxy_conclusao",
  "Variação da proxy de conclusão, 2011-2024",
  "Variação",
  "mapa_variacao_proxy_conclusao_2011_2024.png"
)

mapa_dif_racial_2024 <- salvar_mapa(
  brasil_uf,
  "diferencial_racial_conclusao_2024",
  "Diferencial racial da proxy de conclusão, 2024",
  "Dif. racial",
  "mapa_diferencial_racial_conclusao_2024.png"
)

# =========================================================
# 15. GRÁFICOS DESCRITIVOS
# =========================================================

salvar_grafico <- function(plot, nome_arquivo, largura = 9, altura = 6) {
  caminho <- file.path(dir_saida, nome_arquivo)
  ggsave(caminho, plot, width = largura, height = altura, dpi = 300)
  caminho
}

grafico_acesso_2024 <- ggplot(
  base_final,
  aes(x = reorder(uf, acesso_jovem_2024), y = acesso_jovem_2024)
) +
  geom_col(fill = "gray35") +
  coord_flip() +
  labs(
    title = "Acesso relativo ao ensino superior, 2024",
    subtitle = "Ingressantes por 10 mil jovens de 18 a 25 anos",
    x = "UF",
    y = "Ingressantes por 10 mil jovens"
  ) +
  theme_minimal()

grafico_variacao_proxy <- ggplot(
  base_final,
  aes(x = reorder(uf, variacao_proxy_conclusao), y = variacao_proxy_conclusao)
) +
  geom_col(fill = "gray35") +
  coord_flip() +
  scale_y_continuous(labels = percent_format(decimal.mark = ",")) +
  labs(
    title = "Variação da proxy de conclusão, 2011-2024",
    subtitle = "Proxy 2024 - Proxy 2011",
    x = "UF",
    y = "Variação"
  ) +
  theme_minimal()

grafico_dif_racial_2024 <- ggplot(
  base_final,
  aes(x = reorder(uf, diferencial_racial_conclusao_2024),
      y = diferencial_racial_conclusao_2024)
) +
  geom_col(fill = "gray35") +
  coord_flip() +
  scale_y_continuous(labels = percent_format(decimal.mark = ",")) +
  labs(
    title = "Diferencial racial da proxy de conclusão, 2024",
    subtitle = "Pretos+pardos menos brancos",
    x = "UF",
    y = "Diferencial"
  ) +
  theme_minimal()

grafico_residuos <- ggplot(
  residuos_diferencial_racial_2024,
  aes(x = reorder(uf, residuo), y = residuo)
) +
  geom_col(fill = "gray35") +
  coord_flip() +
  labs(
    title = "Resíduos do modelo de diferencial racial da conclusão, 2024",
    subtitle = "Resíduo = observado - ajustado",
    x = "UF",
    y = "Resíduo"
  ) +
  theme_minimal()

arq_grafico_acesso_2024 <- salvar_grafico(
  grafico_acesso_2024,
  "grafico_acesso_relativo_2024.png"
)

arq_grafico_variacao_proxy <- salvar_grafico(
  grafico_variacao_proxy,
  "grafico_variacao_proxy_conclusao_2011_2024.png"
)

arq_grafico_dif_racial_2024 <- salvar_grafico(
  grafico_dif_racial_2024,
  "grafico_diferencial_racial_conclusao_2024.png"
)

arq_grafico_residuos <- salvar_grafico(
  grafico_residuos,
  "grafico_residuos_diferencial_racial_2024.png"
)

# =========================================================
# 16. EXPORTAR PLANILHAS
# =========================================================

saida_excel <- file.path(dir_saida, "resultados_reproducao.xlsx")
saida_csv <- file.path(dir_saida, "base_final_indicadores_uf.csv")

writexl::write_xlsx(
  list(
    dicionario_indicadores = dicionario_indicadores,
    base_final_uf = base_final,
    tabela_uf = tabela_uf,
    resumo_regional = resumo_regional,
    ranking_variacao_proxy = ranking_variacao_proxy,
    ranking_diferencial_racial_2024 = ranking_diferencial_racial_2024,
    modelos_resumo_p_valores = tabela_modelos,
    modelos_coeficientes_p_valores = tabela_coeficientes,
    residuos_modelos = tabela_residuos,
    residuos_dif_racial_2024 = residuos_diferencial_racial_2024
  ),
  saida_excel
)

readr::write_csv2(base_final, saida_csv)

# =========================================================
# 17. SAÍDA NO CONSOLE
# =========================================================

cat("\n=========================================================\n")
cat("REPRODUÇÃO CONCLUÍDA\n")
cat("=========================================================\n")
cat("Base final:", nrow(base_final), "UFs\n")
cat("Pasta de saída:\n", dir_saida, "\n\n")

cat("Arquivos gerados:\n")
cat("- Planilha Excel:", saida_excel, "\n")
cat("- Base CSV:", saida_csv, "\n")
cat("- Mapa acesso 2024:", mapa_acesso_2024, "\n")
cat("- Mapa proxy conclusão 2024:", mapa_proxy_2024, "\n")
cat("- Mapa variação proxy 2011-2024:", mapa_variacao_proxy, "\n")
cat("- Mapa diferencial racial 2024:", mapa_dif_racial_2024, "\n\n")

cat("Resumo dos modelos:\n")
print(tabela_modelos)

cat("\nCoeficientes dos modelos:\n")
print(tabela_coeficientes)

cat("\n=========================================================\n")

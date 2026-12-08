# Ponto de entrada no R/RStudio. A ETL vive em um único motor para evitar divergências.
args <- commandArgs(trailingOnly = TRUE)
python <- Sys.getenv("PYTHON_BIN", unset = "python")
# Execute a partir da raiz do projeto (abrir o .Rproj faz isso no RStudio).
if (!file.exists("src/analysis.py")) stop("Abra o projeto e execute na sua raiz.")
status <- system2(python, c("-m", "src.analysis", vapply(args, shQuote, character(1))))
if (status != 0) stop("A análise falhou. Revise as mensagens anteriores.")
source("R/validar_indicadores.R")

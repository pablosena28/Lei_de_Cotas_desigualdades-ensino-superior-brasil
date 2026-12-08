# Conferência independente das fórmulas em R base; não requer pacote adicional.
b <- read.csv("data/processed/indicadores_uf.csv", stringsAsFactors = FALSE)
stopifnot(nrow(b) == 54L, !anyDuplicated(b[c("uf", "ano")]))
igual <- function(a, z) isTRUE(all.equal(a, z, tolerance = 1e-8))
stopifnot(igual(b$conclusao_agregada_pct, 100 * b$concluintes / b$ingressantes))
stopifnot(igual(b$acesso_relativo, 1e4 * b$ingressantes / b$pop_18_25))
stopifnot(igual(b$diferencial_racial_conclusao_pp,
               100 * b$concluintes_pp / b$ingressantes_pp -
               100 * b$concluintes_brancos / b$ingressantes_brancos))
rr <- subset(b, uf == "RR" & ano == 2011)
stopifnot(rr$ingressantes_brancos == 681, rr$concluintes_brancos == 1139,
          rr$conclusao_agregada_brancos_pct > 100)
message("Fórmulas, chaves e caso RR/2011 conferidos em R base.")

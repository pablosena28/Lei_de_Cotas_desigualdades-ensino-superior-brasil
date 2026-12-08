# Validação executada

Em 8/12/2026, o pipeline foi executado com os seis arquivos brutos auditados, gerando 54 observações UF/ano no escopo histórico e 54 na alternativa graduação. A execução usando a base curada também passou, sem precisar dos arquivos grandes.

**18 testes automatizados locais passaram** com `python -m unittest discover -s tests -v`:

- divisores inválidos e dados ausentes;
- preservação de valores acima de 100%;
- separação dos blocos SIDRA em pessoas e percentuais;
- interrupção quando falta uma idade/UF;
- recusa de arquivos ambíguos;
- categorias administrativas públicas/privadas/especial;
- 27 UFs por ano e 54 chaves únicas;
- igualdade das fórmulas em toda a base;
- contagens RR/2011 e seu indicador racial;
- distinção de concluintes/ingressantes e concluintes/matriculados;
- médias regionais diferentes de razão nacional;
- ausência não ignorada em médias;
- fechamento institucional por categoria;
- população inteira e grupos dentro do total;
- valores numéricos finitos;
- ausência estrutural preservada na tabela de cobertura, sem zero fabricado;
- direção das variações regionais;
- graduação separada do escopo histórico.

Os seis arquivos foram conferidos por tamanho e SHA-256. As figuras derivadas foram renderizadas e inspecionadas. Não foram inferidos efeitos causais nem “corrigidos” outliers por truncamento.

## Limites da verificação

R não está disponível localmente; o arquivo `R/validar_indicadores.R` é uma conferência complementar preparada, não uma execução local alegada. O workflow em GitHub Actions fará essa etapa quando for publicado e executado. Isso não antecipa aprovação de CI.

As cópias históricas do TCC acadêmicos não foram reescritas, nem tiveram todas as páginas diagramadas novamente: sua errata está no relatório. O estado `.RDataTmp` não foi recuperado pelo leitor disponível. Não há verificação de uma versão futura dos portais oficiais.

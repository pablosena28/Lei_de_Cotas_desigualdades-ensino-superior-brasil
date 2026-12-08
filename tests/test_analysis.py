"""Valida contratos científicos e regressões observadas na auditoria."""

import csv
import tempfile
import unittest
from pathlib import Path
import numpy as np
import pandas as pd
from src.analysis import (
    UFS,
    UF_ROWS,
    indicators,
    safe_ratio,
    read_population,
    read_institutions,
    summaries,
    unique_file,
)

ROOT = Path(__file__).resolve().parents[1]


class FormulaTests(unittest.TestCase):
    def test_denominador_invalido(self):
        result = safe_ratio([4, 4, 4, np.nan], [2, 0, -1, 1])
        self.assertEqual(result[0], 2)
        self.assertTrue(np.isnan(result[1:]).all())

    def test_maior_que_cem_nao_e_truncado(self):
        self.assertAlmostEqual(float(safe_ratio(1139, 681)) * 100, 167.25403817914832)

    def test_sidra_nao_soma_bloco_percentual(self):
        source = ROOT / "tests/fixtures/tabela9606_amostra.csv"
        pop = read_population(source)
        self.assertEqual(len(pop), 54)
        self.assertTrue((pop.pop_18_25 == 8000).all())

    def test_falha_em_populacao_incompleta(self):
        source = ROOT / "tests/fixtures/tabela9606_amostra.csv"
        with source.open() as fp:
            rows = list(csv.reader(fp, delimiter=";"))
        rows.pop(6)
        with tempfile.TemporaryDirectory() as td:
            p = Path(td) / "tabela9606.csv"
            with p.open("w") as f:
                csv.writer(f, delimiter=";").writerows(rows)
            with self.assertRaisesRegex(ValueError, "Faltam UFs"):
                read_population(p)

    def test_nao_escolhe_arquivo_pela_data(self):
        with tempfile.TemporaryDirectory() as td:
            for n in ["base1.csv", "base2.csv"]:
                (Path(td) / n).touch()
            with self.assertRaisesRegex(ValueError, "encontrados 2"):
                unique_file(td, "base*.csv")

    def test_classificacao_ies_2011_e_especial(self):
        with tempfile.TemporaryDirectory() as td:
            path = Path(td) / "ies.csv"
            pd.DataFrame(
                {
                    "CO_IES": range(6),
                    "SG_UF_IES": ["AC"] * 6,
                    "TP_CATEGORIA_ADMINISTRATIVA": [1, 2, 3, 4, 5, 7],
                    "TP_ORGANIZACAO_ACADEMICA": [1] * 6,
                }
            ).to_csv(path, sep=";", index=False)
            r = read_institutions(path, 2011).iloc[0]
            self.assertEqual((r.n_publicas, r.n_privadas, r.n_especiais), (3, 2, 1))


class SnapshotTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.b = pd.read_csv(ROOT / "data/processed/indicadores_uf.csv")
        cls.ies = pd.read_csv(ROOT / "data/processed/instituicoes_por_uf_sede.csv")

    def test_cobertura_e_unicidade(self):
        self.assertEqual(len(self.b), 54)
        self.assertFalse(self.b.duplicated(["uf", "ano"]).any())
        for _, g in self.b.groupby("ano"):
            self.assertEqual(set(g.uf), UFS)

    def test_formula_na_base_toda(self):
        calc = indicators(self.b)
        for col in [
            "acesso_relativo",
            "conclusao_agregada_pct",
            "conclusao_agregada_brancos_pct",
            "conclusao_agregada_pp_pct",
            "diferencial_racial_conclusao_pp",
        ]:
            np.testing.assert_allclose(self.b[col], calc[col], rtol=1e-9, atol=1e-8)

    def test_rr_contagens_e_fluxos(self):
        r = self.b[(self.b.uf == "RR") & (self.b.ano == 2011)].iloc[0]
        self.assertEqual((r.concluintes_brancos, r.ingressantes_brancos), (1139, 681))
        self.assertGreater(r.conclusao_agregada_brancos_pct, 100)
        self.assertAlmostEqual(r.diferencial_racial_conclusao_pp, -131.973664, places=5)

    def test_nao_confunde_concluintes_com_matriculados(self):
        r = self.b[(self.b.uf == "AC") & (self.b.ano == 2011)].iloc[0]
        self.assertAlmostEqual(r.conclusao_agregada_pct, 6489 / 8505 * 100)
        self.assertNotAlmostEqual(r.conclusao_agregada_pct, 6489 / 29919 * 100)

    def test_medias_nao_sao_taxas_nacionais(self):
        reg, nat = summaries(self.b)
        simple = self.b[self.b.ano == 2024].acesso_relativo.mean()
        national = nat.loc[nat.ano == 2024, "acesso_relativo"].iloc[0]
        self.assertNotAlmostEqual(simple, national, places=1)
        ne = reg[(reg.ano == 2024) & (reg.regiao == "Nordeste")].iloc[0]
        self.assertEqual(ne.n_ufs, 9)

    def test_medias_nao_ignoram_ausentes(self):
        b = self.b.copy()
        b.loc[0, "acesso_relativo"] = np.nan
        with self.assertRaisesRegex(ValueError, "Indicador ausente"):
            summaries(b)

    def test_ies_fecham_por_categoria(self):
        i = self.ies
        self.assertTrue((i.n_publicas + i.n_privadas + i.n_especiais == i.n_ies).all())
        r = i[i.ano == 2011].sum(numeric_only=True)
        self.assertEqual((r.n_publicas, r.n_privadas, r.n_ies), (284, 2081, 2365))

    def test_populacoes_sao_contagens(self):
        self.assertTrue((self.b.pop_18_25 % 1 == 0).all())
        self.assertTrue(
            (self.b.pop_brancos_18_25 + self.b.pop_pp_18_25 <= self.b.pop_18_25).all()
        )

    def test_valores_finitos(self):
        self.assertTrue(np.isfinite(self.b.select_dtypes("number")).all().all())

    def test_variacoes_regionais_produtos(self):
        r = self.b.groupby(["regiao", "ano"]).conclusao_agregada_pct.mean().unstack()
        delta = r[2024] - r[2011]
        self.assertTrue((delta < 0).all())
        self.assertAlmostEqual(delta["Norte"], -25.5, places=1)

    def test_cobertura_preserva_ausencia_estrutural(self):
        q = pd.read_csv(ROOT / "data/processed/cobertura_registros.csv")
        r = q[(q.ano == 2011) & (q.dimensao == 3)].iloc[0]
        self.assertTrue(pd.isna(r.ingressantes))
        self.assertEqual(r.ausentes_ingressantes, r.linhas)

    def test_bases_graduacao_separadas(self):
        g = pd.read_csv(ROOT / "data/processed/indicadores_uf_graduacao.csv")
        self.assertEqual(len(g), 54)
        self.assertEqual(set(g.escopo), {"graduacao"})
        self.assertLess(
            g[g.ano == 2011].ingressantes.sum(),
            self.b[self.b.ano == 2011].ingressantes.sum(),
        )


if __name__ == "__main__":
    unittest.main()

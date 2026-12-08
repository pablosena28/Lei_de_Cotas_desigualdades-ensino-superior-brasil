"""ETL e indicadores descritivos. Não estima efeitos causais nem taxas de coorte."""

from __future__ import annotations
import argparse, csv, hashlib, json, re, unicodedata
from pathlib import Path
import numpy as np
import pandas as pd

UF_ROWS = [
    ("RO", "Rondônia", "Norte"),
    ("AC", "Acre", "Norte"),
    ("AM", "Amazonas", "Norte"),
    ("RR", "Roraima", "Norte"),
    ("PA", "Pará", "Norte"),
    ("AP", "Amapá", "Norte"),
    ("TO", "Tocantins", "Norte"),
    ("MA", "Maranhão", "Nordeste"),
    ("PI", "Piauí", "Nordeste"),
    ("CE", "Ceará", "Nordeste"),
    ("RN", "Rio Grande do Norte", "Nordeste"),
    ("PB", "Paraíba", "Nordeste"),
    ("PE", "Pernambuco", "Nordeste"),
    ("AL", "Alagoas", "Nordeste"),
    ("SE", "Sergipe", "Nordeste"),
    ("BA", "Bahia", "Nordeste"),
    ("MG", "Minas Gerais", "Sudeste"),
    ("ES", "Espírito Santo", "Sudeste"),
    ("RJ", "Rio de Janeiro", "Sudeste"),
    ("SP", "São Paulo", "Sudeste"),
    ("PR", "Paraná", "Sul"),
    ("SC", "Santa Catarina", "Sul"),
    ("RS", "Rio Grande do Sul", "Sul"),
    ("MS", "Mato Grosso do Sul", "Centro-Oeste"),
    ("MT", "Mato Grosso", "Centro-Oeste"),
    ("GO", "Goiás", "Centro-Oeste"),
    ("DF", "Distrito Federal", "Centro-Oeste"),
]
UFS = {r[0] for r in UF_ROWS}
COUNTS = ["QT_ING", "QT_MAT", "QT_CONC"] + [
    f"QT_{flow}_{race}"
    for flow in ["ING", "CONC"]
    for race in ["BRANCA", "PRETA", "PARDA", "CORND"]
]
RENAME = {"QT_ING": "ingressantes", "QT_MAT": "matriculados", "QT_CONC": "concluintes"}
for flow, name in [("ING", "ingressantes"), ("CONC", "concluintes")]:
    for race, lab in [
        ("BRANCA", "brancos"),
        ("PRETA", "pretos"),
        ("PARDA", "pardos"),
        ("CORND", "cor_nao_declarada"),
    ]:
        RENAME[f"QT_{flow}_{race}"] = f"{name}_{lab}"


def normalized(s):
    return "".join(
        c
        for c in unicodedata.normalize("NFD", str(s).strip().upper())
        if unicodedata.category(c) != "Mn"
    )


def safe_ratio(num, den):
    """Denominador nulo/negativo ou dado ausente produz NaN, nunca zero/Inf."""
    a, b = np.broadcast_arrays(
        np.asarray(num, dtype=float), np.asarray(den, dtype=float)
    )
    return np.divide(
        a,
        b,
        out=np.full(a.shape, np.nan),
        where=np.isfinite(a) & np.isfinite(b) & (b > 0),
    )


def sidra_number(v):
    s = str(v).strip()
    if s == "-":
        return 0.0  # SIDRA: zero absoluto, diferente de ausência.
    if s in {"", "NA", "NaN", "X", "..", "..."}:
        return np.nan
    return float(s.replace(".", "").replace(",", "."))


def unique_file(folder, pattern):
    files = sorted(p for p in Path(folder).glob(pattern) if p.is_file())
    if len(files) != 1:
        raise ValueError(
            f"Esperado um arquivo para {pattern}; encontrados {len(files)}. Informe uma pasta sem cópias ambíguas."
        )
    return files[0]


def read_population(path):
    with open(path, encoding="utf-8-sig") as fp:
        rows = list(csv.reader(fp, delimiter=";"))
    # Verificar eixos exportados, não depender exclusivamente de números de linhas.
    if "9606" not in rows[0][0]:
        raise ValueError("A população por idade deve vir da tabela SIDRA 9606.")
    if (
        rows[4][2:14:3] != ["Total", "Branca", "Preta", "Parda"]
        or rows[3][2] != "2010"
        or rows[3][14] != "2022"
    ):
        raise ValueError(
            "Eixos ano/cor da tabela 9606 divergentes do contrato documentado."
        )
    if rows[5][2:5] != ["Total", "Homens", "Mulheres"]:
        raise ValueError("Eixo sexo divergente.")
    names = {normalized(name): uf for uf, name, _ in UF_ROWS}
    values = []
    seen = set()
    for row in rows[6:]:
        if row and row[0].startswith("Fonte:"):
            break  # Não incorporar o segundo bloco, em percentuais.
        if len(row) != 26 or row[0] not in {name for _, name, _ in UF_ROWS}:
            continue
        match = re.fullmatch(r"(\d+) anos", row[1])
        if not match or not 18 <= int(match[1]) <= 25:
            continue
        uf = names[normalized(row[0])]
        age = int(match[1])
        if (uf, age) in seen:
            raise ValueError(f"População duplicada: {uf}/{age}")
        seen.add((uf, age))
        for year, offset, pop_year in [(2011, 2, 2010), (2024, 14, 2022)]:
            nums = [sidra_number(row[offset + j]) for j in [0, 3, 6, 9]]
            if any(not np.isfinite(n) for n in nums):
                raise ValueError(f"População ausente em {uf}/{age}/{pop_year}")
            values.append(
                dict(
                    uf=uf,
                    ano=year,
                    ano_populacao=pop_year,
                    pop_18_25=nums[0],
                    pop_brancos_18_25=nums[1],
                    pop_pretos_18_25=nums[2],
                    pop_pardos_18_25=nums[3],
                )
            )
    if seen != {(uf, age) for uf in UFS for age in range(18, 26)}:
        raise ValueError("Faltam UFs ou idades simples de 18 a 25 anos.")
    p = (
        pd.DataFrame(values)
        .groupby(["uf", "ano", "ano_populacao"], as_index=False)
        .sum(numeric_only=True)
    )
    p["pop_pp_18_25"] = p.pop_pretos_18_25 + p.pop_pardos_18_25
    if (p.pop_18_25 <= 0).any() or (
        p.pop_brancos_18_25 + p.pop_pp_18_25 > p.pop_18_25
    ).any():
        raise ValueError("População inválida.")
    return p


def read_courses(path, year):
    cols = [
        "NU_ANO_CENSO",
        "SG_UF",
        "CO_CURSO",
        "CO_MUNICIPIO",
        "TP_DIMENSAO",
        "TP_MODALIDADE_ENSINO",
        "TP_NIVEL_ACADEMICO",
    ] + COUNTS
    d = pd.read_csv(path, sep=";", encoding="latin1", usecols=cols, low_memory=False)
    if set(d.NU_ANO_CENSO.dropna().astype(int)) != {year}:
        raise ValueError("Ano do arquivo de cursos divergente.")
    if d.duplicated(["CO_CURSO", "CO_MUNICIPIO", "TP_DIMENSAO"]).any():
        raise ValueError(
            "Chave de curso/município/dimensão duplicada. Não remover automaticamente."
        )
    valid = d.SG_UF.isin(UFS) & d.TP_DIMENSAO.isin([1, 2])
    if (d.loc[~d.TP_DIMENSAO.isin([1, 2]), "SG_UF"].isin(UFS)).any():
        raise ValueError("Nova dimensão com UF: revisar contrato.")
    if d.loc[valid, COUNTS].isna().any().any():
        raise ValueError(
            "Contagem ausente em registro territorial válido; soma parcial proibida."
        )
    if (d.loc[valid, COUNTS] < 0).any().any():
        raise ValueError("Contagem negativa.")
    quality = []
    for (dim, mod, hasuf), g in d.assign(uf_valida=d.SG_UF.isin(UFS)).groupby(
        ["TP_DIMENSAO", "TP_MODALIDADE_ENSINO", "uf_valida"], dropna=False
    ):
        quality.append(
            dict(
                ano=year,
                dimensao=int(dim),
                modalidade=int(mod),
                uf_valida=bool(hasuf),
                linhas=len(g),
                ingressantes=float(g.QT_ING.sum(min_count=1)),
                ausentes_ingressantes=int(g.QT_ING.isna().sum()),
                concluintes=float(g.QT_CONC.sum(min_count=1)),
                ausentes_concluintes=int(g.QT_CONC.isna().sum()),
            )
        )
    frames = {}
    for scope in ["superior", "graduacao"]:
        sel = valid & (
            d.TP_NIVEL_ACADEMICO.eq(1)
            if scope == "graduacao"
            else d.TP_NIVEL_ACADEMICO.isin([1, 2])
        )
        f = (
            d.loc[sel]
            .groupby("SG_UF")[COUNTS]
            .sum(min_count=1)
            .rename(columns=RENAME)
            .rename_axis("uf")
            .reset_index()
        )
        if set(f.uf) != UFS:
            raise ValueError("Cursos não cobrem as 27 UFs.")
        f["ano"] = year
        f["escopo"] = scope
        for flow in ["ingressantes", "concluintes"]:
            f[f"{flow}_pp"] = f[f"{flow}_pretos"] + f[f"{flow}_pardos"]
        frames[scope] = f
    return frames, quality


def read_institutions(path, year):
    d = pd.read_csv(
        path,
        sep=";",
        encoding="latin1",
        usecols=[
            "CO_IES",
            "SG_UF_IES",
            "TP_CATEGORIA_ADMINISTRATIVA",
            "TP_ORGANIZACAO_ACADEMICA",
        ],
    )
    if d.CO_IES.duplicated().any():
        raise ValueError("IES duplicada.")
    if not set(d.TP_CATEGORIA_ADMINISTRATIVA).issubset({1, 2, 3, 4, 5, 7}):
        raise ValueError("Categoria administrativa não reconhecida.")
    d = d.assign(
        publica=d.TP_CATEGORIA_ADMINISTRATIVA.isin([1, 2, 3]).astype(int),
        privada=d.TP_CATEGORIA_ADMINISTRATIVA.isin([4, 5]).astype(int),
        especial=d.TP_CATEGORIA_ADMINISTRATIVA.eq(7).astype(int),
        universidade=d.TP_ORGANIZACAO_ACADEMICA.eq(1).astype(int),
    )
    f = (
        d.groupby("SG_UF_IES")
        .agg(
            n_ies=("CO_IES", "size"),
            n_publicas=("publica", "sum"),
            n_privadas=("privada", "sum"),
            n_especiais=("especial", "sum"),
            n_universidades=("universidade", "sum"),
        )
        .rename_axis("uf")
        .reset_index()
    )
    f["ano"] = year
    assert (f.n_publicas + f.n_privadas + f.n_especiais == f.n_ies).all()
    return f


def indicators(base):
    b = base.copy()
    for suffix, pop in [
        ("", "pop_18_25"),
        ("_brancos", "pop_brancos_18_25"),
        ("_pp", "pop_pp_18_25"),
    ]:
        b[f"acesso_relativo{suffix}"] = (
            safe_ratio(b["ingressantes" + suffix], b[pop]) * 10000
        )
        b[f"conclusao_agregada{suffix}_pct"] = (
            safe_ratio(b["concluintes" + suffix], b["ingressantes" + suffix]) * 100
        )
    b["diferencial_racial_conclusao_pp"] = (
        b.conclusao_agregada_pp_pct - b.conclusao_agregada_brancos_pct
    )
    b["ingressantes_cor_nao_declarada_pct"] = (
        safe_ratio(b.ingressantes_cor_nao_declarada, b.ingressantes) * 100
    )
    b["concluintes_cor_nao_declarada_pct"] = (
        safe_ratio(b.concluintes_cor_nao_declarada, b.concluintes) * 100
    )
    return b


MEASURES = [
    "acesso_relativo",
    "conclusao_agregada_pct",
    "diferencial_racial_conclusao_pp",
]


def summaries(b):
    reg = b.groupby(["ano", "regiao"], as_index=False).agg(
        n_ufs=("uf", "size"), **{c: (c, "mean") for c in MEASURES}
    )
    # Os dados de todas as UFs precisam estar presentes: nenhuma média silenciosa por subconjunto.
    if b[MEASURES].isna().any().any():
        raise ValueError(
            "Indicador ausente; média regional por subconjunto não autorizada."
        )
    totals = b.groupby(["ano", "ano_populacao"], as_index=False).sum(numeric_only=True)
    nat = indicators(totals)[["ano", "ano_populacao"] + MEASURES]
    nat["abrangencia"] = "soma das UFs identificadas; não inclui registros sem UF"
    return reg, nat


def variations(b):
    a = b[b.ano.eq(2011)].set_index("uf")
    c = b[b.ano.eq(2024)].set_index("uf")
    return pd.DataFrame(
        {
            "uf": a.index,
            "regiao": a.regiao,
            "variacao_acesso_por_10mil": c.acesso_relativo - a.acesso_relativo,
            "variacao_conclusao_pp": c.conclusao_agregada_pct
            - a.conclusao_agregada_pct,
            "variacao_diferencial_racial_pp": c.diferencial_racial_conclusao_pp
            - a.diferencial_racial_conclusao_pp,
        }
    ).reset_index(drop=True)


def write_outputs(b, root, suffix=""):
    root = Path(root)
    out = root / "data/processed"
    out.mkdir(parents=True, exist_ok=True)
    reg, nat = summaries(b)
    var = variations(b)
    tables = {
        f"indicadores_uf{suffix}": b,
        f"resumo_regional{suffix}": reg,
        f"resumo_nacional_ufs{suffix}": nat,
        f"variacoes_uf{suffix}": var,
    }
    for name, f in tables.items():
        f.to_csv(out / (name + ".csv"), index=False, float_format="%.12g")
    return tables


def audit_legacy(b, old):
    rows = []
    i = b.set_index(["uf", "ano"])
    for _, r in old[old.uf.isin(UFS)].iterrows():
        for y in [2011, 2024]:
            x = i.xs((r["uf"], y))
            for name, oldcol, expected in [
                (
                    "conclusao_agregada_pct",
                    f"taxa_conclusao_{y}",
                    x.conclusao_agregada_pct,
                ),
                (
                    "conclusao_brancos_pct",
                    f"taxa_conc_branca_{y}",
                    x.conclusao_agregada_brancos_pct,
                ),
                (
                    "conclusao_pp_pct",
                    f"taxa_conc_pretos_pardos_{y}",
                    x.conclusao_agregada_pp_pct,
                ),
            ]:
                oldv = r[oldcol] * 100
                rows.append(
                    dict(
                        uf=r.uf,
                        ano=y,
                        indicador=name,
                        legado_pct=oldv,
                        corrigido_pct=expected,
                        diferenca_pp=expected - oldv,
                    )
                )
    return pd.DataFrame(rows)


def run(raw, root):
    root = Path(root)
    pop = read_population(unique_file(raw, "tabela9606*.csv"))
    allscopes = {"superior": [], "graduacao": []}
    quality = []
    ies = []
    sources = []
    paths = [unique_file(raw, "tabela9606*.csv"), unique_file(raw, "tabela9605*.csv")]
    for y in [2011, 2024]:
        f = unique_file(raw, f"MICRODADOS_CADASTRO_CURSOS_{y}*.CSV")
        frames, q = read_courses(f, y)
        quality += q
        paths.append(f)
        for scope, frame in frames.items():
            allscopes[scope].append(frame)
        f = unique_file(
            raw,
            (
                "MICRODADOS_CADASTRO_IES_2011*.CSV"
                if y == 2011
                else "MICRODADOS_ED_SUP_IES_2024*.CSV"
            ),
        )
        ies.append(read_institutions(f, y))
        paths.append(f)
    region = pd.DataFrame(UF_ROWS, columns=["uf", "nome_uf", "regiao"])
    for scope in allscopes:
        b = (
            pd.concat(allscopes[scope], ignore_index=True)
            .merge(pop, on=["uf", "ano"], validate="one_to_one")
            .merge(region, on="uf", validate="many_to_one")
        )
        b = indicators(b).sort_values(["ano", "uf"]).reset_index(drop=True)
        if len(b) != 54 or b.duplicated(["ano", "uf"]).any():
            raise ValueError("Base deve ter 54 chaves UF/ano únicas.")
        write_outputs(b, root, "" if scope == "superior" else "_graduacao")
        if scope == "superior":
            main = b
    out = root / "data/processed"
    pd.concat(ies).sort_values(["ano", "uf"]).to_csv(
        out / "instituicoes_por_uf_sede.csv", index=False
    )
    pd.DataFrame(quality).to_csv(out / "cobertura_registros.csv", index=False)
    # A tabela 9605 é apenas contextual. Não pode substituir denominadores etários de 9606.
    for f in paths:
        h = hashlib.sha256()
        with f.open("rb") as fp:
            for chunk in iter(lambda: fp.read(1024 * 1024), b""):
                h.update(chunk)
        sources.append(
            dict(arquivo=f.name, bytes=f.stat().st_size, sha256=h.hexdigest())
        )
    (root / "docs").mkdir(exist_ok=True)
    (root / "docs/fontes_manifesto.json").write_text(
        json.dumps(sources, ensure_ascii=False, indent=2) + "\n"
    )
    legacy = root / "data/reference/base_legada.csv"
    if legacy.exists():
        audit_legacy(main, pd.read_csv(legacy, sep=";", decimal=",")).to_csv(
            out / "auditoria_legado.csv", index=False, float_format="%.12g"
        )
    return main


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--raw-dir", type=Path)
    ap.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    args = ap.parse_args()
    if args.raw_dir is not None:
        b = run(args.raw_dir, args.root)
    else:
        path = args.root / "data/processed/indicadores_uf.csv"
        b = pd.read_csv(path)
        rebuilt = indicators(b)
        for c in MEASURES:
            np.testing.assert_allclose(b[c], rebuilt[c], rtol=1e-9, atol=1e-8)
        write_outputs(rebuilt, args.root)
    from .figures import build_figures

    build_figures(
        pd.read_csv(args.root / "data/processed/indicadores_uf.csv"),
        args.root / "reports/figures",
    )
    print(
        "Concluído: 54 observações UF/ano; consulte data/processed e reports/figures."
    )


if __name__ == "__main__":
    main()

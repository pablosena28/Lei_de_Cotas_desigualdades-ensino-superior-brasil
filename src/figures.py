"""Figuras científicas derivadas da base validada; unidades e recortes explícitos."""

from pathlib import Path
import numpy as np
import pandas as pd
import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt

BLUE = "#124B78"
TEAL = "#00867A"
MUTED = "#91AEC6"
ORANGE = "#C37332"


def br(v, dec=1):
    return f"{v:,.{dec}f}".replace(",", "X").replace(".", ",").replace("X", ".")


def clean(ax):
    ax.spines[["top", "right"]].set_visible(False)
    ax.set_axisbelow(True)
    ax.grid(axis="x", alpha=0.16)


def save(fig, path):
    fig.savefig(path, dpi=180, bbox_inches="tight", facecolor="white")
    plt.close(fig)


def build_figures(b, out):
    out = Path(out)
    out.mkdir(parents=True, exist_ok=True)
    plt.rcParams.update(
        {
            "font.family": "DejaVu Sans",
            "font.size": 11,
            "axes.titlesize": 15,
            "axes.titleweight": "bold",
        }
    )
    r = b.groupby(["regiao", "ano"]).acesso_relativo.mean().unstack().sort_values(2024)
    fig, ax = plt.subplots(figsize=(10, 5.4))
    y = np.arange(len(r))
    w = 0.32
    for off, year, color in [(-w / 2, 2011, MUTED), (w / 2, 2024, BLUE)]:
        bars = ax.barh(y + off, r[year], height=w, color=color, label=str(year))
        ax.bar_label(bars, labels=[br(v) for v in r[year]], padding=4, fontsize=10)
    ax.set_yticks(y, r.index)
    ax.set_xlim(0, max(r[2024]) * 1.18)
    ax.set_xlabel("Ingressantes por 10 mil residentes de 18–25 anos")
    ax.set_title("O acesso relativo aumentou nas cinco regiões", loc="left", pad=16)
    ax.legend(frameon=False, ncols=2)
    clean(ax)
    fig.text(
        0.12,
        -0.02,
        "Médias simples das UFs. Inep 2011/2024 e IBGE 2010/2022. Comparação descritiva.",
        fontsize=9,
        color="#555555",
    )
    save(fig, out / "acesso_regional.png")
    r = b.groupby(["regiao", "ano"]).conclusao_agregada_pct.mean().unstack()
    d = (r[2024] - r[2011]).sort_values()
    fig, ax = plt.subplots(figsize=(10, 5.2))
    bars = ax.barh(d.index, d.values, color=BLUE)
    ax.bar_label(bars, labels=[br(v) + " p.p." for v in d], padding=5, fontsize=11)
    ax.set_xlim(min(d) * 1.27, 0)
    ax.axvline(0, color="#333333", lw=0.7)
    ax.set_title(
        "A relação anual concluintes/ingressantes caiu nas médias regionais",
        loc="left",
        pad=18,
        fontsize=14,
    )
    ax.set_xlabel("Indicador de 2024 menos indicador de 2011 (pontos percentuais)")
    clean(ax)
    fig.text(
        0.12,
        -0.01,
        "Não mede evasão individual. Médias simples das UFs; cálculo antes do arredondamento.",
        fontsize=9,
        color="#555555",
    )
    save(fig, out / "variacao_conclusao_regional.png")
    d = b[b.ano.eq(2024)].sort_values("diferencial_racial_conclusao_pp")
    v = d.diferencial_racial_conclusao_pp
    fig, ax = plt.subplots(figsize=(9, 10))
    bars = ax.barh(d.uf, v, color=[TEAL if x >= 0 else ORANGE for x in v])
    ax.bar_label(bars, labels=[br(x) for x in v], padding=4, fontsize=9)
    ax.axvline(0, color="#333333", lw=1)
    ax.set_xlim(min(v) * 1.25, max(v) * 1.22)
    ax.set_title(
        "Diferencial racial da conclusão agregada em 2024",
        loc="left",
        fontsize=14,
        pad=16,
    )
    ax.set_xlabel("Indicador de pretos/pardos menos indicador de brancos (p.p.)")
    clean(ax)
    fig.text(
        0.12,
        0.015,
        "Positivo: relação maior para pretos/pardos. Negativo: relação maior para brancos.\nNão representa probabilidade individual de concluir. Fonte: Inep 2024.",
        fontsize=9,
        color="#555555",
    )
    save(fig, out / "diferencial_racial_2024.png")

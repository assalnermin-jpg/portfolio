"""
PARTIE VIII (optionnelle) — Intégration SQL + Python
Base : ival_idf_enrichie (lycées d'Île-de-France, 2012-2025)

Ce script :
  1. se connecte à la base MySQL ;
  2. exécute des requêtes SQL et récupère les résultats dans des DataFrames ;
  3. calcule quelques statistiques simples ;
  4. produit 3 graphiques (fichiers PNG) qui illustrent la problématique.

Installation : pip install pandas sqlalchemy mysql-connector-python matplotlib
Exécution    : python 03_analyse_python.py
               Le script demande le mot de passe MySQL de l'utilisateur root
               (appuyer simplement sur Entrée s'il n'y en a pas).
"""
import getpass
from urllib.parse import quote_plus

import pandas as pd
import matplotlib.pyplot as plt
from sqlalchemy import create_engine, text

# ---------------------------------------------------------------------------
# 1. CONNEXION (adapter l'utilisateur si besoin)
# ---------------------------------------------------------------------------
# Le mot de passe MySQL est demandé au lancement (il ne s'affiche pas pendant la saisie).
UTILISATEUR, HOTE = "root", "localhost"
MOT_DE_PASSE = getpass.getpass(f"Mot de passe MySQL de {UTILISATEUR} : ")
engine = create_engine(
    f"mysql+mysqlconnector://{UTILISATEUR}:{quote_plus(MOT_DE_PASSE)}@{HOTE}:3306/ival_idf_enrichie?charset=utf8mb4"
)


def requete(sql):
    """Exécute une requête SQL et renvoie le résultat sous forme de DataFrame."""
    with engine.connect() as connexion:
        return pd.read_sql(text(sql), connexion)


# ---------------------------------------------------------------------------
# 2. REQUÊTES SQL -> DATAFRAMES
# ---------------------------------------------------------------------------
# a) Évolution du taux de réussite par voie et par session (Axe 1)
df_voie = requete("""
    SELECT rs.annee, tb.libelle AS voie,
           SUM(rs.taux_reussite * rs.nombre_candidats) / SUM(rs.nombre_candidats) AS taux_reussite
    FROM resultat_serie rs
    JOIN serie s     ON s.code_serie = rs.code_serie
    JOIN type_bac tb ON tb.id_type = s.id_type
    GROUP BY rs.annee, tb.libelle
    ORDER BY rs.annee
""")

# b) Taux réel et taux attendu par département, 2022-2025 (Axes 2 et 4)
df_dep = requete("""
    SELECT d.nom_departement,
           AVG(r.taux_reussite)                 AS taux_reel,
           AVG(r.taux_reussite - r.va_reussite) AS taux_attendu,
           AVG(r.va_reussite)                   AS valeur_ajoutee
    FROM resultat r
    JOIN commune c     ON c.code_commune = r.code_commune
    JOIN departement d ON d.code_departement = c.code_departement
    WHERE r.annee BETWEEN 2022 AND 2025 AND r.va_reussite IS NOT NULL
    GROUP BY d.nom_departement
    ORDER BY taux_reel
""")

# c) Valeur ajoutée de chaque résultat 2022-2025, avec le secteur (Axes 3 et 4)
df_lycees = requete("""
    SELECT l.secteur, r.taux_reussite, r.va_reussite
    FROM resultat r
    JOIN lycee l ON l.uai = r.uai
    WHERE r.annee BETWEEN 2022 AND 2025 AND r.va_reussite IS NOT NULL
""")
for col in ["taux_reel", "taux_attendu", "valeur_ajoutee"]:
    df_dep[col] = pd.to_numeric(df_dep[col])
df_voie["taux_reussite"] = pd.to_numeric(df_voie["taux_reussite"])

# ---------------------------------------------------------------------------
# 3. STATISTIQUES SIMPLES
# ---------------------------------------------------------------------------
print("Taux réel, attendu et valeur ajoutée par département (2022-2025) :")
print(df_dep.round(1).to_string(index=False))
print("\nMoyennes par secteur (2022-2025) :")
print(df_lycees.groupby("secteur")[["taux_reussite", "va_reussite"]].mean().round(2))
print("\nPart des résultats sous 85 % de réussite, par secteur :")
print((df_lycees.assign(sous_seuil=df_lycees["taux_reussite"] < 85)
       .groupby("secteur")["sous_seuil"].mean() * 100).round(1))

# ---------------------------------------------------------------------------
# 4. GRAPHIQUES
# ---------------------------------------------------------------------------
# Figure 1 : série temporelle par voie, avec les sessions Covid grisées
fig, ax = plt.subplots(figsize=(9, 5))
for voie, groupe in df_voie.groupby("voie"):
    ax.plot(groupe["annee"], groupe["taux_reussite"], marker="o", label=voie)
ax.axvspan(2019.5, 2021.5, color="grey", alpha=0.15, label="Sessions Covid")
ax.set_title("Taux de réussite au bac par voie, lycées d'Île-de-France")
ax.set_xlabel("Session")
ax.set_ylabel("Taux de réussite pondéré (%)")
ax.legend()
fig.tight_layout()
fig.savefig("fig1_reussite_par_voie.png", dpi=150)

# Figure 2 : taux réel et taux attendu par département
fig, ax = plt.subplots(figsize=(9, 5))
positions = range(len(df_dep))
ax.bar([p - 0.2 for p in positions], df_dep["taux_reel"], width=0.4, label="Taux réel")
ax.bar([p + 0.2 for p in positions], df_dep["taux_attendu"], width=0.4, label="Taux attendu")
ax.set_xticks(list(positions))
ax.set_xticklabels(df_dep["nom_departement"], rotation=30, ha="right")
ax.set_ylim(85, 100)
ax.set_title("Taux de réussite réel et attendu par département (2022-2025)")
ax.set_ylabel("Taux de réussite moyen (%)")
ax.legend()
fig.tight_layout()
fig.savefig("fig2_reel_attendu_departement.png", dpi=150)

# Figure 3 : histogramme de la valeur ajoutée, public et privé
fig, ax = plt.subplots(figsize=(9, 5))
for secteur, groupe in df_lycees.groupby("secteur"):
    ax.hist(groupe["va_reussite"], bins=range(-20, 16), alpha=0.6, label=secteur)
ax.axvline(0, color="black")
ax.set_title("Valeur ajoutée du taux de réussite par secteur (2022-2025)")
ax.set_xlabel("Valeur ajoutée (points)")
ax.set_ylabel("Nombre de résultats")
ax.legend()
fig.tight_layout()
fig.savefig("fig3_valeur_ajoutee_secteur.png", dpi=150)

print("\nGraphiques enregistrés : fig1_reussite_par_voie.png, "
      "fig2_reel_attendu_departement.png, fig3_valeur_ajoutee_secteur.png")

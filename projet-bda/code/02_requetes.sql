/* =====================================================================
   PROJET BASES DE DONNÉES AVANCÉES — M1 D3S — 2025-2026
   Base IVAL Île-de-France (2012-2025)

   SCRIPT 2 : requêtes des phases IV, V, VI et VII
   À exécuter APRÈS 01_creation_base_idf.sql (MySQL 8.0.31 ou plus).

   Problématique :
   « Dans quelle mesure la localisation géographique, le secteur et la
   voie du baccalauréat sont-ils associés aux différences de
   performances des lycées d'Île-de-France entre 2012 et 2025, au regard
   des résultats attendus ? »

   Les 6 requêtes d'étude (axes de la problématique) sont repérées par
   « ÉTUDE 1 » à « ÉTUDE 6 » :
     Axe 1 Voie scolaire          -> ÉTUDE 1 et ÉTUDE 2
     Axe 2 Géographie             -> ÉTUDE 3
     Axe 3 Difficultés scolaires  -> ÉTUDE 4 et ÉTUDE 5
     Axe 4 Valeur ajoutée         -> ÉTUDE 6

   Précautions d'interprétation (rappelées dans les requêtes) :
   - 2020 et 2021 sont des sessions exceptionnelles (Covid) : notes en
     grande partie issues du contrôle continu, taux de réussite gonflés.
   - Depuis 2021, le bac est réformé : les séries L, ES et S sont
     remplacées par un bac général unique (« Gnle »).
   - Le taux de mentions n'est publié qu'à partir de 2017 (NULL avant).
   - La valeur ajoutée est NULL quand le lycée a trop peu de candidats.
   - Valeur ajoutée = taux réel - taux attendu, donc :
     taux attendu = taux_reussite - va_reussite.
   Pour comparer des lycées sans ces biais, on utilise le plus souvent
   la période du bac réformé hors Covid : 2022-2025.
   ===================================================================== */
USE ival_idf_enrichie;


/* =====================================================================
   PHASE IV.a — INTERROGATION SIMPLE (13 requêtes)
   ===================================================================== */

-- ---------- Requêtes simples (une seule table) ----------

-- Q1. Objectif : Liste des séries de la voie technologique
--     Résultat attendu : 7 lignes : STMG, STI2D, ST2S, STL, STD2A, STHR et S2TMD.
SELECT code_serie, nom_serie
FROM serie
WHERE id_type = 2
ORDER BY code_serie;

-- Q2. Objectif : Lycées privés sous contrat, par ordre alphabétique
--     Résultat attendu : 181 lycées privés sous contrat, classés par nom.
SELECT uai, nom_lycee
FROM lycee
WHERE secteur = 'privé sous contrat'
ORDER BY nom_lycee;

-- Q3. Objectif : Résultats 2025 avec 100 % de réussite et au moins 90 % de mentions
--     Résultat attendu : 65 résultats ; plusieurs lycées atteignent 100 % de mentions.
SELECT uai, nombre_candidats, taux_reussite, taux_mentions
FROM resultat
WHERE annee = 2025 AND taux_reussite = 100 AND taux_mentions >= 90
ORDER BY taux_mentions DESC;

-- Q4. Objectif : Résultats 2025 dont la valeur ajoutée n'est pas diffusée (valeur manquante)
--     Résultat attendu : 22 résultats, du plus petit nombre de candidats (20) au plus grand.
SELECT uai, nombre_candidats, taux_reussite
FROM resultat
WHERE annee = 2025 AND va_reussite IS NULL
ORDER BY nombre_candidats;

-- Q5. Objectif : Lycées dont le nom contient « INTERNATIONAL » (recherche avec LIKE)
--     Résultat attendu : 5 lycées, par exemple « LYCEE INTERNATIONAL FRANCOIS 1ER ».
SELECT uai, nom_lycee
FROM lycee
WHERE nom_lycee LIKE '%INTERNATIONAL%';

-- ---------- Requêtes avec jointures ----------

-- Q6. Objectif : Localisation complète de chaque lycée en 2025 : commune, département, académie
--     Résultat attendu : 474 lycées publiés en 2025, classés par académie, département et commune.
SELECT l.nom_lycee, l.secteur, c.nom_commune, d.nom_departement, a.nom_academie
FROM resultat r
JOIN lycee l       ON l.uai = r.uai
JOIN commune c     ON c.code_commune = r.code_commune
JOIN departement d ON d.code_departement = c.code_departement
JOIN academie a    ON a.id_academie = d.id_academie
WHERE r.annee = 2025
ORDER BY a.nom_academie, d.nom_departement, c.nom_commune;

-- Q7. Objectif : Lycées de Seine-Saint-Denis sous 85 % de réussite en 2025
--     Résultat attendu : 6 lycées, du plus faible taux (René Cassin au Raincy, 70 %) au plus élevé.
SELECT l.nom_lycee, c.nom_commune, r.taux_reussite, r.va_reussite
FROM resultat r
JOIN lycee l       ON l.uai = r.uai
JOIN commune c     ON c.code_commune = r.code_commune
JOIN departement d ON d.code_departement = c.code_departement
WHERE r.annee = 2025 AND d.nom_departement = 'SEINE-SAINT-DENIS'
  AND r.taux_reussite < 85
ORDER BY r.taux_reussite;

-- Q8. Objectif : Résultats en série STI2D en 2025, avec le nom du lycée et de la voie
--     Résultat attendu : 100 lycées proposant la STI2D en 2025, du taux le plus élevé (100 %) au plus faible.
SELECT l.nom_lycee, s.nom_serie, tb.libelle AS voie,
       rs.nombre_candidats, rs.taux_reussite, rs.va_reussite
FROM resultat_serie rs
JOIN lycee l     ON l.uai = rs.uai
JOIN serie s     ON s.code_serie = rs.code_serie
JOIN type_bac tb ON tb.id_type = s.id_type
WHERE rs.annee = 2025 AND rs.code_serie = 'STI2D'
ORDER BY rs.taux_reussite DESC;

-- Q9. Objectif : Auto-jointure : évolution du taux de réussite de chaque lycée
--     entre 2019 (dernier bac « normal » avant le Covid) et 2025
--     Résultat attendu : 10 lycées ; les plus fortes hausses atteignent +18 points
--     (ex. lycée Claude-Nicolas Ledoux : 76 % en 2019, 94 % en 2025).
SELECT l.nom_lycee,
       r19.taux_reussite AS reussite_2019,
       r25.taux_reussite AS reussite_2025,
       r25.taux_reussite - r19.taux_reussite AS evolution
FROM resultat r19
JOIN resultat r25 ON r25.uai = r19.uai AND r25.annee = 2025
JOIN lycee l      ON l.uai = r19.uai
WHERE r19.annee = 2019
ORDER BY evolution DESC
LIMIT 10;

-- ---------- Requêtes avec sous-requêtes simples ----------

-- Q10. Objectif : Lycées dont le taux de réussite 2025 dépasse la moyenne francilienne 2025
--     Résultat attendu : 282 lycées sur 474 dépassent la moyenne francilienne de 2025.
SELECT r.uai, r.taux_reussite
FROM resultat r
WHERE r.annee = 2025
  AND r.taux_reussite > (SELECT AVG(taux_reussite) FROM resultat WHERE annee = 2025)
ORDER BY r.taux_reussite DESC;

-- Q11. Objectif : Communes de l'académie de Créteil (sous-requêtes IN imbriquées)
--     Résultat attendu : 100 communes, classées par nom (Alfortville, Aubervilliers, Aulnay-sous-Bois...).
SELECT code_commune, nom_commune
FROM commune
WHERE code_departement IN (
        SELECT code_departement FROM departement
        WHERE id_academie IN (
              SELECT id_academie FROM academie WHERE nom_academie = 'CRETEIL'))
ORDER BY nom_commune;

-- Q12. Objectif : Le(s) lycée(s) ayant la plus forte valeur ajoutée de réussite en 2025
--     Résultat attendu : 1 ligne : lycée Claude-Nicolas Ledoux, 94 % de réussite, valeur ajoutée +12.
SELECT l.nom_lycee, r.taux_reussite, r.va_reussite
FROM resultat r
JOIN lycee l ON l.uai = r.uai
WHERE r.annee = 2025
  AND r.va_reussite = (SELECT MAX(va_reussite) FROM resultat WHERE annee = 2025);

-- Q13. Objectif : Lycées ayant changé de commune entre 2012 et 2025
--      (justifie que code_commune soit dans resultat et non dans lycee)
--     Résultat attendu : 5 lycées, dont le lycée Les Petits Champs (Paris 11e puis 19e)
--     et l'internat d'excellence de Sourdun (Provins puis Sourdun).
SELECT l.uai, l.nom_lycee
FROM lycee l
WHERE l.uai IN (SELECT uai
                FROM resultat
                GROUP BY uai
                HAVING COUNT(DISTINCT code_commune) > 1);


/* =====================================================================
   PHASES IV.b et IV.c — AJOUTS ET MISES À JOUR
   On travaille dans une transaction terminée par ROLLBACK : on montre
   que les requêtes fonctionnent, sans modifier les données officielles.
   ===================================================================== */
-- T1. Objectif : Ouverture d'une transaction pour pouvoir tout annuler à la fin
--     Résultat attendu : aucun affichage ; les modifications suivantes pourront être annulées.
START TRANSACTION;

-- ---------- IV.b : ajouts (3 requêtes INSERT) ----------

-- I1. Objectif : Ajout d'un lycée fictif
--     Résultat attendu : 1 ligne insérée dans lycee.
INSERT INTO lycee (uai, nom_lycee, secteur)
VALUES ('0939999Z', 'LYCEE DU PROJET BDA (FICTIF)', 'public');

-- I2. Objectif : Ajout de son résultat 2025 (commune : Saint-Denis)
--     Résultat attendu : 1 ligne insérée dans resultat.
INSERT INTO resultat (uai, annee, code_commune, nombre_candidats, taux_reussite,
                      va_reussite, taux_mentions, va_mentions)
VALUES ('0939999Z', 2025, '93066', 150, 90, 2, 45, 1);

-- I3. Objectif : Ajout de ses résultats par série (plusieurs lignes en une requête)
--     Résultat attendu : 2 lignes insérées dans resultat_serie (Gnle et STMG).
INSERT INTO resultat_serie (uai, annee, code_serie, nombre_candidats,
                            taux_reussite, va_reussite, taux_mentions, va_mentions)
VALUES ('0939999Z', 2025, 'Gnle', 100, 94, 2, 50, 1),
       ('0939999Z', 2025, 'STMG',  45, 84, 1, 33, 0);

-- I4. Objectif : Vérification des trois ajouts
--     Résultat attendu : 1 ligne : LYCEE DU PROJET BDA (FICTIF), 2025, 150 candidats, 90 %.
SELECT l.nom_lycee, r.annee, r.nombre_candidats, r.taux_reussite
FROM lycee l JOIN resultat r ON r.uai = l.uai
WHERE l.uai = '0939999Z';

-- ---------- IV.c : mises à jour (3 requêtes UPDATE + 1 DELETE) ----------

-- U1. Objectif : Correction du taux de réussite saisi (mise à jour simple)
--     Résultat attendu : 1 ligne modifiée : le taux passe de 90 % à 91 %.
UPDATE resultat
SET taux_reussite = 91
WHERE uai = '0939999Z' AND annee = 2025;

-- U2. Objectif : Le nombre total de candidats doit être la somme des séries
--     (mise à jour avec sous-requête sur une autre table)
--     Résultat attendu : 1 ligne modifiée : 145 candidats (100 en Gnle + 45 en STMG) au lieu de 150.
UPDATE resultat r
SET nombre_candidats = (SELECT SUM(rs.nombre_candidats)
                        FROM resultat_serie rs
                        WHERE rs.uai = r.uai AND rs.annee = r.annee)
WHERE r.uai = '0939999Z' AND r.annee = 2025;

-- U3. Objectif : Mise à jour de plusieurs lignes : écrire « TECHNOLOGIQUE » en entier
--     dans les noms de lycées
--     Résultat attendu : 190 noms de lycées modifiés.
UPDATE lycee
SET nom_lycee = REPLACE(nom_lycee, '(GENERAL ET TECHNO.)', '(GENERAL ET TECHNOLOGIQUE)')
WHERE nom_lycee LIKE '%(GENERAL ET TECHNO.)%';

-- U4. Objectif : Vérification des mises à jour U1, U2 et U3
--     Résultat attendu : 1 ligne (145 candidats, 91 %), puis noms_modifies = 190.
SELECT r.uai, r.nombre_candidats, r.taux_reussite
FROM resultat r WHERE r.uai = '0939999Z';
SELECT COUNT(*) AS noms_modifies FROM lycee WHERE nom_lycee LIKE '%TECHNOLOGIQUE)%';

-- D1. Objectif : Suppression du lycée fictif : ses résultats et ses résultats par série
--     sont supprimés automatiquement (ON DELETE CASCADE)
--     Résultat attendu : 1 lycée supprimé, puis lignes_restantes = 0 : ses résultats ont été
--     supprimés en cascade.
DELETE FROM lycee WHERE uai = '0939999Z';
SELECT COUNT(*) AS lignes_restantes FROM resultat_serie WHERE uai = '0939999Z';

-- R1. Objectif : Annulation de toutes les modifications (ROLLBACK) : la base officielle
--     reste intacte, puis contrôle que U3 a bien été annulée
--     Résultat attendu : noms_apres_rollback = 0 : toutes les modifications sont annulées.
ROLLBACK;
SELECT COUNT(*) AS noms_apres_rollback FROM lycee WHERE nom_lycee LIKE '%TECHNOLOGIQUE)%';


/* =====================================================================
   PHASE V.a — REQUÊTES DE SYNTHÈSE (12 requêtes avec agrégation)
   ===================================================================== */

-- A1. Objectif : Vue d'ensemble par session : nombre de lycées, de candidats,
--     taux moyen de réussite (on voit le saut de 2020-2021 lié au Covid)
--     Résultat attendu : 14 lignes (2012 à 2025) ; le taux moyen passe de 91,8 % en 2019
--     à 97,3 % en 2020. Taux de mentions NULL avant 2017.
SELECT annee,
       COUNT(*)                        AS nombre_lycees,
       SUM(nombre_candidats)           AS nombre_candidats,
       ROUND(AVG(taux_reussite), 1)    AS taux_moyen_reussite,
       ROUND(AVG(taux_mentions), 1)    AS taux_moyen_mentions
FROM resultat
GROUP BY annee
ORDER BY annee;

-- A2. Objectif : ÉTUDE 1 — Axe 1 (voie) : réussite et mentions des voies générale et
--     technologique, par période. Moyennes pondérées par le nombre de
--     candidats (une série de 300 élèves compte plus qu'une de 20).
--     Le taux de mentions de l'ancien bac ne porte que sur 2017-2019
--     (non publié avant).
--     Résultat attendu : 6 lignes (3 périodes x 2 voies). Bac réformé : voie générale 95,6 %
--     de réussite et 67,4 % de mentions, voie technologique 88,8 % et 39,4 %.
SELECT CASE
         WHEN rs.annee <= 2019 THEN '1. Ancien bac (2012-2019)'
         WHEN rs.annee <= 2021 THEN '2. Sessions Covid (2020-2021)'
         ELSE                       '3. Bac réformé (2022-2025)'
       END AS periode,
       tb.libelle AS voie,
       SUM(rs.nombre_candidats) AS candidats,
       ROUND(SUM(rs.taux_reussite * rs.nombre_candidats)
             / SUM(rs.nombre_candidats), 1) AS taux_reussite_pondere,
       ROUND(SUM(rs.taux_mentions * rs.nombre_candidats)
             / SUM(CASE WHEN rs.taux_mentions IS NOT NULL
                        THEN rs.nombre_candidats END), 1) AS taux_mentions_pondere
FROM resultat_serie rs
JOIN serie s     ON s.code_serie = rs.code_serie
JOIN type_bac tb ON tb.id_type = s.id_type
GROUP BY periode, tb.libelle
ORDER BY periode, tb.libelle;

-- A3. Objectif : ÉTUDE 2 — Axe 1 (voie) : détail par série sur le bac réformé 2022-2025
--     Résultat attendu : 8 lignes (les séries existant en 2022-2025), de S2TMD (99,1 %)
--     à STI2D (86,0 %).
SELECT s.code_serie, s.nom_serie, tb.libelle AS voie,
       COUNT(DISTINCT rs.uai)          AS nombre_lycees,
       SUM(rs.nombre_candidats)        AS candidats,
       ROUND(SUM(rs.taux_reussite * rs.nombre_candidats)
             / SUM(rs.nombre_candidats), 1) AS taux_reussite_pondere,
       ROUND(AVG(rs.taux_mentions), 1) AS taux_moyen_mentions,
       ROUND(AVG(rs.va_reussite), 2)   AS valeur_ajoutee_moyenne
FROM resultat_serie rs
JOIN serie s     ON s.code_serie = rs.code_serie
JOIN type_bac tb ON tb.id_type = s.id_type
WHERE rs.annee BETWEEN 2022 AND 2025
GROUP BY s.code_serie, s.nom_serie, tb.libelle
ORDER BY taux_reussite_pondere DESC;

-- A4. Objectif : ÉTUDE 3 — Axe 2 (géographie) : performances moyennes de chaque
--     département sur 2012-2025 (une ligne par département)
--     Résultat attendu : 8 lignes, une par département, du Val-d'Oise et de la Seine-Saint-Denis
--     (89,91 %) à Paris (95,61 %).
SELECT d.code_departement,
       d.nom_departement,
       COUNT(DISTINCT r.uai)                AS nombre_lycees,
       ROUND(AVG(r.taux_reussite), 2)       AS taux_moyen_reussite,
       ROUND(SUM(r.taux_reussite * r.nombre_candidats)
             / SUM(r.nombre_candidats), 2)  AS taux_reussite_pondere,
       ROUND(AVG(r.taux_mentions), 2)       AS taux_moyen_mentions,
       ROUND(AVG(r.va_reussite), 2)         AS valeur_ajoutee_moyenne
FROM resultat r
JOIN commune c     ON r.code_commune = c.code_commune
JOIN departement d ON c.code_departement = d.code_departement
GROUP BY d.code_departement, d.nom_departement
ORDER BY taux_moyen_reussite, taux_reussite_pondere;

-- A5. Objectif : Secteur : public / privé sous contrat sur 2022-2025
--     (taux attendu = taux réel - valeur ajoutée)
--     Résultat attendu : 2 lignes. Privé : 99,1 % réel pour 98,4 % attendu (VA +0,77).
--     Public : 92,2 % réel pour 93,0 % attendu (VA -0,83).
SELECT l.secteur,
       COUNT(DISTINCT l.uai)                             AS nombre_lycees,
       ROUND(AVG(r.taux_reussite), 1)                    AS taux_reel_moyen,
       ROUND(AVG(r.taux_reussite - r.va_reussite), 1)    AS taux_attendu_moyen,
       ROUND(AVG(r.va_reussite), 2)                      AS valeur_ajoutee_moyenne,
       ROUND(AVG(r.taux_mentions), 1)                    AS taux_moyen_mentions
FROM resultat r
JOIN lycee l ON l.uai = r.uai
WHERE r.annee BETWEEN 2022 AND 2025
GROUP BY l.secteur;

-- A6. Objectif : Croisement académie x secteur sur 2022-2025 (GROUP BY sur deux colonnes)
--     Résultat attendu : 6 lignes (3 académies x 2 secteurs) ; le privé dépasse 98 % partout.
SELECT a.nom_academie, l.secteur,
       COUNT(DISTINCT r.uai)           AS nombre_lycees,
       ROUND(AVG(r.taux_reussite), 1)  AS taux_moyen_reussite,
       ROUND(AVG(r.va_reussite), 2)    AS valeur_ajoutee_moyenne
FROM resultat r
JOIN lycee l       ON l.uai = r.uai
JOIN commune c     ON c.code_commune = r.code_commune
JOIN departement d ON d.code_departement = c.code_departement
JOIN academie a    ON a.id_academie = d.id_academie
WHERE r.annee BETWEEN 2022 AND 2025
GROUP BY a.nom_academie, l.secteur
ORDER BY a.nom_academie, l.secteur;

-- A7. Objectif : ÉTUDE 4 — Axe 3 (difficultés) : lycées sous le seuil de 85 % de
--     réussite au moins 2 sessions sur 4 (2022-2025). Seuil choisi :
--     environ 10 points sous la moyenne francilienne de la période (94,6 %).
--     Résultat attendu : 27 lycées ; 4 sont sous le seuil aux 4 sessions (Maryse Condé,
--     Fernand et Nadia Léger, Liberté, Jean Jaurès).
SELECT l.uai, l.nom_lycee, l.secteur,
       COUNT(*)                        AS sessions_sous_seuil,
       ROUND(AVG(r.taux_reussite), 1)  AS taux_moyen_sous_seuil,
       ROUND(AVG(r.va_reussite), 1)    AS va_moyenne_sous_seuil
FROM resultat r
JOIN lycee l ON l.uai = r.uai
WHERE r.annee BETWEEN 2022 AND 2025
  AND r.taux_reussite < 85
GROUP BY l.uai, l.nom_lycee, l.secteur
HAVING COUNT(*) >= 2
ORDER BY sessions_sous_seuil DESC, taux_moyen_sous_seuil;

-- A8. Objectif : ÉTUDE 5 — Axe 3 (difficultés) : communes dont le taux moyen de
--     réussite 2022-2025 est sous le seuil de 88 %, avec leur département
--     Résultat attendu : 25 communes, de Ris-Orangis (65,0 %) jusqu'à 88 %.
SELECT c.nom_commune, d.nom_departement,
       COUNT(DISTINCT r.uai)           AS nombre_lycees,
       ROUND(AVG(r.taux_reussite), 1)  AS taux_moyen_reussite,
       ROUND(AVG(r.va_reussite), 1)    AS valeur_ajoutee_moyenne
FROM resultat r
JOIN commune c     ON c.code_commune = r.code_commune
JOIN departement d ON d.code_departement = c.code_departement
WHERE r.annee BETWEEN 2022 AND 2025
GROUP BY c.code_commune, c.nom_commune, d.nom_departement
HAVING AVG(r.taux_reussite) < 88
ORDER BY taux_moyen_reussite;

-- A9. Objectif : Nombre de lycées sous le seuil de 85 % par département et par session
--     (complète l'ÉTUDE 4 : où se concentrent les difficultés ?)
--     Résultat attendu : 8 lignes ; en 2025, le Val-d'Oise (7 lycées) et la Seine-Saint-Denis (6)
--     comptent le plus de lycées sous le seuil.
SELECT d.nom_departement,
       SUM(r.annee = 2022 AND r.taux_reussite < 85) AS sous_seuil_2022,
       SUM(r.annee = 2023 AND r.taux_reussite < 85) AS sous_seuil_2023,
       SUM(r.annee = 2024 AND r.taux_reussite < 85) AS sous_seuil_2024,
       SUM(r.annee = 2025 AND r.taux_reussite < 85) AS sous_seuil_2025
FROM resultat r
JOIN commune c     ON c.code_commune = r.code_commune
JOIN departement d ON d.code_departement = c.code_departement
GROUP BY d.nom_departement
ORDER BY sous_seuil_2025 DESC;

-- A10. Objectif : Accompagnement des élèves : taux d'accès moyen de la seconde au bac
--      par département (2022-2025)
--     Résultat attendu : 8 lignes ; la Seine-Saint-Denis a le taux d'accès le plus faible (83,9 %)
--     mais la valeur ajoutée la plus forte (+3,85).
SELECT d.nom_departement,
       ROUND(AVG(r.taux_acces_seconde), 1)  AS taux_acces_seconde_bac,
       ROUND(AVG(r.va_acces_seconde), 2)    AS va_acces_seconde_bac
FROM resultat r
JOIN commune c     ON c.code_commune = r.code_commune
JOIN departement d ON d.code_departement = c.code_departement
WHERE r.annee BETWEEN 2022 AND 2025
GROUP BY d.nom_departement
ORDER BY taux_acces_seconde_bac;

-- A11. Objectif : Répartition des résultats 2022-2025 par classe de valeur ajoutée (CASE)
--     Résultat attendu : 6 classes : non diffusée 44, très inférieure 149, inférieure 560,
--     conforme 416, supérieure 634, très supérieure 79.
SELECT CASE
         WHEN va_reussite IS NULL THEN '0. Non diffusée'
         WHEN va_reussite <= -5   THEN '1. Très inférieure à l''attendu (<= -5)'
         WHEN va_reussite <  0    THEN '2. Inférieure à l''attendu'
         WHEN va_reussite =  0    THEN '3. Conforme à l''attendu'
         WHEN va_reussite <  5    THEN '4. Supérieure à l''attendu'
         ELSE                          '5. Très supérieure à l''attendu (>= 5)'
       END AS classe_va,
       COUNT(*) AS nombre_resultats
FROM resultat
WHERE annee BETWEEN 2022 AND 2025
GROUP BY classe_va
ORDER BY classe_va;

-- A12. Objectif : Nombre de séries technologiques proposées par lycée en 2025
--      (agrégation sur le résultat d'une autre agrégation)
--     Résultat attendu : 4 lignes : 216 lycées ont 1 série technologique, 107 en ont 2,
--     20 en ont 3 et 2 en ont 4.
SELECT nb_series_techno, COUNT(*) AS nombre_lycees
FROM (SELECT rs.uai, COUNT(*) AS nb_series_techno
      FROM resultat_serie rs
      JOIN serie s ON s.code_serie = rs.code_serie
      WHERE rs.annee = 2025 AND s.id_type = 2
      GROUP BY rs.uai) t
GROUP BY nb_series_techno
ORDER BY nb_series_techno;


/* =====================================================================
   PHASE V.b — REQUÊTES COMPOSÉES : opérateurs ensemblistes et sous-requêtes
   ===================================================================== */

-- E1. Objectif : UNION : lycées « en difficulté » en 2025 = réussite < 85 %
--     OU valeur ajoutée <= -5 (deux critères différents)
--     Résultat attendu : 65 lignes ; un lycée qui remplit les deux critères apparaît deux fois.
SELECT uai, 'Réussite < 85 %' AS critere FROM resultat
WHERE annee = 2025 AND taux_reussite < 85
UNION
SELECT uai, 'VA <= -5' FROM resultat
WHERE annee = 2025 AND va_reussite <= -5
ORDER BY uai;

-- E2. Objectif : INTERSECT : lycées sous le seuil de 85 % en 2024 ET en 2025
--     (difficulté qui dure)
--     Résultat attendu : 10 lycées.
SELECT uai FROM resultat WHERE annee = 2024 AND taux_reussite < 85
INTERSECT
SELECT uai FROM resultat WHERE annee = 2025 AND taux_reussite < 85;

-- E3. Objectif : EXCEPT : lycées sous le seuil en 2024 mais plus en 2025 (amélioration)
--     Résultat attendu : 21 lycées.
SELECT uai FROM resultat WHERE annee = 2024 AND taux_reussite < 85
EXCEPT
SELECT uai FROM resultat WHERE annee = 2025 AND taux_reussite < 85;

-- E3 bis. Objectif : Même résultat avec NOT EXISTS (pour MySQL antérieur à 8.0.31)
--     Résultat attendu : les mêmes 21 lycées que E3.
SELECT r.uai FROM resultat r
WHERE r.annee = 2024 AND r.taux_reussite < 85
  AND NOT EXISTS (SELECT 1 FROM resultat x
                  WHERE x.uai = r.uai AND x.annee = 2025 AND x.taux_reussite < 85);

-- E4. Objectif : Sous-requête corrélée : lycées dont le taux 2025 dépasse la moyenne
--     de LEUR département
--     Résultat attendu : 285 lycées.
SELECT l.nom_lycee, d.nom_departement, r.taux_reussite
FROM resultat r
JOIN lycee l       ON l.uai = r.uai
JOIN commune c     ON c.code_commune = r.code_commune
JOIN departement d ON d.code_departement = c.code_departement
WHERE r.annee = 2025
  AND r.taux_reussite > (SELECT AVG(r2.taux_reussite)
                         FROM resultat r2
                         JOIN commune c2 ON c2.code_commune = r2.code_commune
                         WHERE r2.annee = 2025
                           AND c2.code_departement = d.code_departement)
ORDER BY d.nom_departement, r.taux_reussite DESC;

-- E5. Objectif : NOT EXISTS (division) : lycées publiés à TOUTES les sessions 2012-2025
--     Résultat attendu : 421 lycées publiés aux 14 sessions.
SELECT l.uai, l.nom_lycee
FROM lycee l
WHERE NOT EXISTS (SELECT DISTINCT r1.annee FROM resultat r1
                  WHERE NOT EXISTS (SELECT 1 FROM resultat r2
                                    WHERE r2.uai = l.uai AND r2.annee = r1.annee));


/* =====================================================================
   PHASE VI — INTERROGATION AVANCÉE : vues, CTE, jointures externes,
   fonctions de fenêtrage, fonctions de chaînes
   ===================================================================== */

-- V1. Objectif : Vue : chaque résultat avec sa localisation, sa période et son taux
--     attendu. Elle évite de réécrire les mêmes jointures à chaque requête.
--     Résultat attendu : aucun affichage ; la vue v_resultat_detaille est créée.
CREATE OR REPLACE VIEW v_resultat_detaille AS
SELECT r.uai, l.nom_lycee, l.secteur, r.annee,
       CASE
         WHEN r.annee <= 2019 THEN 'Ancien bac (2012-2019)'
         WHEN r.annee <= 2021 THEN 'Sessions Covid (2020-2021)'
         ELSE                      'Bac réformé (2022-2025)'
       END AS periode,
       c.nom_commune, d.nom_departement, a.nom_academie,
       r.nombre_candidats, r.taux_reussite, r.va_reussite,
       r.taux_reussite - r.va_reussite AS taux_attendu,
       r.taux_mentions, r.va_mentions
FROM resultat r
JOIN lycee l       ON l.uai = r.uai
JOIN commune c     ON c.code_commune = r.code_commune
JOIN departement d ON d.code_departement = c.code_departement
JOIN academie a    ON a.id_academie = d.id_academie;

-- V2. Objectif : Utilisation de la vue : taux de réussite moyen par département et par période
--     Résultat attendu : 24 lignes (8 départements x 3 périodes).
SELECT nom_departement, periode, ROUND(AVG(taux_reussite), 1) AS taux_moyen
FROM v_resultat_detaille
GROUP BY nom_departement, periode
ORDER BY nom_departement, periode;

-- C1. Objectif : ÉTUDE 6 — Axe 4 (valeur ajoutée) : performances réelles et attendues
--     par département (2022-2025), avec deux classements (fonction RANK) :
--     un département peut être mal classé en taux brut mais bien classé
--     en valeur ajoutée.
--     Résultat attendu : 8 lignes ; la Seine-Saint-Denis est 7e en taux réel (91,3 %) mais 1re
--     en valeur ajoutée (+1,79) ; la Seine-et-Marne est dernière (-2,08).
WITH dep AS (
  SELECT nom_departement,
         ROUND(AVG(taux_reussite), 1) AS taux_reel,
         ROUND(AVG(taux_attendu), 1)  AS taux_attendu,
         ROUND(AVG(va_reussite), 2)   AS valeur_ajoutee,
         SUM(va_reussite > 0)         AS resultats_au_dessus_attendu,
         SUM(va_reussite < 0)         AS resultats_sous_attendu
  FROM v_resultat_detaille
  WHERE annee BETWEEN 2022 AND 2025 AND va_reussite IS NOT NULL
  GROUP BY nom_departement
)
SELECT nom_departement, taux_reel, taux_attendu, valeur_ajoutee,
       resultats_au_dessus_attendu, resultats_sous_attendu,
       RANK() OVER (ORDER BY taux_reel DESC)      AS rang_taux_reel,
       RANK() OVER (ORDER BY valeur_ajoutee DESC) AS rang_valeur_ajoutee
FROM dep
ORDER BY rang_valeur_ajoutee;

-- C2. Objectif : Croisement final département x secteur (2022-2025) : réel, attendu, VA
--     Résultat attendu : 16 lignes (8 départements x 2 secteurs) ; dans le public, seule la
--     Seine-Saint-Denis a une valeur ajoutée positive (+1,76).
WITH croisement AS (
  SELECT nom_departement, secteur,
         COUNT(DISTINCT uai)          AS nombre_lycees,
         ROUND(AVG(taux_reussite), 1) AS taux_reel,
         ROUND(AVG(taux_attendu), 1)  AS taux_attendu,
         ROUND(AVG(va_reussite), 2)   AS valeur_ajoutee
  FROM v_resultat_detaille
  WHERE annee BETWEEN 2022 AND 2025 AND va_reussite IS NOT NULL
  GROUP BY nom_departement, secteur
)
SELECT * FROM croisement
ORDER BY secteur, valeur_ajoutee DESC;

-- C3. Objectif : CTE + DENSE_RANK : les 3 lycées à la plus forte valeur ajoutée moyenne
--     de chaque département (2022-2025, lycées publiés au moins 3 sessions)
--     Résultat attendu : 33 lignes : 3 lycées par département, plus les ex aequo.
WITH va_lycee AS (
  SELECT nom_departement, nom_lycee, secteur,
         COUNT(*)                    AS sessions,
         ROUND(AVG(va_reussite), 1)  AS va_moyenne,
         ROUND(AVG(taux_reussite), 1) AS taux_moyen
  FROM v_resultat_detaille
  WHERE annee BETWEEN 2022 AND 2025 AND va_reussite IS NOT NULL
  GROUP BY uai, nom_departement, nom_lycee, secteur
  HAVING COUNT(*) >= 3
),
classement AS (
  SELECT va_lycee.*,
         DENSE_RANK() OVER (PARTITION BY nom_departement
                            ORDER BY va_moyenne DESC) AS rang
  FROM va_lycee
)
SELECT nom_departement, rang, nom_lycee, secteur, taux_moyen, va_moyenne
FROM classement
WHERE rang <= 3
ORDER BY nom_departement, rang;

-- C4. Objectif : Fonction LAG : évolution d'une session à l'autre du taux moyen
--     francilien (le pic de 2020-2021 apparaît clairement)
--     Résultat attendu : 14 lignes ; la plus forte hausse est +5,5 points en 2020 (Covid),
--     la plus forte baisse -2,0 points en 2022.
WITH par_annee AS (
  SELECT annee, ROUND(AVG(taux_reussite), 1) AS taux_moyen
  FROM resultat
  GROUP BY annee
)
SELECT annee, taux_moyen,
       LAG(taux_moyen) OVER (ORDER BY annee)              AS taux_annee_precedente,
       taux_moyen - LAG(taux_moyen) OVER (ORDER BY annee) AS variation
FROM par_annee
ORDER BY annee;

-- X1. Objectif : Jointure externe (LEFT JOIN) : toutes les séries, avec leur nombre de
--     lycées en 2025 ; L, ES et S apparaissent avec 0 (supprimées en 2021)
--     Résultat attendu : 11 lignes ; Gnle 448 lycées, STMG 250... ; L, ES et S à 0.
SELECT s.code_serie, s.nom_serie, COUNT(rs.uai) AS nombre_lycees_2025
FROM serie s
LEFT JOIN resultat_serie rs ON rs.code_serie = s.code_serie AND rs.annee = 2025
GROUP BY s.code_serie, s.nom_serie
ORDER BY nombre_lycees_2025 DESC;

-- X2. Objectif : Jointure externe : communes sans aucun lycée publié en 2025
--     (lycées fermés, déménagés ou non diffusés)
--     Résultat attendu : 11 communes (ex. Boissy-Saint-Léger, Courcouronnes, Draveil).
SELECT c.code_commune, c.nom_commune
FROM commune c
LEFT JOIN resultat r ON r.code_commune = c.code_commune AND r.annee = 2025
WHERE r.uai IS NULL
ORDER BY c.nom_commune;

-- F1. Objectif : Fonctions de chaînes et conditionnelles : fiche lisible des lycées 2025
--     Résultat attendu : 474 lignes, par exemple « 100 % pour 99 % attendus - au-dessus de l'attendu ».
SELECT CONCAT(nom_lycee, ' (', nom_commune, ')')               AS lycee,
       UPPER(LEFT(secteur, 2))                                  AS code_secteur,
       CONCAT(taux_reussite, ' % pour ', taux_attendu, ' % attendus') AS reel_attendu,
       CASE WHEN va_reussite > 0 THEN 'au-dessus de l''attendu'
            WHEN va_reussite < 0 THEN 'en dessous de l''attendu'
            WHEN va_reussite = 0 THEN 'conforme'
            ELSE 'non diffusée' END                             AS diagnostic
FROM v_resultat_detaille
WHERE annee = 2025
ORDER BY nom_departement, nom_lycee;


/* =====================================================================
   LCD — CONTRÔLE DES DONNÉES : un utilisateur en lecture seule
   ===================================================================== */
-- L1. Objectif : Création d'un utilisateur « lecteur_ival »
--     Résultat attendu : aucun affichage ; l'utilisateur est créé.
DROP USER IF EXISTS 'lecteur_ival'@'localhost';
CREATE USER 'lecteur_ival'@'localhost' IDENTIFIED BY 'Lecteur#2026';
-- L2. Objectif : Droit de lecture seule sur toute la base
--     Résultat attendu : aucun affichage ; le droit SELECT est accordé.
GRANT SELECT ON ival_idf_enrichie.* TO 'lecteur_ival'@'localhost';
-- L3. Objectif : Affichage des droits de l'utilisateur
--     Résultat attendu : 2 lignes : GRANT USAGE et GRANT SELECT ON ival_idf_enrichie.*.
SHOW GRANTS FOR 'lecteur_ival'@'localhost';
-- L4. Objectif : Retrait du droit puis suppression de l'utilisateur (démonstration)
--     Résultat attendu : aucun affichage ; le droit est retiré et l'utilisateur supprimé.
REVOKE SELECT ON ival_idf_enrichie.* FROM 'lecteur_ival'@'localhost';
DROP USER 'lecteur_ival'@'localhost';


/* =====================================================================
   PHASE VII — OPTIMISATION DES REQUÊTES
   ===================================================================== */

-- O1. Objectif : Requête coûteuse n°1 : filtre sur l'année et regroupement par département.
--     La clé primaire de resultat est (uai, annee) : comme annee n'est que la
--     2e colonne, aucun index ne permet de trouver directement annee = 2025.
--     À observer dans le plan : resultat est lue par la clé étrangère
--     code_commune ou en entier (type = ALL) ; TOUTES les années sont lues
--     (colonne rows), puis filtrées sur annee (Extra : Using where).
--     Résultat attendu : plan sans index sur l'année (environ 13 lignes lues par commune).
EXPLAIN
SELECT c.code_departement, AVG(r.taux_reussite)
FROM resultat r
JOIN commune c ON c.code_commune = r.code_commune
WHERE r.annee = 2025
GROUP BY c.code_departement;

-- O2. Objectif : Requête coûteuse n°2 : la sous-requête corrélée E4.
--     À observer : select_type = DEPENDENT SUBQUERY, c'est-à-dire que la
--     moyenne du département est recalculée pour CHAQUE lycée.
--     Résultat attendu : plan avec une ligne DEPENDENT SUBQUERY.
EXPLAIN
SELECT r.uai, r.taux_reussite
FROM resultat r
JOIN commune c ON c.code_commune = r.code_commune
WHERE r.annee = 2025
  AND r.taux_reussite > (SELECT AVG(r2.taux_reussite)
                         FROM resultat r2
                         JOIN commune c2 ON c2.code_commune = r2.code_commune
                         WHERE r2.annee = 2025
                           AND c2.code_departement = c.code_departement);

-- O3. Objectif : Optimisation 1 : index sur les colonnes utilisées dans WHERE et GROUP BY
--     Résultat attendu : index créé, puis 1 ligne de résultat pour ANALYZE TABLE (status OK).
CREATE INDEX idx_resultat_annee ON resultat (annee, code_commune, taux_reussite);
ANALYZE TABLE resultat;

-- O1 bis. Objectif : Même requête après l'index : resultat est lue par idx_resultat_annee
--         (key), avec beaucoup moins de lignes (rows) et sans accès à la table
--         (Extra : Using index, car l'index contient toutes les colonnes utiles)
--     Résultat attendu : plan utilisant idx_resultat_annee (environ 1 ligne lue par commune).
EXPLAIN
SELECT c.code_departement, AVG(r.taux_reussite)
FROM resultat r
JOIN commune c ON c.code_commune = r.code_commune
WHERE r.annee = 2025
GROUP BY c.code_departement;

-- O4. Objectif : Optimisation 2 : réécriture de O2. La moyenne de chaque département est
-- calculée UNE seule fois dans une CTE, puis jointe (plus de sous-requête
-- corrélée). Même résultat que E4. À observer : DEPENDENT SUBQUERY est
-- remplacé par DERIVED (table calculée une fois).
--     Résultat attendu : plan avec DERIVED à la place de DEPENDENT SUBQUERY.
EXPLAIN
WITH moyenne_dep AS (
  SELECT c.code_departement, AVG(r.taux_reussite) AS moyenne
  FROM resultat r
  JOIN commune c ON c.code_commune = r.code_commune
  WHERE r.annee = 2025
  GROUP BY c.code_departement
)
SELECT r.uai, r.taux_reussite
FROM resultat r
JOIN commune c     ON c.code_commune = r.code_commune
JOIN moyenne_dep m ON m.code_departement = c.code_departement
WHERE r.annee = 2025 AND r.taux_reussite > m.moyenne;

-- Pour comparer les temps réels (MySQL 8.0.18+) : remplacer EXPLAIN par
-- EXPLAIN ANALYZE devant O2 et devant sa version réécrite.

-- O5. Objectif : Nettoyage : suppression de l'index (permet de relancer le script)
--     Résultat attendu : aucun affichage ; l'index est supprimé.
DROP INDEX idx_resultat_annee ON resultat;

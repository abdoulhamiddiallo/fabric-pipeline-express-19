<div align="center">

# 🏛️ Pipeline Microsoft Fabric : la salle de crise

### Quelles banques européennes perdraient le plus de capital dans une crise ?

**Paris · données réelles de l'EBA et de la BCE · Microsoft Fabric Data Factory**

![Microsoft Fabric](https://img.shields.io/badge/Microsoft%20Fabric-Data%20Factory-117865?style=for-the-badge)
![Sources](https://img.shields.io/badge/Sources-EBA%20%2B%20BCE-0B2545?style=for-the-badge)
![Donn%C3%A9es](https://img.shields.io/badge/Donn%C3%A9es-r%C3%A9elles-2BC08A?style=for-the-badge)
![Banques](https://img.shields.io/badge/Banques-109-E8485C?style=for-the-badge)
![Guide](https://img.shields.io/badge/Guide-7%20pages-F2A93B?style=for-the-badge)

<img src="docs/images/demo.gif" alt="Démonstration des pipelines PL_Paris et PL_Paris_Load" width="100%">

</div>

---

## 📊 Aperçu

<img src="docs/images/couverture.png" alt="La salle de crise : perte de ratio CET1 des banques européennes" width="100%">

En 2025, l'Autorité bancaire européenne (EBA), installée à Paris, et la Banque centrale européenne (BCE) ont soumis les banques européennes à un **stress test** : trois années de crise imaginaire, avec récession, chute de l'immobilier et marchés en baisse. Les résultats, banque par banque, sont publics.

Ce projet les fait entrer dans Microsoft Fabric **sans aucun téléchargement manuel** : un CSV de l'EBA et un classeur Excel de la BCE. Une procédure stockée classe les banques selon le capital qu'elles perdraient, puis un courriel HTML part avec le podium.

---

## 🎯 Résultats clés

| Indicateur | Valeur |
|---|---|
| Banques réelles analysées | **109** : 64 de l'EBA, 45 de la BCE |
| Perte moyenne de ratio CET1 à fin 2027 | **370 points de base** |
| Banques au-delà de 500 pb | **17 sur 64** |
| Banque la plus touchée | **BofA Securities Europe SA (Paris), 1 263 pb** |
| Pays le plus exposé | **France : 647 pb en moyenne sur 8 banques** |
| Banques moyennes de la BCE au-delà de 900 pb | **8 sur 45**, dont Bpifrance |
| Pipelines | **2** : un parent, un enfant |
| Activités | **8**, toutes vertes |

<img src="docs/diagram/pertes_cet1.svg" alt="Les 12 banques les plus touchées, perte de ratio CET1 en points de base" width="85%">

> Un **point de base** vaut 0,01 point de pourcentage : une perte de 100 pb fait passer un ratio CET1 de 15 % à 14 %.

---

## 💼 Impact métier

- **Une veille réglementaire automatisée.** Le risk manager, le trésorier ou l'analyste crédit reçoit directement le classement des banques les plus fragiles, sans ouvrir un seul fichier.
- **Deux formats officiels, zéro saisie.** Le CSV de l'EBA et l'Excel de la BCE sont lus à la source : pas de copier-coller, pas d'erreur de recopie.
- **Un paramètre pour changer la vue.** `top_n = 5` ou `top_n = 10` : la valeur traverse le pipeline jusqu'à la procédure, et le courriel suit, sans toucher au code.
- **Une logique métier versionnable.** Tout le calcul vit dans une procédure stockée de l'entrepôt : on corrige un calcul sans ouvrir le pipeline.
- **Prêt pour le prochain exercice.** Au prochain stress test, il suffit de changer l'adresse des fichiers et de relancer.

---

## 🧭 Synthèse

| Étape | Ce qui se passe |
|---|---|
| **Charger** | Le pipeline enfant `PL_Paris_Load` lit le CSV de l'EBA et dépose le classeur de la BCE dans le lakehouse, puis le lit comme un Excel. |
| **Synchroniser** | `Sync LH` attend les deux chemins et rend les tables visibles au SQL. |
| **Classer** | La procédure `usp_stress_rank` nettoie les noms, classe les 64 banques avec `RANK`, trouve le pays le plus exposé. |
| **Orchestrer** | Le pipeline parent `PL_Paris` appelle l'enfant, puis la procédure avec le paramètre `top_n`. |
| **Envoyer** | `Read verdict` lit l'objet et le HTML, `Mail crisis desk` envoie le courriel de crise. |

---

## ⚙️ Les pipelines

### Le pipeline enfant : il charge, rien de plus

<img src="docs/images/pipeline_enfant.png" alt="PL_Paris_Load : quatre activités vertes" width="100%">

| Activité | Type | Rôle |
|---|---|---|
| `Get EBA` | Copier les données, HTTP, texte délimité | Lit le CSV de l'EBA et écrit la table `eba_stress` |
| `Get ECB` | Copier les données, HTTP, binaire | Rapporte le classeur de la BCE tel quel dans `Files/bce/` |
| `Load ECB` | Copier les données, fichiers, Excel | Lit la feuille `SSM Banks Results`, plage `B5:T49`, et écrit `ecb_stress` |
| `Sync LH` | Refresh SQL endpoint | Attend les deux chemins, rend les tables visibles au SQL |

**Pourquoi l'Excel en deux temps ?** Lu directement en HTTP, le classeur est décompressé au fil du téléchargement et la lecture s'interrompt. Déposé d'abord dans les fichiers du lakehouse, il est complet : la lecture Excel passe à tous les coups.

### Le pipeline parent : il décide

<img src="docs/images/pipeline_parent.png" alt="PL_Paris : quatre activités vertes" width="100%">

| Activité | Type | Rôle |
|---|---|---|
| `Load sources` | Appeler un pipeline | Lance `PL_Paris_Load` et attend la fin de l'opération |
| `Rank banks` | Procédure stockée | Appelle `dbo.usp_stress_rank` avec `@top = top_n` |
| `Read verdict` | Rechercher | Lit l'objet, le HTML et le résumé, première ligne uniquement |
| `Mail crisis desk` | E-mail Office 365 | Envoie le courriel de crise en HTML |

### Les expressions clés

```
@pipeline().parameters.top_n
@activity('Read verdict').output.firstRow.subject
@{activity('Read verdict').output.firstRow.html}
```

Dans le corps du courriel, l'expression s'écrit avec des accolades `@{…}` : sans elles, on reçoit le texte de la formule au lieu du tableau.

### Le résultat

<img src="docs/images/courriel_crise.png" alt="Le courriel reçu : Paris, salle de crise" width="75%">

---

## 🔗 Lignage

```mermaid
flowchart LR
    EBA["EBA, Paris<br/>CSV"] -->|HTTP| GE["Get EBA"]
    BCE["BCE, Francfort<br/>Excel"] -->|HTTP binaire| GB["Get ECB"]
    GB --> F[("LH_Paris<br/>Files/bce")]
    F --> LB["Load ECB"]
    GE --> T[("LH_Paris<br/>eba_stress · ecb_stress")]
    LB --> T
    T --> S["Sync LH"]
    S --> P["usp_stress_rank<br/>WH_Paris"]
    P --> V[("stress_rank<br/>stress_verdict")]
    V --> R["Read verdict"]
    R --> M["Mail crisis desk<br/>Outlook"]
```

<img src="docs/images/lignage.png" alt="Vue Lignage de l'espace de travail Fabric" width="100%">

---

## 🏗️ Architecture

<img src="docs/diagram/architecture.svg" alt="Architecture : pipeline parent PL_Paris et pipeline enfant PL_Paris_Load" width="100%">

| Élément Fabric | Nom | Rôle |
|---|---|---|
| Espace de travail | `Fabric_Pipeline_19` | Contient tout le projet |
| Lakehouse | `LH_Paris` | Fichiers bruts (`Files/bce`) et tables `eba_stress`, `ecb_stress` |
| Entrepôt | `WH_Paris` | Procédure `usp_stress_rank`, tables `stress_rank` et `stress_verdict` |
| Pipeline enfant | `PL_Paris_Load` | Le chargement des deux sources |
| Pipeline parent | `PL_Paris` | L'orchestration, paramètre `top_n` |

### Vérifié dans l'entrepôt

<img src="docs/images/controle_sql.png" alt="Résultat de controle.sql" width="85%">

[sql/controle.sql](sql/controle.sql) donne **65** lignes chargées depuis l'EBA (en-tête compris), **45** depuis la BCE et **64** banques classées : la procédure écarte l'en-tête toute seule.

---

## 🧰 Stack technique

| Domaine | Outils |
|---|---|
| Orchestration | Microsoft Fabric Data Factory : Appeler un pipeline, Copier les données (HTTP, binaire, Excel), Refresh SQL endpoint, Procédure stockée, Rechercher, E-mail Office 365 |
| Paramétrage | Paramètre de pipeline `top_n`, paramètre de procédure `@top` |
| Stockage | Lakehouse (fichiers et tables Delta), entrepôt Fabric |
| Calcul | T-SQL : procédure stockée, `RANK`, `STRING_AGG ... WITHIN GROUP`, `CREATE TABLE AS SELECT`, nom à trois parties |
| Restitution | Courriel HTML écrit par le SQL |
| Sources | Autorité bancaire européenne (CSV), Banque centrale européenne (Excel) |
| Secours | Notebook PySpark ([notebooks/NB_Paris_planB.ipynb](notebooks/NB_Paris_planB.ipynb)) si le connecteur HTTP ou le format Excel manque |

---

## 📁 Contenu du dépôt

```
fabric-pipeline-express-19/
├── README.md
├── pipeline/
│   └── expressions.txt              # toutes les valeurs et expressions à coller
├── sql/
│   ├── usp_stress_rank.sql          # la procédure stockée de classement
│   └── controle.sql                 # la vérification dans l'entrepôt
├── notebooks/
│   └── NB_Paris_planB.ipynb         # plan B sans connecteur HTTP ni Excel
└── docs/
    ├── Pipeline_Fabric_Guide_19_public.pdf
    ├── diagram/
    │   ├── architecture.svg
    │   └── pertes_cet1.svg
    └── images/
        ├── demo.gif
        ├── couverture.png
        ├── pipeline_enfant.png
        ├── pipeline_parent.png
        ├── courriel_crise.png
        ├── controle_sql.png
        └── lignage.png
```

---

## 🚀 Refaire le projet

1. Ouvrez le guide pas à pas : [docs/Pipeline_Fabric_Guide_19_public.pdf](docs/Pipeline_Fabric_Guide_19_public.pdf), sept pages, environ 35 minutes.
2. Créez `LH_Paris` et `WH_Paris`, puis exécutez [sql/usp_stress_rank.sql](sql/usp_stress_rank.sql) dans l'entrepôt.
3. Construisez `PL_Paris_Load`, puis `PL_Paris`, en collant les valeurs de [pipeline/expressions.txt](pipeline/expressions.txt).
4. Lancez `PL_Paris`, recevez le courriel, puis vérifiez avec [sql/controle.sql](sql/controle.sql).

> Pour chaque activité qui demande votre compte, créez une connexion neuve avec **+ Nouveau**, Compte d'organisation.

---

## ✅ Conclusion

Ce projet montre comment organiser des pipelines Fabric comme en entreprise : un enfant qui charge, un parent qui décide, une logique métier rangée dans une procédure stockée, et un paramètre qui traverse toute la chaîne jusqu'au courriel. Le tout sur des données réelles publiées par deux institutions européennes, dans deux formats différents, sans rien télécharger à la main.

## 💡 Le mot de la fin

> Construire pour explorer. Explorer pour comprendre. Et apprendre en chemin.

---

## 👤 Auteur

**Abdoul Hamid Diallo** · Microsoft Data & AI Engineer

[![LinkedIn](https://img.shields.io/badge/LinkedIn-Abdoul%20Hamid%20Diallo-0A66C2?style=flat-square)](https://www.linkedin.com/in/abdoul-hamid-diallo-fabric-data-engineer/)
[![GitHub](https://img.shields.io/badge/GitHub-abdoulhamiddiallo-181717?style=flat-square&logo=github)](https://github.com/abdoulhamiddiallo)

**Certifications Microsoft :** AI-102 Azure AI Engineer Associate · DP-100 Azure Data Scientist Associate · DP-600 Fabric Analytics Engineer Associate · DP-700 Fabric Data Engineer Associate · PL-300 Power BI Data Analyst Associate · AI-900 Azure AI Fundamentals · DP-900 Azure Data Fundamentals

<sub>Sources des données : Autorité bancaire européenne, 2025 EU-wide stress test, Figure 10 (eba.europa.eu) ; Banque centrale européenne, supervision bancaire, 2025 stress test, résultats individuels des banques hors échantillon EBA (bankingsupervision.europa.eu). Données consultées le 3 décembre 2026.</sub>

# Volume de traitement et volume de stockage du traitement des caractères

[English](../en/text-workload-measurements.md) · [العربية](../ar/text-workload-measurements.md) · [Español](../es/text-workload-measurements.md) · Français · [हिन्दी](../hi/text-workload-measurements.md) · [日本語](../ja/text-workload-measurements.md) · [한국어](../ko/text-workload-measurements.md) · [Português](../pt/text-workload-measurements.md) · [Русский](../ru/text-workload-measurements.md) · [简体中文](../zh-CN/text-workload-measurements.md)

Nous expliquons comment vérifier la quantité de traitement et la quantité de mémoire utilisées lors de la recherche, de la surveillance des occurrences, de la reconnaissance d'expressions régulières, ainsi que de la copie et de la colle. Le pilote de mesure génère une entrée contenant un historique long ou de nombreuses correspondances, puis affiche les cellules et les octets consultés, la quantité allouée, ainsi que le nombre maximal d'éléments dans la file d'attente des notifications. Pour connaître l'utilisation de l'API et des exemples de code courts, consultez [le guide sur les chaînes de caractères](./text.md).

## Fonctionnalité cible

Cible la reprise de la recherche de correspondance exacte, le premier balayage de la surveillance des occurrences et les notifications de modification, la reconnaissance par expression régulière, ainsi que la copie et le collage de chaînes de caractères. On compte les cellules et les octets traités, l'unité de travail de l'API publique et la quantité allouée, puis on vérifie les limites de volume de traitement et de volume conservé. Le temps écoulé n'est pas utilisé pour déterminer le succès ou l'échec des tests normaux.

## Mode d'exécution

Exécutez cela depuis le répertoire racine du dépôt. Pour l'environnement de compilation, consultez le [guide de compilation](./building.md).

```sh
make measure-text-workloads
```

Lancez chaque workload dans un processus distinct, et écrivez les lignes commençant par `MEASURE text workload=...` vers la sortie standard. Seul le compiler de mesure définit `BOXRIG_MEASURE_TEXT_WORKLOADS`. La bibliothèque normale n'inclut ni counter ni de branche de mesure. La configuration de compilation par défaut est `-O2 -g`, et ASan/UBSan ne sont pas activés. La création des entrées et le traitement de mesure sont consultables dans [measure_text_workloads.c](../../tests/measure_text_workloads.c), tandis que le compiler et les objets d'exécution peuvent être vérifiés dans [Makefile](../../Makefile).

La condition de mise à jour tout en conservant de nombreuses correspondances existantes peut être exécutée individuellement après le compiler.

```sh
build/text-measurement/measure_text_workloads recognizer-retained-matches
```

Dans les tests globaux, on utilise le `self-test` de ce pilote pour vérifier la cohérence entre le comptage et les résultats avec de petites entrées. Lorsque vous enregistrez les résultats, veuillez également consigner le commit concerné, l'entrée, les paramètres de compilation et l'environnement d'exécution.

## Entrée et indicateurs

| workload | Entrée/Objet |
| --- | --- |
| `maximum-scrollback` | 1 colonne, recherche d'incohérences avec un historique de défilement de 1 048 576 lignes |
| `long-soft-wrap` | recherche d'incohérences sur 1 ligne logique composée de 262 145 caractères `a` |
| `many-matches` | énumération de 65 536 lignes `hit` lors de la surveillance initiale |
| `continuous-output` | ajout de 256 lignes `hit` avant de parcourir les données initiales de 1 MiB |
| `large-copy-paste` | transmission d'un snapshot de 1 MiB en 16 fragments de 64 KiB |
| `recognizer-long-line` | Reconnaître 1,048,576 caractères `a` comme un seul élément avec `a+` |
| `recognizer-many-patterns` | Enregistrer 32 reconnaiseurs pour 4,096 caractères `a` |
| `recognizer-continuous-output` | Modifier alternativement la même ligne logique 4,096 fois entre `hit` et `miss` |
| `recognizer-off-viewport` | Reconnaître `target` situé au début de l'historique de défilement de 262,143 lignes |
| `recognizer-retained-matches` | Met à jour une autre ligne tout en conservant 1 024 correspondances existantes, et vérifie l'identifiant des correspondances |

La dernière condition est destinée à l'exécution individuelle, et `make measure-text-workloads` exécute les 9 premières conditions. Pour les 9 premières conditions, la capacité non concernée, telle que celle des images ou des notifications, est réduite à 0. Pour la capacité des événements, un nombre requis ainsi qu'une marge à la fin sont prévus, afin de distinguer la vérification de l'overflow de la mesure de la quantité conservée. Parmi celles-ci, les 4 conditions relatives au détecteur fixent la capacité de la ligne dirty à 1, et il est également vérifié que l'ensemble de l'historique des incohérences n'est pas conservé.

| Élément de sortie | Signification |
| --- | --- |
| `fragments`, `projected_bytes` | Nombre de fragments de ligne physique dans l'historique de défilement et dans l'affichage, nombre d'octets UTF-8 du texte logique concerné |
| `visited_cells`, `visited_bytes` | Quantité réellement visitée lors de l'hashage, de la projection, de la recherche et de la surveillance |
| `work_units`, `dispatches` | Quantité consommée à partir du budget public, nombre d'appels avec un budget de 4 096 |
| `recognizers`, `events`, `matches` | Reconnaiseurs enregistrés, événements extraits, nombre de correspondances |
| `input_bytes`, `paste_chunks` | Nombre d'octets d'entrée à traiter, nombre de fragments envoyés lors de la colle |
| `allocations`, `allocation_peak_bytes` | Nombre d'allocations sur l'intervalle de mesure, valeur maximale du nombre d'allocations simultanément actives ayant débuté durant cet intervalle |
| `peak_rss_kib` | RSS maximal sur la durée de vie du processus, y compris la construction de l'entrée |
| `event_queue_high_water`, `staging_queue_high_water` | Nombre maximal d'événements conservés simultanément dans les files d'événements publiées et en attente de surveillance |
| `recognizer_event_queue_high_water` | Nombre maximal d'éléments conservés dans la file d'événements de reconnaissance |
| `recognizer_prepare_steps`, `recognizer_unbudgeted_prepare_steps` | Nombre d'étapes des traitements de fin de ligne, UTF-8, de bordure et de préparation de la reconnaissance, dont le nombre non comptabilisé dans le budget |
| `recognizer_cursor_creations` | Nombre de fois où l'espace d'états de l'NFA a été nouvellement alloué |
| `recognizer_match_identity_comparisons` | Nombre de comparaisons effectuées entre les correspondances conservées et les identifiants |

Les éléments mesurés diffèrent selon la condition, et les éléments pour lesquels aucune valeur n'est définie sont fixés à 0. Par exemple, `recognizer-retained-matches` est une condition qui examine le maintien des identifiants et le nombre de comparaisons, et le RSS n'est pas mesuré.

## Comment lire la quantité de traitement et la quantité conservée

La recherche en correspondance exacte ne dispose pas d'index supplémentaire et poursuit un balayage linéaire avec budget. Même une longue ligne logique unique peut être traitée en plusieurs fois, et le total de la consommation ainsi que le nombre de reprises peuvent être consultés via `work_units` et `dispatches`. Le monitoring balaye un snapshot initial qui ne change pas, et conserve les événements futurs survenant pendant cette période avec une capacité fixe. Le hash du contenu est recalculé pour les lignes modifiées.

Le reconnaiseur intègre également dans le budget la recherche à la fin de ligne et les prétraitements UTF-8, et réutilise l'espace d'états de l'NFA. `recognizer_unbudgeted_prepare_steps` est un indicateur permettant de vérifier qu'aucun prétraitement n'a été omis du budget. `recognizer-retained-matches` vérifie également que les identifiants des correspondances des lignes qui n'ont pas été mises à jour sont conservés.

Lors de la copie, un snapshot contenant les données nécessaires est créé. Lors de la colle, celles-ci sont envoyées par morceaux vers une transaction existante. Même si `work_units` de cette condition vaut 0, cela ne signifie pas qu'aucune copie ni aucun envoi n'a eu lieu. Veuillez lire séparément les unités consommées par le traitement de reprise de la recherche, d'une part, et le nombre d'octets ou de fragments de la copie et de la colle, d'autre part.

La quantité allouée est comptée par l'encapsulant du lienseur. Dans les conditions de mesure qui commencent après la construction des données initiales, la quantité allouée de ces données n'est pas incluse dans `allocation_peak_bytes`. Comme le RSS inclut également les données initiales, les deux ont des plages de mesure différentes.

## Limites et API associées

Cette mesure permet de vérifier le volume de traitement, la quantité conservée et la cohérence des résultats pour l'entrée spécifiée et la configuration de capacité. RSS dépend également du système d'exploitation et de l'allocator. Ne l'interprétez pas comme un temps d'opération général ni comme une comparaison de vitesse avec d'autres terminaux.

Pour la spécification du budget et de la capacité, ainsi que pour la récupération des résultats, veuillez consulter [la documentation sur les chaînes de caractères](./text.md). Pour la méthode de gestion actuelle, veuillez consulter [la conception interne](./development/internals.md). La différence entre la version bêta de la conversion Unicode et les fonctionnalités publiées est expliquée dans [l'évaluation de la version bêta de la conversion de recherche](./search-capability-prototype.md).

[Table des matières du document](./index.md)

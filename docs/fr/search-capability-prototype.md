# Évaluation préliminaire de la conversion de recherche

[English](../en/search-capability-prototype.md) · [العربية](../ar/search-capability-prototype.md) · [Español](../es/search-capability-prototype.md) · Français · [हिन्दी](../hi/search-capability-prototype.md) · [日本語](../ja/search-capability-prototype.md) · [한국어](../ko/search-capability-prototype.md) · [Português](../pt/search-capability-prototype.md) · [Русский](../ru/search-capability-prototype.md) · [简体中文](../zh-CN/search-capability-prototype.md)

Cette page présente les résultats de l’évaluation du prototype qui ajoute la conversion de casse et la normalisation Unicode à la recherche de texte. Nous exposons d’abord la décision concernant son adoption. Nous en détaillons ensuite les motifs en examinant successivement les conversions, la correspondance avec les positions du texte d’origine, le débit et les expressions régulières. Pour les API de recherche et de reconnaissance disponibles, consultez le [guide du traitement de texte](./text.md).

## Objectif de l'évaluation et décision d'acceptation ou de rejet

Il s'agit d'un relevé évaluant si la conversion en majuscules/minuscules, la normalisation et les expressions régulières Unicode peuvent être ajoutées à une recherche dont la quantité de traitement et l'utilisation de la mémoire sont limitées. La recherche actuelle par correspondance exacte utilise une correspondance par octet UTF-8 et ne dispose ni de la fonction case folding ni des flags de normalisation.

Dans la version prototype, nous avons vérifié la correspondance après conversion ainsi que la restauration dans la plage de caractères d'origine. Toutefois, comme les conditions suivantes n'étaient pas remplies — interrompre et reprendre une seule conversion avec un volume de traitement entier, et maintenir l'allocation au sein de la bibliothèque externe dans les limites maximales — nous n'avons pas retenu l'ajout à la recherche de correspondance exacte.

## Différence entre les fonctionnalités de prototype et les fonctionnalités publiées

Le prototype se trouve dans [search_transform_prototype.c](../../tests/search_transform_prototype.c) et n'est pas lié à la bibliothèque de produit. UTF8PROC 2.12.0 et Unicode 18.0.0 sont utilisés de manière fixe, et la conversion de l'ensemble des 1 112 064 scalaires Unicode est également testée.

La reconnaissance d'expressions régulières ajoutée ultérieurement est une fonctionnalité publique distincte. Elle n'utilise pas un NFA doté d'un langage et d'un volume de traitement restreints, et ne repose pas sur une méthode consistant à ajouter des flags de recherche en correspondance exacte. Pour connaître la manière d'utiliser cette fonctionnalité actuellement, veuillez consulter [Récupération, sélection et recherche de chaînes de caractères](./text.md).

## Conversion en majuscules/minuscules et normalisation

| Conversion évaluée | Signification | Ne pas inclure |
| --- | --- | --- |
| pliage de cas par défaut | identification par défaut des majuscules et minuscules en Unicode | conversion et normalisation propres à la locale |
| NFC | décomposition et composition canoniques | mappage de compatibilité |
| cas sans distinction canonique | pliage de cas par défaut et composition canonique | conversion propre à la locale |

NFKC, suppression des accents et `UTF8PROC_IGNORE` ne sont pas concernés. Par exemple, NFC n'identifie pas `①` et `1` comme équivalents. Avec le fold par défaut, `İ` devient un point de jonction avec `i`, et ne correspond donc pas uniquement à l'`i` ASCII. La signification et les droits de propriété sont vérifiés en comparant avec [l'en-tête de la version fixe](https://github.com/JuliaStrings/utf8proc/blob/v2.12.0/utf8proc.h) et [l'API C officielle](https://juliastrings.github.io/utf8proc/doc/utf8proc_8h.html).

## Correspondance avec la position originale des caractères

Les limites d'éléments de notation originales et les limites de bytes après conversion jusqu'à la même position sont conservées dans deux tableaux. La plage originale n'est retournée que si le début et la fin de la correspondance figurent tous deux dans le tableau de correspondance.

| Chaîne de caractères originale | Chaîne de caractères de recherche/conversion | Résultat |
| --- | --- | --- |
| `Straße` | `STRASSE`, case fold | Correspondance. 0 à 7 octets d'origine |
| `ß` | `ss`, case fold | Correspondance. 0 à 2 octets d'origine |
| `ß` | `s`, case fold | Non correspondance car terminé en cours de conversion |
| `Cafe`＋U+0301 | `Café`, NFC | Correspondance. 0 à 6 octets d'origine |
| `E`＋U+0301 | `é`, canonical caseless | Correspondance. 0 à 3 octets d'origine |

Ces plages n'incluent pas le terminal. Pour les intégrer au produit, il est nécessaire de vérifier, à l'aide de NormalizationTest en version Unicode fixe et sur l'ensemble des frontières, que le résultat de la concaténation des conversions pour chaque caractère graphique correspond à la conversion de l'ensemble du document. Le succès d'un seul exemple représentatif ne suffit pas à finaliser le contrat de publication.

## Conditions de charge de traitement et de mémoire

L'UTF-8 source et converti font respectivement 65 536 octets, l'élément graphème transmis lors d'une seule conversion est de 4 096 octets, et les limites sont au maximum de 65 537 éléments. La limite supérieure de la quantité conservée est `65,537 + 2 × 65,537 × sizeof(size_t)`, soit 1 114 129 octets en 64 bits et 589 833 octets en 32 bits. En cas d'échec, aucun objet intermédiaire n'est retourné.

La sortie maximale obtenue en convertissant chaque scalaire individuellement était de 2 → 6 octets pour case fold sur U+0390, et de 4 → 12 octets pour NFC et canonical caseless sur U+1D160. Il s'agit de mesures réelles pour la version à données fixes, et ce seuil ne sera pas fixé comme limite supérieure pour les versions futures.

`utf8proc_map()` alloue en interne la quantité nécessaire et ne reçoit ni l'allocator du caller ni le hard limit avant l'allocation. Il n'existe pas non plus d'API de reprise qui retourne l'état intermédiaire d'un traitement unique. En raison de ces [conditions de l'API publique](https://github.com/JuliaStrings/utf8proc/blob/v2.12.0/utf8proc.h), il n'est pas possible de respecter le même contrat de volume de traitement et d'allocation que la recherche actuelle.

En cas de réexamen, nous concevons en premier lieu la conversion scalaire, le tri canonique, le curseur permettant de reprendre la synthèse à l'unité entière, le stockage de capacité fixe appartenant à l'appelant, ainsi que la prise en charge des limites d'origine. Il ne s'agit pas d'une modification qui se limite à ajouter uniquement le résultat de la conversion de la chaîne de caractères.

## expression régulière

La fonction [regexec](https://pubs.opengroup.org/onlinepubs/9799919799/functions/regexec.html) de POSIX n’a pas été retenue car l’API standard ne dispose pas de sujet avec longueur, ni d’arrêt/reprise, ni de limite pour la pile/mémoire allouée ou le volume de traitement, et elle ne permet pas non plus une implémentation commune avec Win32.

[PCRE2](https://www.pcre.org/current/doc/html/pcre2api.html) dispose d'un sujet avec longueur, de limites de match, de depth et de heap, ainsi que d'une interruption par callout. Toutefois, au lieu d'un curseur qui reprend depuis l'état interrompu, la recherche est relancée lors d'une nouvelle invocation. Avec le JIT, la signification des limites change également. La méthode consistant à passer une copie de tout le texte avec une limite ne correspond pas aux conditions de recherche permettant d'éviter la copie de l'intégralité de l'historique de défilement.

La fonctionnalité de reconnaissance actuelle utilise le Thompson NFA propre à boxrig. Les limites de state, de charge de traitement, de lignes logiques, de résultats et de snapshot, ainsi que l'événement pull, sont publiées. La recherche regex interactive avec rétroaction et retour arrière, la capture, le backreference, le lookaround, la normalisation et le case folding ne sont pas ajoutés.

## Méthode de révérification et sources

`make test` inclut les fonctionnalités de prototype, les garanties et les vérifications de tous les scalaires. Les connexions individuelles peuvent être vérifiées dans le [Makefile](../../Makefile) et les [tests de prototype](../../tests/test_search_transform_prototype.c). Il n'est pas nécessaire de lier le prototype à l'environnement de production pour l'essayer.

Pour les conditions externes des expressions régulières, veuillez vous référer aux [limites de PCRE2](https://www.pcre.org/current/doc/html/pcre2limits.html) et aux [limites de build et de ressources](https://www.pcre.org/current/doc/html/pcre2build.html). Pour la charge de traitement du reconnaiseur adopté, veuillez vous référer à la [mesure du traitement des caractères](./text-workload-measurements.md).

[Table des matières du document](./index.md)

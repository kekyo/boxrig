# Examiner la conception interne

[English](../../en/development/internals.md) · [العربية](../../ar/development/internals.md) · [Español](../../es/development/internals.md) · Français · [हिन्दी](../../hi/development/internals.md) · [日本語](../../ja/development/internals.md) · [한국어](../../ko/development/internals.md) · [Português](../../pt/development/internals.md) · [Русский](../../ru/development/internals.md) · [简体中文](../../zh-CN/development/internals.md)

Ce document est destiné aux développeurs modifiant boxrig afin qu'ils puissent identifier le module concerné par la modification ainsi que ses dépendances. Il explique les limites permettant de préserver l'indépendance du core, la gestion de l'état du terminal et des ressources de rendu, ainsi que les points de connexion entre les implémentations par environnement. Pour les rôles et les responsabilités que les applications utilisatrices doivent comprendre, veuillez consulter [Concepts de base](../architecture.md). Pour l'API publique, veuillez consulter [Index de l'API](../reference/api.md).

## Modules et direction des dépendances

Le core gère l'état du terminal et la séquence de contrôle, et ne possède pas les fenêtres, les PTY ni les polices du système d'exploitation. L'UI commune utilise l'API core publique, et les entrées ainsi que les renderers propres à chaque environnement se connectent à l'UI commune. La session relie le core à un transport non bloquant.

```text
application
  ├─ X11 / GTK / Wayland / Win32 ─ UI ─ core
  └─ POSIX / Win32 transport ─ session ─ core
```

Les types et les fonctions de utf8proc sont encapsulés dans core. L'UI commune et les implémentations spécifiques à l'environnement sont compilées sans `src/core` ni chemin d'inclusion de utf8proc. Cette frontière est vérifiée au moyen d'un test consistant à créer une UI personnalisée uniquement à partir des artefacts publics installés, ainsi que par la vérification des symboles non définis dans l'archive.

utf8proc pour le traitement Unicode, ainsi que libpng et zlib pour les images PNG, seront intégrés aux bibliothèques statiques de core. L'indépendance de core signifie qu'il est possible de gérer l'état du terminal sans se connecter aux fenêtres du système d'exploitation ni aux périphériques d'entrée/sortie. La manière d'inclure les sources dépendantes peut être consultée dans [Makefile](../../../Makefile), et leur traitement lors de la distribution dans [Conditions de distribution](../reference/distribution.md).

## Analyse et état du terminal

[parser.c](../../../src/core/parser.c) est une machine à états pour la séquence de bytes, tandis que [screen.c](../../../src/core/screen.c) gère l'écran, le curseur, les attributs, les marges et l'édition. Comme UTF-8 et les états intermédiaires de la séquence de contrôle sont conservés, on obtient le même résultat même si l'entrée est divisée en n'importe quel point.

Lors de la génération du terminal, les paramètres de capacité et de largeur des caractères sont spécifiés, et les dépassements de limite, la consommation partielle et l'attente d'envoi sont retournés comme résultats. La capacité de l'historique de défilement peut être modifiée même après la génération, et elle est distincte des paramètres définis au moment de la génération, tels que la largeur des caractères. OSC/DCS/APC sont traités comme des traitements dotés d'une limite supérieure et d'un terminateur. Une fois la lecture des spécifications inconnues ou invalides terminée, le traitement reprend l'analyse normale.

La segmentation en clusters de caractères et la largeur de colonne réelle sont gérées par le core, tandis que la police, le glyphe, le formatage, l'affichage bidirectionnel et la largeur en pixels sont gérés par l'UI et le renderer. Les textes en cours de composition de l'IME échangent également leur état après que l'UTF-8 et la réservation ont tous deux réussi, en utilisant l'API publique de mesure de caractères.

## Gestion des chaînes de caractères, des images et des informations de rendu

On distingue la ligne physique de l'écran de la ligne logique obtenue en combinant les lignes avec rebroussement. Le fait qu'une même position de caractère soit toujours référencée après suppression de l'historique de défilement, après division ou fusion de lignes, ou après redimensionnement, est déterminé par l'identifiant de ligne et la revision. Si la position conservée est devenue invalide, elle est STALE.

La projection, la sélection, la recherche, la surveillance et la reconnaissance du texte principal utilisent une position de caractère commune. La recherche reprend en limitant la quantité de traitement, et le premier balayage de la surveillance utilise un instantané non modifié. Les événements futurs pendant le balayage sont conservés avec une capacité fixe. Le recalcul du hash du contenu est limité aux lignes logiques modifiées, et les cellules de l'ensemble de l'historique ne sont pas relues à chaque fois.

La reconnaissance d'expressions régulières inclut également dans la charge de traitement la recherche jusqu'à la fin de ligne, le décodage UTF-8, la résolution des limites et la préparation de l'NFA. L'ensemble de l'historique de défilement sans correspondance n'est pas conservé comme correspondance actuelle. Pour connaître la méthode permettant d'examiner la charge de traitement et la quantité de données conservées, consultez [Mesure du traitement des caractères](../text-workload-measurements.md).

Le décodage et l’enregistrement des images sont traités comme une transaction. Aucune image valide n’est remplacée avant la réussite. Les ressources d’image et leur disposition sont séparées, et les zones nécessaires sont désactivées au moyen de la revision des ressources partagées et de l’ordre de rendu. Pour les animations, le frame courant est déterminé à partir d’une horloge à progression monotone croissante, et tous les frames en retard ne sont pas rendus.

## Ordre d'entrée, de requête hôte et d'envoi

L'adapter par environnement génère des clés logiques communes, des pointeurs et des saisies IME à partir des événements du système d'exploitation. Il détermine la destination des raccourcis, des sélections, des liens et des saisies vers les processus enfants, et n'envoie pas deux fois la même opération. Les événements d'envoi sont ajoutés de manière atomique. Si WOULD_BLOCK est activé, la même opération peut être réessayée.

Les requêtes hôte n’appellent pas les API du système d’exploitation pendant le feed. Elles sont extraites de la file à types. L’attente de la réponse OSC 52 comporte une frontière destinée à préserver l’ordre d’envoi, et les entrées clavier ultérieures ne devancent pas les précédentes. L’ordre ID de requête, consume et achèvement est vérifié, et l’achèvement n’est effectué qu’une seule fois.

Les notifications assemblent les fragments dans le core, déterminent les conditions d'affichage et la fréquence dans la policy, puis les envoient au système d'exploitation via le provider. Le dispatcher asynchrone retient les requêtes et effectue l'achèvement en une seule fois même en cas d'annulation ou de suppression. Les images externes sont également traitées par le hôte de la même manière.

## Gestion de l'interface utilisateur et des ressources de rendu

Le modèle synchronise les modifications de core. Chaque vue conserve ses propres décorations et son propre état de rendu. Une seule vue détermine le nombre de lignes et de colonnes du terminal et les dimensions des cellules utilisées par le protocole. Les vues supplémentaires ne modifient pas ces valeurs et refusent les configurations qui empêchent de recalculer la disposition.

Le traitement des frames distingue la modification du modèle, son placement, les ressources de rendu et la présentation. Lorsqu'il est possible de conserver l'écran final, seul present est réexécuté, et les caractères ne sont pas rasterisés à nouveau. Les candidats à la génération et les générations finalisées sont séparés, afin qu'un état incomplet ne soit pas finalisé en cas d'échec ou de retry.

Le contexte GL, le dispositif D3D, ainsi que la durée de vie et la génération de la destination de sortie constituent les conditions d'expiration des ressources de rendu. Aucune commande de libération n'est émise vers un contexte perdu. Les ressources nécessaires à la restauration sont recréées. La perte de dispositif n'est pas confondue avec une attente temporaire d'envoi ou un état non alloué.

## Points de connexion des implémentations par environnement

| Implémentation | Ce qui est possédé et points de connexion |
| --- | --- |
| Composant X11/Win32 | Sous-fenêtre ou emprunteur, adaptateur d'entrée, renderer. L'application possèdu parent, la boucle d'événements et le processus |
| Widget GTK | Disposition GTK et connexion au frame. Arrêt du callback lors de la destruction. L'application libère ultérieurement le modèle et le terminal empruntés |
| Wayland natif | Subsurface asynchrone et buffer de rendu. Lecture/flush du display, rôle de parent et commit sont du côté de l'application |
| session POSIX | Renvoie à l'application les conditions d'attente des fd non bloquants |
| session Win32 | Connecte le pipe ConPTY synchronisé à un traitement d'écriture et de lecture dédié. C'est le thread d'application qui effectue le dispatch qui modifie l'état du terminal |

Lorsque la cible de rendu est prêtée par l’application, les dimensions de la cible entière et la zone d’affichage du composant sont distinctes. Le composant soustrait les coordonnées de l’origine de cette zone à celles du pointeur et les ajoute à la position des candidats de l’IME. La saisie et le rendu restent donc alignés même si l’origine est décalée. Le composant ne déduit la largeur de la barre de défilement qu’une seule fois.

Lors de la destruction, le callback natif est arrêté, puis les références au presse-papiers, à l'IME et au rendu en attente sont interrompues avant que les ressources détenues ne soient libérées. Le display, le parent, le modèle et le terminal appartenant au caller ne sont pas supprimés du component. Les conditions communes à chaque implémentation sont vérifiées à l'aide de la [frontend fixture](../../../tests/frontend_component_fixture.c) et de la [matrice de correspondance](../../../tests/frontend_conformance_matrix.def) communes.

## Documents à vérifier lors des modifications

Lorsque vous modifiez l'API publique, consultez l'en-tête concerné dans [l'index de l'API](../reference/api.md), puis comparez-le avec l'implémentation actuelle et les tests fonctionnels. Pour les contraintes de la conversion de recherche et les différences avec les fonctionnalités publiques, reportez-vous à [l'évaluation du prototype](../search-capability-prototype.md). Pour les modalités de vérification après modification, reportez-vous aux [procédures de test](./testing.md).

Veuillez aligner la description de l'en-tête public, les exemples d'utilisation du document et le comportement attendu des tests sur l'API modifiée.

[Table des matières du document](../index.md)

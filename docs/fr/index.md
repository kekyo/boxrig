# Documentation de boxrig

[English](../en/index.md) · [العربية](../ar/index.md) · [Español](../es/index.md) · Français · [हिन्दी](../hi/index.md) · [日本語](../ja/index.md) · [한국어](../ko/index.md) · [Português](../pt/index.md) · [Русский](../ru/index.md) · [简体中文](../zh-CN/index.md)

boxrig est une bibliothèque en C99 qui permet d’intégrer un terminal à une application. Le [README](../../README_fr.md) présente les fonctionnalités, des captures d’écran et de courts exemples d’utilisation de boxrig UI et de boxrig core. Ce sommaire regroupe les guides par fonctionnalité et par environnement ainsi que les spécifications prises en charge.

## Premiers pas

Utilisez boxrig UI pour intégrer un terminal à une fenêtre existante. Choisissez boxrig core pour gérer le rendu vous-même ou travailler sans écran. Après avoir vérifié le résultat des exemples du [guide de démarrage](./getting-started.md), vous pourrez créer une petite application en suivant un tutoriel.

| Document | Contenu |
| --- | --- |
| [README](../../README_fr.md) | Ce que boxrig permet de faire et exemples de code courts |
| [Premiers pas](./getting-started.md) | Étapes pour choisir une configuration et exécuter les exemples |
| [compiler et installer](./building.md) | Préparation des sources, dépendances, SDK et liens |
| [Ajuster les fonctionnalités et la taille du core](./core-features.md) | Fonctionnalités disponibles lors du compilage, ainsi que la taille du code et l'utilisation de la mémoire selon la configuration |
| [Concepts de base](./architecture.md) | Rôles du core, de l'UI, de la communication et de l'application |

## Ajouter des fonctionnalités

Même sans écran, boxrig core permet d’extraire et de rechercher du texte et de configurer l’envoi et la réception des données. boxrig UI gère les polices, l’arrière-plan, les méthodes de saisie et l’affichage de la sélection. Chaque guide présente les fonctionnalités et des exemples de code avant d’aborder la configuration et les prérequis.

| Document | Contenu |
| --- | --- |
| [Paramètres d’envoi/réception](./terminal-io.md) | Retour à la ligne, séquence d’octets à envoyer pour les touches, encodage des caractères |
| [Utiliser un convertisseur d’encodage des caractères externe](./encoding-hooks.md) | Sélection de la plage de conversion, exemples d’enregistrement C99, journal, octets bruts, basculement pendant la connexion |
| [Récupération, sélection et recherche de chaînes de caractères](./text.md) | Récupération du texte principal, recherche exacte, surveillance, reconnaissance |
| [Conformité d’une chaîne de caractères arbitraire avec des expressions régulières](./regex.md) | Conformité UTF-8 sans terminal, diagnostic, exécution par segmentation |
| [Saisie et IME](./input-ime.md) | texte en cours de composition, suggestions, édition de documents appartenant à l’application |
| [Polices et disposition](./fonts-and-layout.md) | Polices, taille du texte, DPI, nombre de lignes et de colonnes |
| [Intégration avec l'hôte](./host-integration.md) | Titre, presse-papiers, notifications, images externes |
| [Arrière-plan](./background.md) | Couleur d'arrière-plan, image, transparence, effet d'arrière-plan du système d'exploitation |
| [Correction des couleurs d'affichage](./color-filters.md) | Modification des couleurs par vue |
| [Curseur et sélection](./decorations.md) | Paramètres de forme et d'apparence |
| [Clignotement](./blinking.md) | Clignotement des caractères et du curseur |
| [Barre de défilement](./scrollbars.md) | Barre standard et barre côté application |

## Intégrer boxrig à une application

Le [tutoriel de boxrig UI](./step-by-step/step-by-step-ui.md) vous guide dans la création d’un terminal en commençant par l’affichage d’une chaîne fixe. Si vous souhaitez aussi assurer le rendu, suivez le [tutoriel de boxrig core](./step-by-step/step-by-step-core.md).

[boxrig_term](./boxrig_term.md) est un exemple de terminal qui associe l’affichage et la saisie propres à chaque plateforme à la communication avec un shell. Essayez-le, puis consultez son code source pour voir comment intégrer ces fonctions à votre application.

| Document | Contenu |
| --- | --- |
| [Session de communication](./sessions.md) | Envoi et réception via PTY ou un canal de communication personnalisé, attente, terminaison |
| [X11](./platforms/x11.md) | Connexion à la fenêtre parente et au cycle d'événements |
| [GTK 3/4](./platforms/gtk.md) | Disposition des widgets et traitement des frames |
| [native Wayland](./platforms/wayland.md) | Surface enfant, attente d'événements, commit du parent |
| [Win32](./platforms/win32.md) | Fenêtre enfant, messages, DPI |
| [Terminal de LovyanGFX](./platforms/lovyangfx.md) | Intégration avec Arduino et ESP-IDF, sélection de la version Compact et de la version VT, configuration des glyphes et des entrées/sorties |
| [ESP-WROVER-KIT et notcurses-demo](./platforms/wrover-notcurses.md) | Relais bidirectionnel des données entre Linux et ESP32, comparaison de la réponse du terminal avec celle de la version PC |
| [Modes de rendu](./renderers.md) | Rendu standard, OpenGL, cible de rendu propriétaire |
| [Composant Direct3D 11](./d3d11-component.md) | Sous-fenêtre Win32 dessinée sur le GPU |
| [Rendureur Direct3D 11](./d3d11-renderer.md) | Sortie vers une texture propriétaire de l'application |

## Consulter les spécifications

La page [Compatibilité](./compatibility.md) détaille les séquences de contrôle et les plateformes prises en charge. L’outil [boxrig_emitter](./boxrig_emitter.md) produit des séquences de contrôle pour vos essais.

| Document | Contenu |
| --- | --- |
| [Séquence de contrôle](./reference/terminal-sequences.md) | Séquence de contrôle, requête et protocole d'entrée acceptés |
| [Spécifications d'image](./reference/graphics.md) | Transfert, placement, taille et réponse des Kitty graphics |
| [Compatibilité par environnement](./reference/platform-support.md) | Conditions telles que le système d'exploitation, le rendu, l'IME et les notifications, ainsi que la portée de la validation |
| [Index de l'API](./reference/api.md) | En-têtes publics à choisir selon l'usage |
| [Conditions de distribution](./reference/distribution.md) | Composition du SDK, dépendances au moment de l'exécution, fichiers joints et licence |
| [README pour le paquet de distribution](../../README_pack.md) | Comment exécuter le premier exemple à partir du SDK |

## Développement et tests de boxrig

| Document | Contenu |
| --- | --- |
| [Procédure de test](./development/testing.md) | Vérification globale, par fonction, du SDK, de la GUI et du matériel réel |
| [Conception interne](./development/internals.md) | Gestion des modules, de l'état, de l'ordre d'envoi et des ressources de rendu |
| [Mesure du traitement des caractères](./text-workload-measurements.md) | Charge de traitement et mémoire tampon pour la recherche, la surveillance, la reconnaissance et la copie |
| [Évaluation d'un prototype de conversion de recherche](./search-capability-prototype.md) | Adoption ou non de la conversion Unicode et différences avec les fonctionnalités publiées |

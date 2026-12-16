# Documentation boxrig

[English](../en/index.md) · [日本語](../ja/index.md)

boxrig est une bibliothèque C99 destinée à intégrer des fonctionnalités de terminal dans des applications. Dans [README](../../README_fr.md), après les fonctionnalités et les exemples d'affichage, sont présentés de courts exemples d'implémentation de l'UI et du core. À partir de cette table des matières, vous pouvez passer au guide des fonctionnalités que vous souhaitez utiliser, aux procédures d'intégration selon l'environnement, ainsi qu'aux spécifications détaillées prises en charge.

## Première utilisation

Lorsque vous intégrez dans une fenêtre existante, utilisez boxrig UI ; lorsque vous implémentez vous-même le rendu ou pour des traitements qui n'utilisent pas l'écran, utilisez boxrig core. Après avoir vérifié le résultat d'exécution dans [Premiers pas](./getting-started.md), vous pouvez créer une petite application étape par étape.

| Document | Contenu |
| --- | --- |
| [README](../../README_fr.md) | Ce que boxrig permet de faire et exemples de code courts |
| [Premiers pas](./getting-started.md) | Étapes pour choisir une configuration et exécuter les exemples |
| [compiler et installer](./building.md) | Préparation des sources, dépendances, SDK et liens |
| [Ajuster les fonctionnalités et la taille du core](./core-features.md) | Fonctionnalités disponibles lors du compilage, ainsi que la taille du code et l'utilisation de la mémoire selon la configuration |
| [Concepts de base](./architecture.md) | Rôles du core, de l'UI, de la communication et de l'application |

## Ajouter une fonctionnalité

L'obtention et la recherche de chaînes de caractères, ainsi que la configuration de l'envoi et de la réception, peuvent également être utilisées avec boxrig core, qui ne fait pas appel à un écran. L'affichage des polices, de l'arrière-plan, de l'IME et de la sélection est géré par boxrig UI. Dans chaque guide, les fonctionnalités disponibles et les exemples de code sont présentés en premier, puis les paramètres et conditions sont expliqués.

| Documentation | Ce que l'on comprend |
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

## Intégration dans une application

Dans le [guide pas à pas pour l'UI](./step-by-step/step-by-step-ui.md), vous créez un terminal en commençant par afficher une chaîne de caractères fixe. Si vous implémentez vous-même le rendu, veuillez utiliser le [guide pas à pas pour le core](./step-by-step/step-by-step-core.md).

[boxrig_term](./boxrig_term.md) est un exemple de code d'implémentation de terminal qui combine l'affichage, l'entrée et la communication avec le shell pour chaque environnement. Vous pouvez tester l'affichage et les opérations, et consulter dans le code la logique de connexion à l'application.

| Documentation | Ce que l'on comprend |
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

À partir de [état de prise en charge](./compatibility.md), vous pouvez consulter la prise en charge par séquence de contrôle et par environnement. [boxrig_emitter](./boxrig_emitter.md) est un outil qui génère une séquence de contrôle à des fins de vérification.

| Documentation | Ce que l'on comprend |
| --- | --- |
| [Séquence de contrôle](./reference/terminal-sequences.md) | Séquence de contrôle, requête et protocole d'entrée acceptés |
| [Spécifications d'image](./reference/graphics.md) | Transfert, placement, taille et réponse des Kitty graphics |
| [Compatibilité par environnement](./reference/platform-support.md) | Conditions telles que le système d'exploitation, le rendu, l'IME et les notifications, ainsi que la portée de la validation |
| [Index de l'API](./reference/api.md) | En-têtes publics à choisir selon l'usage |
| [Conditions de distribution](./reference/distribution.md) | Composition du SDK, dépendances au moment de l'exécution, fichiers joints et licence |
| [README pour le paquet de distribution](../../README_pack.md) | Comment exécuter le premier exemple à partir du SDK |

## Développement et validation de boxrig

| Documentation | Ce que l'on comprend |
| --- | --- |
| [Procédure de test](./development/testing.md) | Vérification globale, par fonction, du SDK, de la GUI et du matériel réel |
| [Conception interne](./development/internals.md) | Gestion des modules, de l'état, de l'ordre d'envoi et des ressources de rendu |
| [Mesure du traitement des caractères](./text-workload-measurements.md) | Charge de traitement et mémoire tampon pour la recherche, la surveillance, la reconnaissance et la copie |
| [Évaluation d'un prototype de conversion de recherche](./search-capability-prototype.md) | Adoption ou non de la conversion Unicode et différences avec les fonctionnalités publiées |

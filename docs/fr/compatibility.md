# État de prise en charge

[English](../en/compatibility.md) · [العربية](../ar/compatibility.md) · [Español](../es/compatibility.md) · Français · [हिन्दी](../hi/compatibility.md) · [日本語](../ja/compatibility.md) · [한국어](../ko/compatibility.md) · [Português](../pt/compatibility.md) · [Русский](../ru/compatibility.md) · [简体中文](../zh-CN/compatibility.md)

Aperçu des [fonctionnalités de README](../../README_fr.md#fonctionnalités), destiné à vérifier la portée d'utilisation et la configuration requise. La séquence de contrôle des caractères et des images est interprétée par boxrig core, et l'affichage ainsi que l'entrée peuvent être intégrés via boxrig UI. Veuillez d'abord consulter l'aperçu des fonctionnalités, puis passer aux conditions de l'environnement d'utilisation. Les détails sur la séquence de contrôle, les exigences minimales du système d'exploitation et l'environnement de validation sont résumés dans les références à la fin.

## Comment lire le tableau de correspondance

« Prise en charge » désigne les fonctionnalités traitées par l'API publique ou par l'implémentation fournie. Les conditions d'utilisation varient en fonction du système d'exploitation, du mode de rendu, de la méthode d'entrée et de la connexion côté application. Les conditions minimales au niveau du code et l'environnement vérifié par exécution ne sont pas identiques.

## Aperçu des fonctionnalités du terminal

L'obtention et la recherche de chaînes de caractères, ainsi que la conversion vers une colonne d'entrée, peuvent être utilisées même avec le core uniquement. Pour l'affichage via des polices, ainsi que pour la mise en forme du texte en cours de composition, des suggestions et d'une sélection, on utilise l'UI. La communication avec le shell, ainsi que les opérations système telles que les titres et les notifications, sont établies côté application.

| Utilisation | Contenu correspondant | Détails |
| --- | --- | --- |
| Caractères et contrôle | UTF-8, caractères combinés, émoticônes, couleurs ANSI, couleurs RGB, décorations, clignotement, écran et historique de défilement | [séquence de contrôle](./reference/terminal-sequences.md) |
| Entrée | Configuration du saut de ligne, configuration des touches, clavier Kitty, collage, souris, focus | [configuration envoi/réception](./terminal-io.md) |
| Utilisation du texte | Capture d'écran, sélection, recherche exacte, surveillance des occurrences, reconnaissance d'expressions régulières sur une plage limitée | [chaîne de caractères](./text.md) |
| Images | Images fixes des Kitty graphics, disposition, transfert externe, animation | [spécifications des images](./reference/graphics.md) |
| Intégration avec l'hôte | Titre, lien, presse-papiers, notifications, requête d'images externes | [Intégration avec l'hôte](./host-integration.md) |
| Apparence | Polices, agrandissement, arrière-plan, transparence, correction des couleurs, curseur et sélection | [Sommaire de la documentation](./index.md) |

## Différences par environnement

[boxrig UI pour LovyanGFX](./platforms/lovyangfx.md) peut être utilisé avec Arduino et ESP-IDF. La version Compact prend en charge l'affichage ASCII et en 16 couleurs, tandis que la version VT prend en charge UTF-8, la spécification RGB, ainsi que les réponses et les entrées du terminal. La largeur des caractères et la plage de glyphes pouvant être affichés avec la police intégrée sont distinctes. L'appareil testé sur le matériel réel est l'ESP-WROVER-KIT équipé d'un ILI9341. Le tableau de compatibilité des fonctionnalités de bureau ci-dessous ne s'applique pas à la version embarquée.

L'UI peut être intégrée à X11, GTK 3, GTK 4, Wayland natif et Win32. En plus du rendu standard, vous pouvez choisir n'importe quel OpenGL ainsi que Direct3D 11 pour Windows. Si vous n'utilisez que le core, les fenêtres et les bibliothèques de rendu ne sont pas nécessaires.

Les effets d'arrière-plan, la fenêtre de suggestions, le presse-papiers et l'accessibilité dépendent également des fonctionnalités du système d'exploitation. Veuillez vérifier les conditions d'utilisation dans le [tableau de compatibilité par environnement](./reference/platform-support.md).

## Chaîne de caractères périphérique de l'IME et édition synchronisée

Prend en charge l'affichage de texte en cours de composition ainsi que l'envoi de caractères confirmés par un IME normal. Lorsqu'une application enregistre un document modifié, il est également possible de consulter des chaînes de caractères adjacentes et d'effectuer une édition synchronisée.

Une connexion qui se contente de transmettre une chaîne de caractères périphérique est différente d'une connexion dont le propriétaire peut confirmer une requête d'édition. Sous GTK 3/4, Wayland natif et XIM, lorsqu'un propriétaire d'édition est connecté, la suppression et la confirmation du document ne sont exécutées qu'une seule fois. Sous Win32, les documents périphériques et la retransformation sont gérés, mais la confirmation normale de l'IME continue d'être envoyée au PTY. Le simple fait d'avoir des fonctions de configuration communes ne signifie pas que le parcours d'édition soit identique dans tous les environnements.

[Entrée et IME](./input-ime.md) décrit la procédure de connexion, et [Compatibilité par environnement](./reference/platform-support.md#ime--notifications--presse-papiers--accessibilité) indique les conditions propres à chaque méthode d'entrée.

## Exigences minimales par couche pour Windows

La partie fondamentale de la communication avec le core, le rendu des caractères, le rendu GPU et la version de Windows requise diffèrent selon ConPTY. Le fait de pouvoir lier le core pour des systèmes d'exploitation anciens ne signifie pas pour autant que l'ensemble de la démo de terminal fonctionnera.

La partie de base i686 du SDK est basée sur Windows 2000, et celle amd64 sur Windows XP x64. L'UI standard nécessite DirectWrite, et D3D11 nécessite Direct2D 1.1, etc. Le ConPTY fourni avec le système d'exploitation est disponible à partir de Windows 10 1809. Pour les détails sur les versions et la portée des vérifications, consultez [Conditions par couche de Windows](./reference/platform-support.md#conditions-hiérarchiques-sous-windows).

<a id="osc-99-desktop-notification"></a>

## Gestion des notifications

Analyse le titre, le corps, les identifiants, les conditions d'affichage et le niveau d'urgence d'OSC 99. Le terminal associé se connecte au fournisseur de notifications dans les 5 environnements au total, mais refuse par défaut l'affichage. L'autorisation n'est accordée que si l'application est lancée avec `BOXRIG_ALLOW_NOTIFICATIONS=1`, et la fréquence est également limitée.

La demande de capacité d'analyse des notifications ne représente pas l'autorisation d'affichage du système d'exploitation. Pour plus de détails, veuillez consulter [séquence de contrôle](./reference/terminal-sequences.md#notifications-osc-99) et [prise en charge par environnement](./reference/platform-support.md).

## Non pris en charge

Les images de sixel et d'iTerm2 ne sont pas prises en charge pour l'impression. GTK 3/4 propose, en plus du role du terminal, une publication du texte par défaut désactivée. Lorsqu'elle est activée, il est possible d'obtenir auprès des technologies d'assistance le texte affiché, le curseur, la sélection, les attributs des caractères et les notifications de modification. GTK 4 ne fournit ni l'obtention des coordonnées du texte, ni les modifications de curseur et de sélection provenant des technologies d'assistance. Pour la méthode de configuration et la portée, consultez [GTK](./platforms/gtk.md#récupérer-le-texte-à-partir-des-technologies-de-support).

La reconnaissance d'expressions régulières est soumise à des contraintes de syntaxe et de charge de traitement. Pour les recherches par correspondance exacte, il n'existe pas d'options de recherche telles que le cas folding Unicode ni la normalisation. Les [versions bêta de conversion de recherche](./search-capability-prototype.md) antérieures ne sont pas considérées comme des fonctionnalités publiques.

## Guide vers les spécifications détaillées

| Ce que je souhaite vérifier | Documentation |
| --- | --- |
| Séquence de contrôle reçue, réponse, touche d'envoi | [Séquence de contrôle](./reference/terminal-sequences.md) |
| Format d'image, disposition, transfert, capacité | [Spécifications d'image](./reference/graphics.md) |
| OS,IME, conditions de rendu et portée de validation | [Compatibilité par environnement](./reference/platform-support.md) |
| En-tête public adapté à l'usage | [Index de l'API](./reference/api.md) |
| Pièces jointes, dépendances au moment de l'exécution, licence | [Conditions de distribution](./reference/distribution.md) |

[Table des matières du document](./index.md)

# Séquence de contrôle et protocole d'entrée

[English](../../en/reference/terminal-sequences.md) · [العربية](../../ar/reference/terminal-sequences.md) · [Español](../../es/reference/terminal-sequences.md) · Français · [हिन्दी](../../hi/reference/terminal-sequences.md) · [日本語](../../ja/reference/terminal-sequences.md) · [한국어](../../ko/reference/terminal-sequences.md) · [Português](../../pt/reference/terminal-sequences.md) · [Русский](../../ru/reference/terminal-sequences.md) · [简体中文](../../zh-CN/reference/terminal-sequences.md)

Des opérations telles que rendre les caractères rouges, déplacer le curseur ou changer d'écran peuvent être spécifiées au moyen de séquences de contrôle envoyées au terminal. Le tableau suivant indique les séquences de contrôle interprétées par le core par défaut, ainsi que les séquences d'octets renvoyées en fonction des entrées ou des requêtes. Si `BOXRIG_FEATURE_EXTENDED_VT=0` est sélectionné, vous pouvez utiliser les séquences de contrôle destinées à l'affichage des journaux. [Séquences de contrôle utilisables dans les journaux](../core-features.md#séquence-de-contrôle-utilisable-dans-les-journaux)

Par exemple, dans [l'exemple d'affichage des caractères rouges du README](../../../README_fr.md#ajouter-un-terminal-à-une-application), l'indication de couleur via SGR est utilisée. Pour tester l'affichage avec une sortie courte, consultez [boxrig_emitter](../boxrig_emitter.md). Pour définir les sauts de ligne et l'encodage des caractères depuis l'API, consultez [Paramètres d'envoi et de réception](../terminal-io.md).

## Profils pris en charge et notation

boxrig s’appuie sur ECMA-48, DEC VT et xterm et prend en charge les extensions de Kitty indiquées dans les tableaux. L’implémentation de ces spécifications est partielle. Si vous avez besoin d’une séquence qui ne figure pas dans les tableaux, vérifiez sa prise en charge dans l’API publique et les tests.

| Notation | Chaîne de bytes / signification |
| --- | --- |
| ESC | `0x1b` |
| CSI | `ESC [` |
| OSC | `ESC ]` |
| DCS | `ESC P` |
| APC | `ESC _` |
| ST | `ESC \` |
| Ps, Pm | paramètre numérique, colonne de paramètres |

La séquence de contrôle est constituée d'espaces dans la colonne. Toutefois, le SP de `CSI Ps SP q` correspond à un octet d'espace réel. Les coordonnées de la séquence de contrôle commencent généralement à 1, tandis que les lignes et colonnes de l'API C commencent à 0. Les sources de la spécification sont [la séquence de contrôle de xterm](https://invisible-island.net/xterm/ctlseqs/ctlseqs.html), [le clavier Kitty](https://sw.kovidgoyal.net/kitty/keyboard-protocol/) et [les notifications de bureau Kitty](https://sw.kovidgoyal.net/kitty/desktop-notifications/).

## Caractères et C0

Par défaut, UTF-8 est interprété séquentiellement. Les caractères reçus par tronçons sont conservés jusqu’à la prochaine entrée, et les colonnes invalides sont traitées comme des caractères de remplacement. Les caractères de jonction et les emojis sont conservés par cluster de caractères, avec une limite de 4 096 octets par cluster. Pour la largeur ambiguë, vous pouvez choisir 1 colonne, 2 colonnes, ou le nombre de colonnes basé sur la largeur d’espacement du police. Pour les paramètres et le traitement de l’alignement au centre, consultez [Polices et disposition des caractères](../fonts-and-layout.md). Les paramètres de compatibilité sont décrits dans [Paramètres d’envoi et de réception](../terminal-io.md), et le formatage par police dans [Polices et disposition](../fonts-and-layout.md).

| Entrée | Comportement / Conditions |
| --- | --- |
| BEL | Signaler la sonnerie en tant qu'événement hôte |
| BS | Remonter le curseur d'une colonne. Ne pas effacer les caractères |
| HT | Se déplacer à la position du tab suivant |
| LF, VT, FF | Retour à la ligne. La présence de CR dépend des paramètres de retour à la ligne reçus et du mode |
| CR | Se déplacer au début de la ligne |
| SO, SI | Changer pour l'ensemble de caractères G1, G0 |
| CAN, SUB | Interrompre la séquence de contrôle en cours d'analyse et revenir à l'entrée normale |

## ESC et CSI

| Spécification | Comportement | Condition |
| --- | --- | --- |
| `ESC 7`, `ESC 8` | Sauvegarder et restaurer le curseur et les attributs | y compris les états tels que l'origine et le retour à la ligne |
| `ESC D`, `ESC E`, `ESC M` | Se déplacer vers le bas, passer à la ligne suivante, se déplacer dans la direction opposée | avec défilement si nécessaire |
| `ESC H` | Définir la position du tab | colonne actuelle |
| `ESC ( 0`, `ESC ) 0` | Définir l'ensemble de caractères spéciaux DEC sur G0 et G1 | sélectionné avec SO/SI |
| `ESC ( B`, `ESC ) B` | Définir l'ASCII sur G0 et G1 | même que ci-dessus |
| `ESC =`, `ESC >` | Mode application/normal du pavé numérique | Appliqué à la touche d'envoi |
| `ESC c` | Réinitialiser le terminal | RIS |
| `CSI Ps A/B/C/D` | Se déplacer vers le haut, le bas, la droite, la gauche | La valeur par défaut et 0 valent 1 |
| `CSI Ps E/F/G/d` | Ligne suivante, ligne précédente, colonne absolue, ligne absolue | La valeur par défaut et 0 valent 1 |
| `CSI row ; col H/f` | Se déplacer vers une ligne et une colonne | Mode origine et marge prises en compte |
| `CSI Ps @/P/X` | Insertion, suppression et effacement de caractères | Ne pas fragmenter les caractères larges |
| `CSI Ps L/M` | Insertion et suppression de lignes | Dans la zone de défilement |
| `CSI Ps S/T`, `CSI Ps ^` | Défiler vers le haut et vers le bas | `^` aussi vers le bas |
| `CSI Ps b` | Répéter le caractère précédent | REP |
| `CSI 0 g`, `CSI 3 g` | Annuler la position actuelle et tous les tabulations | TBC |
| `CSI Ps J`, `CSI Ps K` | Effacer l'écran et les lignes | 0 = arrière, 1 = avant, 2 = tout. `CSI 3 J` efface l'historique de défilement |
| `CSI ? Ps J/K` | Effacer les cellules non protégées | Suppression sélective |
| `CSI top ; bottom r` | Définir les marges supérieure et inférieure | Les plages invalides ne sont pas prises en compte |
| `CSI left ; right s` | Définir les marges gauche et droite | Lorsque le mode 69 est actif |
| `CSI s`, `CSI u` | Sauvegarder/restaurer le curseur | `s` lorsque le mode de marge gauche/droite est désactivé |
| `CSI ! p` | Réinitialisation logicielle | DECSTR |
| `CSI Ps " q` | Configuration de la protection des cellules | Actif avec 1, désactivé avec 0/2 |
| `CSI 22 ; Ps t`, `CSI 23 ; Ps t` | Demande de sauvegarde/restauration du titre | 0 pour les deux, 1 pour l'icône, 2 pour la fenêtre. Enregistrement sur l’hôte |
| `CSI 8 ; rows ; columns t` | [Demande à l'hôte de modification du nombre de lignes et de colonnes](../host-integration.md#gestion-de-la-demande-de-modification-du-nombre-de-lignes-et-de-colonnes) | Omission de chaque axe conservée, 0 pour les dimensions d'affichage. L'hôte détermine l'autorisation et les dimensions réelles |

Les commandes `CSI 0/4/5 i` de contrôle d'imprimante ainsi que le verrouillage/déverrouillage de la mémoire sont acceptées sans qu'aucune action ne soit effectuée. En cas de spécification inconnue, le terminal retourne à l'affichage normal des caractères après avoir lu le terminal.

## Mode, écran, défilement

Le mode normal est activé/désactivé avec `CSI Ps h/l`, et le mode privé DEC avec `CSI ? Ps h/l`.

| Mode | Comportement visible par l'utilisateur |
| --- | --- |
| 4, 20 | Mode d'insertion, de saut de ligne |
| ?1, ?66 | Mode application des touches de curseur et du pavé numérique |
| ?5, ?6, ?7 | Inversion d'écran, déplacement avec les marges comme origine, saut automatique de ligne |
| ?12, ?25 | Clignotement du curseur, affichage |
| ?47, ?1047, ?1048, ?1049 | écran alternatif, basculement avec effacement, sauvegarde du curseur, sauvegarde et basculement d'écran |
| ?69 | Marges gauche et droite |
| ?9, ?1000, ?1002, ?1003 | Suivi de la souris pour X10, boutons, glisser et déplacer sur toute la surface. Mutuellement exclusifs |
| ?1004 | Transfert du focus |
| ?1006, ?1016 | Coordonnées de cellule de SGR, coordonnées physiques en pixels. Mutuellement exclusifs |
| ?1007 | Conversion de la molette en touches de déplacement du curseur haut/bas sur l'écran alternatif |
| ?1034 | Meta 8 bits |
| ?2004 | collage entre crochets |
| ?2026 | mise à jour synchronisée |

1007 est désactivé par défaut. Sur un écran alternatif où le suivi de la souris est désactivé, il convertit une seule étape de la molette verticale en touches Haut et Bas, et applique DECCKM. Cette conversion n'utilise ni le clavier Kitty ni des configurations de touches personnalisées. Elle est conservée lors du reset logiciel et du changement d'écran, et annulée avec RIS.

Même pendant la mise à jour synchronisée, l'analyse des entrées se poursuit, et l'interface utilisateur affiche l'écran définitivement validé en dernier. Si cela n'est pas annulé, la récupération a lieu après 1 000 ms depuis le début. La réinitialisation ou le redimensionnement n'allonge pas le délai. L'approvisionnement de l'horloge et le traitement des frames utilisent la même base d'animation que le [clignotement](../blinking.md).

L'historique de défilement de l'écran principal et le contenu de l'écran alternatif sont indépendants. Seul le défilement vers le haut depuis le haut de l'écran, sur toute la largeur de l'écran principal, fait enregistrer cette ligne dans l'historique de défilement. Il en va de même lorsque le bas de la zone de défilement se trouve au-dessus du pied de page fixe. Le défilement dans une zone ne comprenant pas le haut de l'écran, dans une partie seulement de la zone de gauche ou de droite, ou sur l'écran alternatif n'augmente pas l'historique de défilement. Lors du redimensionnement, le texte principal est réorganisé à l'aide des informations de rebroussement.
Pour les API traitant de l'historique de défilement, de la sélection et de la position des lignes logiques, veuillez consulter [Récupération, sélection et recherche de chaînes de caractères](../text.md).

## SGR et curseur

`CSI Pm m` modifie les attributs des caractères suivants. La modification des couleurs pour chaque mode de rendu est traitée séparément dans [Correction des couleurs d'affichage](../color-filters.md).

| Spécification | Attribut/Désactivation |
| --- | --- |
| 0 | Initialiser toutes les propriétés |
| 1, 2, 3 | Gras, couleur claire, italique. À 22, désactiver le gras et la couleur claire. À 23, désactiver l'italique |
| 4, 21, 4:1–4:5 | Trait simple, trait double, soulignement en trait simple/trait double/trait ondulé/trait pointillé/trait interrompu |
| 24, 4:0 | Désactiver le soulignement |
| 5, 6 | Clignotement lent, clignotement rapide. À 25, désactiver les deux |
| 7, 8, 9 | Inversion, masquage, soulignement barré. Annulé avec 27, 28, 29 |
| 30–37, 40–47 | 8 couleurs de premier plan et d'arrière-plan de base |
| 90–97, 100–107 | 8 couleurs de premier plan et d'arrière-plan claires |
| 38, 48, 58 | Couleurs étendues pour premier plan, arrière-plan et soulignement. Couleur par index `5;n`, couleur RGB `2;r;g;b`. La séparation par deux-points est également prise en charge |
| 39, 49, 59 | Réinitialise les couleurs de premier plan, d'arrière-plan et de soulignement aux valeurs par défaut |

`CSI Ps SP q` de DECSCUSR correspond à 0/1 pour un rectangle clignotant, 2 pour un rectangle fixe, 3/4 pour un soulignement clignotant/fixe, et 5/6 pour une barre verticale clignotante/fixe. La relation avec les paramètres de curseur écrasés par l'UI est expliquée dans [Curseur et sélection](../decorations.md), et la période de clignotement dans [Clignotement](../blinking.md).

## OSC・DCS・APC

OSC se termine par BEL ou ST. DCS, APC, PM et SOS se terminent par ST et le BEL interne n'est pas considéré comme un terminateur. CAN/SUB interrompt les colonnes en cours. La prise en charge des DCS, APC et ST en C1 8 bits est absente.

| Spécification | Contenu et conditions correspondants |
| --- | --- |
| OSC 0/1/2 | Demande de modification des deux titres/noms d'icônes/noms de fenêtres |
| OSC 4/104 | Configuration/récupération/annulation de la palette |
| OSC 7 | Notification du répertoire de travail à l'hôte |
| OSC 8 | Hyperlien. Conserve `id` et URI, et suit également l'historique et le redimensionnement |
| OSC 10/11/12 | Configuration/récupération des couleurs d'arrière-plan, de premier plan et du curseur par défaut |
| OSC 110/111/112 | Annuler le changement de couleur par défaut |
| OSC 52 | Demande d'écriture et de lecture du presse-papiers |
| OSC 99 | Notification de bureau décrite plus loin |
| DCS `$q` | Consultation de la chaîne de caractères d'état. Voir la section suivante |
| APC `G` | Kitty graphics. Voir les [spécifications d'image](./graphics.md) |

La couleur est au format `#RGB` avec 1 à 4 chiffres pour chaque composante, ou au format `rgb:R/G/B`. Elle ne correspond pas à des noms de couleur. Pour la requête `?`, elle renvoie `rgb:rrrr/gggg/bbbb`.

Le lien OSC 8 est indépendant du SGR, et le core ne s'ouvre pas automatiquement. La capacité totale de stockage des URI et des IDs est de 1 MiB par défaut. Pour les spécifications qui ne peuvent pas être enregistrées, le lien n'est pas activé. L'opération d'ouverture et les autorisations relèvent de [l'intégration avec l'hôte](../host-integration.md).

OSC 52 accepte les cibles `c,p,q,s,0〜7`. En l'absence de spécification, c'est `0`. L'écriture est lue comme un Base64 strict, et un contenu invalide donne lieu à une requête d'écriture vide. `?` est une requête de lecture. La limite par défaut est de 32 KiB. Si la valeur est réglée sur 0, elle est désactivée. L'hôte extrait la requête puis l'exécute une seule fois. Pendant l'attente de la réponse de lecture, il conserve l'ordre d'envoi afin que les entrées ultérieures ne devancent pas la réponse.

### Notifications OSC 99

| Élément | Valeurs acceptées |
| --- | --- |
| `p` | `title`, `body`, `?`. Si omis, title |
| `i` | Identifiant de 128 caractères au maximum, composé de lettres, chiffres et `_+.-`. `0` signifie pas d'identifiant |
| `d` | 0 pour continuer la séparation, 1 pour confirmer. Si omis, 1 |
| `e` | 0 pour UTF-8, 1 pour Base64 |
| `f`, `t` | Nom de l'application en Base64, type de notification. Le type peut contenir jusqu'à 16 éléments |
| `o` | `always`, `unfocused`, `invisible` |
| `u` | Niveaux d'urgence 0, 1, 2 |

Les CRLF et CR du texte principal sont alignés sur LF, et les caractères de contrôle autres que LF et les tabulations sont rejetés. Les caractères de contrôle ne sont pas autorisés dans les titres, les noms d'applications et les types. Si le titre est vide, le texte principal est utilisé comme titre. Si les deux sont vides, aucune notification n'est émise. Les fragments UTF-8 sont limités à 2 048 octets, et les fragments Base64 à 4 096 octets. Les notifications pendant l'assemblage sont par défaut au nombre de 16, avec une limite de 32 KiB par notification. Si les deux paramètres sont réglés sur 0, les requêtes sont également désactivées.

La réponse de capacité aux demandes est `p=title,body,?:o=always,unfocused,invisible:u=0,1,2`. Il s'agit de la capacité d'analyse du terminal, et non d'une autorisation d'affichage côté système d'exploitation. Elle ne prend pas en charge les opérations de fermeture, la confirmation de persistance, les boutons, les icônes, le rapport des résultats des opérations, le son et les délais. Les clés de métadonnées inconnues sont ignorées. Pour les conditions réelles de notification, veuillez consulter [Prise en charge par environnement](./platform-support.md).

## Demandes et réponses

| Demande | Réponse |
| --- | --- |
| `CSI 5 n` | `CSI 0 n` |
| `CSI 6 n`, `CSI ? 6 n` | Renvoie la ligne et la colonne actuelles sous la forme `CSI row ; col R`, en format privé |
| `CSI ? 15/25/26/75/85 n` | Respectivement `?10n`, `?20n`, `?27;1;0;0n`, `?70n`, `?83n` |
| `CSI c`, `CSI > c` | `CSI ? 62 ; 6 ; 22 c`, `CSI > 1 ; 0 ; 0 c` |
| `CSI > 0 q` | Renvoie DCS, `>`, barre verticale, `boxrig` et ST dans cet ordre |
| `CSI Ps $ p`, format privé | `CSI Ps ; Pm $ y`. Pm vaut 1 si le mode est actif, 2 s’il est inactif et 0 s’il est inconnu |
| `CSI 14 t`, `CSI 16 t` | Dimensions physiques en pixels de la zone de rendu et de la cellule configurées |
| `DCS $q selector ST` | La spécification correspondante est `DCS 1$r state ST`, celle non prise en charge est `DCS 0$r ST` |

Les sélecteurs de DECRQSS sont `m`, `r`, `s`, `SP q` et `"q`. Les colonnes non valides, les colonnes interrompues en cours et les dépassements de limite ne sont pas pris en compte. Si la file d'envoi est pleine, une nouvelle tentative peut être effectuée sans générer de réponse en double.

## Envoi de touches, de collage et de la souris

`send_key()` reçoit une touche logique, des modificateurs, un appui/maintenance/libération ainsi que la chaîne de caractères associée. Dans le format legacy, les colonnes d'xterm sont utilisées pour F1 à F20, et les numéros de touches fonctionnelles de Kitty pour F21 à F35 ainsi que pour les touches multimédia, etc. La maintenance utilise la même colonne que l'appui, et la libération n'est généralement pas envoyée. Pour les caractères avec Alt, ESC est placé en préfixe. Les caractères ASCII avec Control sont convertis en C0/DEL correspondants, et pour ceux avec Shift, le symbole logique réel est privilégié.
Cette conversion des touches ne s’applique ni au texte validé par l’IME, ni au collage, ni à `send_text()`.

Dans le clavier Kitty, on interroge avec `CSI ? u`, et on remplace/ajoute/désactive avec `CSI = flags ; 1/2/3 u`. On enregistre et applique la configuration avec `CSI > flags u`, et on la restaure avec `CSI < count u`. Il existe des piles indépendantes de 16 niveaux pour primary et alternate. En cas de dépassement, le plus ancien élément est éliminé. RIS initialise les deux.

| Flag | Comportement |
| --- | --- |
| 1 | Distinguer les colonnes de touches ambiguës |
| 2 | Signaler le type de répétition et de libération |
| 4 | Ajouter les touches après application du Shift et celles du tableau de base |
| 8 | Signaler toutes les chaînes de caractères, touches fonctionnelles et touches modifiantes |
| 16 | En combinaison avec 8, ajouter les chaînes de caractères associées. Ne pas les ajouter lors de la libération |

Le collage entre crochets est entouré de `CSI 200 ~` et `CSI 201 ~`. Les paramètres initiaux sont conservés jusqu'à la fin, de sorte que les paires ne se désynchronisent pas même en cas de changement de mode en cours de processus. Les fragments collés contenant un ESC sont rejetés afin d'éviter la falsification de la terminaison. Le reporting du focus envoie l'acquisition du focus avec `CSI I` et sa perte avec `CSI O`.

Pour la souris en mode classique, `CSI M` est suivi du bouton et des coordonnées. Si le numéro de ligne ou de colonne, compté à partir de 0, atteint ou dépasse 223, le résultat est `LIMIT_EXCEEDED`. Le mode 1006 utilise des coordonnées décimales en cellules à partir de 1. Le mode 1016 utilise des pixels physiques à partir de 1 à l’origine de la zone de contenu. Il accepte aussi les valeurs négatives ou supérieures aux dimensions de cette zone. Au format SGR, une pression ou un déplacement se termine par `M` et un relâchement par `m`.

L'ajout d'un événement est atomique. Si la valeur est `WOULD_BLOCK`, l'événement est renvoyé dans la file d'attente, puis réessayé. Pour la priorité des configurations de touches et la conversion d'encodage des caractères, consultez [Paramètres d'envoi et de réception](../terminal-io.md).

## terminfo et restrictions

Le terminal fourni a par défaut `TERM=xterm-256color`. Vous pouvez également choisir `BOXRIG_TERM=xterm`. Aucun terminfo propriétaire n'est distribué. Ne jugez pas la prise en charge de toutes les extensions d'xterm uniquement d'après ce nom.

Une séquence CSI peut contenir jusqu’à 32 paramètres et 4 octets intermédiaires. En cas de dépassement, le reste de la séquence est ignoré jusqu’à l’octet final inclus. La taille limite des chaînes de contrôle est de 1 MiB par défaut. Si une chaîne dépasse cette limite, le terminal ignore la suite jusqu’au terminateur. Il n’affiche pas les séquences DCS, APC, PM ou SOS inconnues, ni les images sixel ou iTerm2. Consultez [terminal.h](../../../include/boxrig/terminal.h) pour les constantes de capacité et les états, et les [tests de core](../../../tests/test_terminal.c) pour les conditions d’acceptation.

[Table des matières du document](../index.md)

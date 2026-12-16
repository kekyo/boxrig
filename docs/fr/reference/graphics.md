# Affichage d'images dans le terminal

[English](../../en/reference/graphics.md) · [العربية](../../ar/reference/graphics.md) · [Español](../../es/reference/graphics.md) · Français · [हिन्दी](../../hi/reference/graphics.md) · [日本語](../../ja/reference/graphics.md) · [한국어](../../ko/reference/graphics.md) · [Português](../../pt/reference/graphics.md) · [Русский](../../ru/reference/graphics.md) · [简体中文](../../zh-CN/reference/graphics.md)

En utilisant les Kitty graphics, il est possible d'afficher des images fixes ou des animations sur le même écran de terminal que les caractères. boxrig core interprète les données d'image et l'agencement, et boxrig UI effectue le rendu en les superposant aux caractères. Voici un exemple d'affichage de `kitty-image-static` de `boxrig_emitter` dans `boxrig_term`.

![Image affichée dans le terminal avec Kitty graphics](../../../images/kitty-image-static.png)

Pour connaître la procédure permettant de tester la même affichage, consultez [boxrig_emitter](../boxrig_emitter.md#choisir-un-cas). Ce document explique les spécifications du côté expéditeur d'images ainsi que la plage de prise en charge correspondante. Pour les autorisations relatives aux fichiers externes, etc., ainsi que pour le traitement asynchrone, consultez [Intégration avec l'hôte](../host-integration.md). Pour l'image d'arrière-plan à fixer à l'écran, consultez [Configuration de l'arrière-plan](../background.md).

## Protocole d'image correspondant

Interprète `APC G header ; payload ST` du [protocole Kitty graphics](https://sw.kovidgoyal.net/kitty/graphics-protocol/). Prend en charge les images fixes, le transfert segmenté, les données externes, le placement normal, le placement relatif, le placeholder Unicode et les animations. Ne prend pas en charge les images sixel ni les images iTerm2.

L'arrière-plan des caractères, les images, les caractères et le curseur sont rendus en superposition. Si la valeur `z` d'une image est négative, elle se trouve sous les caractères. Si elle est égale ou supérieure à 0, elle se trouve au-dessus des caractères. Une valeur `z` négative suffisamment petite se place sous l'arrière-plan de la cellule. Le curseur et les textes en cours de composition de l'IME sont rendus au-dessus de ceux-ci.

## Enregistrement et placement des images

| Action | Spécification | Résultat/Condition |
| --- | --- | --- |
| Enregistrement | `a=t` | Conserve l'image. Même en l'omettant. |
| Enregistrement et placement | `a=T` | Place à la position du curseur au moment de la réception terminée. |
| Consultation | `a=q` | Vérifie la validité du transfert et ne conserve pas l'image. |
| Placement | `a=p` | Récupère l'image enregistrée. |
| Suppression | `a=d` | Supprime le placement et l'image selon les conditions de la section suivante. |

Lorsqu'un ID d'image non nul est réenregistré, l'image et son emplacement d'origine sont remplacés dès que le décodage réussit. Si l'ID est 0 ou omis, plusieurs images anonymes peuvent être conservées, mais elles ne peuvent pas être référencées par les `a=p` ultérieurs. L'enregistrement par numéro d'image attribue un nouvel ID, et les requêtes ainsi que les suppressions utilisant le même numéro s'appliquent à l'image active enregistrée en dernier. L'ID de 32 bits sur le wire et l'identifiant de ressource de 64 bits obtenu via l'API sont différents.

Le placement gère le découpage de l'image source `x/y/w/h`, le décalage en pixels au sein de la cellule `X/Y`, le nombre de colonnes et de lignes à afficher `c/r`, l'ordre de superposition `z`, ainsi que l'ID de placement et les spécifications de déplacement du curseur. Si l'hôte n'a pas défini de dimensions de cellule positives avec `boxrig_terminal_set_cell_pixel_geometry()`, le placement vaut `ENOTSUP`. Après modification de la police, les positions en pixels sont résolues à nouveau en préservant les conditions logiques de placement.

Dans la configuration virtuelle `U=1`, on lit l'ID d'image à partir de la couleur de premier plan du placeholder U+10EEEE, l'ID de configuration à partir de la couleur du soulignement, et la matrice ainsi que l'ID supérieur à partir du caractère de liaison défini par les spécifications. Ce caractère destiné à la configuration d'image occupe 1 cellule, indépendamment de la configuration des caractères à largeur ambiguë et de la police. `P/Q/H/V` désignent une configuration relative par rapport à la configuration parente. En l'absence de parent, on obtient `ENOPARENT`, pour une boucle `ECYCLE`, et pour une relation parent-enfant dépassant 16 niveaux, `ETOODEEP`.

## Mise à jour et suppression

La spécification en minuscules pour la suppression efface l’emplacement, tandis que la spécification en majuscules libère également les données d’image qui ne sont plus référencées.

| Valeur de `d` | Cible |
| --- | --- |
| `a/A` | Placement croisant la zone d'affichage |
| `i/I`, `n/N` | ID d'image, numéro d'image. L'ajout de `p` spécifie également l'ID de placement |
| `r/R` | ID d'image de `x` à `y` |
| `c/C` | Placement croisant la cellule de curseur actuelle |
| `p/P`, `q/Q` | Placement croisant la cellule `x/y` avec un point de référence. `q/Q` exige également que `z` corresponde |
| `x/X`, `y/Y`, `z/Z` | Colonne, ligne et ordre de superposition spécifiés |

### Animation

| Action | Spécifications et conditions principales |
| --- | --- |
| Ajout/édit de cadre `a=f` | Ajout avec `r=0` ou omission, édition avec 1 ou plus. La première image est le cadre 1 |
| Synthèse `a=c` | Synthétise un rectangle du cadre `r` vers le cadre `c`. `C=0` pour source-over, 1 pour substitution |
| Contrôle de lecture `a=a` | `c` pour le cadre d'affichage, `r/z` pour le temps d'affichage, `s` pour l'état, `v` pour la répétition |
| Suppression de cadre `a=d,d=f/F` | `r` pour spécifier la cible. 0 pour le début, une valeur dépassant la fin pour la fin |

Les dimensions du canvas de chaque frame sont identiques à celles de l'image initiale. La valeur par défaut de `z` lors de l'ajout est de 40 ms. Une valeur négative signifie qu'il n'y a pas de temps d'attente. Une valeur de 0 lors de l'édition conserve le temps existant. `X=0` signifie superposition, 1 signifie remplacement. La synthèse est rejetée si le rectangle résultant sort de l'image, ou si des zones de la même ressource se chevauchent.

Le `s=1` de lecture correspond à l'arrêt, 2 à la lecture en cours, et 3 à la boucle. `v=1` signifie infini. Si la valeur est supérieure à 1, cela correspond à `v-1` itérations. 0 conserve la valeur existante. Une boucle ne s'exécute pas si aucun frame n'a un temps d'attente positif. Après suppression, les numéros sont renumérotés. Si le frame affiché est supprimé, le suivant est sélectionné, sinon l'antérieur. La suppression en minuscules sur le dernier frame conserve l'image, tandis que la suppression en majuscules efface l'image elle-même.

La lecture nécessite une horloge à croissance monotone. Après une longue pause, il ne faut pas effectuer le rendu de tous les frames intermédiaires, mais passer à l'état correspondant au temps écoulé. Le lien entre l'horloge et le redessin est identique à celui du [clignotement](../blinking.md).

## Méthodes de transfert et autorisations de l'hôte

| `t` | Méthode de transfert | Condition |
| --- | --- | --- |
| `d` | Transfert direct en Base64 | Par défaut. Se poursuit avec `m=1`, se termine par `m=0` |
| `f` | Fichier normal | Autorisation de lecture requise sur l'hôte |
| `t` | Fichier temporaire | L'hôte gère la lecture et la suppression |
| `s` | Mémoire partagée | L'hôte résout la mémoire partagée POSIX, la mise en mappage nommée sous Windows, etc. |

Base64 n'accepte ni espaces, ni caractères URL-safe, ni padding incorrect. Les fragments continus d'un transfert direct sont de 4 caractères, et l'en-tête suivant ne doit spécifier que `m/q`. Pour le transfert par trames, `a=f` peut également être utilisé. L'insertion d'une commande différente interrompt le transfert. La position de `a=T` est déterminée au moment où le dernier ST est reçu.

Les noms externes sont également envoyés en Base64, sans inclure de NUL. `O/S` spécifie la plage de lecture, et `S=0` effectue une lecture terminale jusqu'à la limite de capacité. La spécification de segmentation `m=1` n'est pas utilisable pour le transfert externe. core n'ouvre pas directement les fichiers ni la mémoire partagée, et transmet les requêtes à l'hôte.

Sur le terminal fourni, le transfert externe est par défaut refusé et autorisé avec `BOXRIG_ALLOW_GRAPHICS_EXTERNAL=1`. Les fichiers temporaires ne concernent que ceux dont le nom contient `tty-graphics-protocol` et qui se trouvent dans le répertoire temporaire autorisé. La suppression est tentée quel que soit le résultat de la lecture. Les applications embarquées doivent implémenter les autorisations et le traitement de fin adaptés à leur propre usage.

## Limites de forme, de dimensions et de capacité

Les formats sont RGB avec `f=24`, RGBA avec `f=32`, et PNG avec `f=100`. `o=z` correspond à une compression au format zlib. Il ne détecte pas automatiquement raw deflate ni gzip. En interne, les données sont conservées sous forme d'RGBA8 avec alpha direct et en sRGB. Le format PNG gère la palette, le gris, 16 bits, l'entrelacé et tRNS, mais les images supplémentaires APNG ne sont pas lues comme une animation.

| Restrictions et paramètres | Valeur par défaut ou limite maximale fixe |
| --- | --- |
| En-tête, payload d'une seule colonne | 1 024 octets, 4 096 octets |
| Largeur et hauteur de l'image | Chacune jusqu'à 1 000 000 de pixels. La limite de capacité s'applique également. |
| `graphics_storage_capacity` | 128 MiB |
| `graphics_decode_capacity` | 192 MiB |
| `graphics_image_capacity` | 4 096 images |
| `graphics_placement_capacity` | Configuration 8 192 |
| `graphics_transport_name_capacity` | 4 KiB |
| `graphics_animation_storage_capacity` | 640 MiB |
| `graphics_frame_capacity` | 16 384 images |

La mémoire correspondant à la limite n'est pas réservée au moment de la génération. Elle est réservée selon les besoins, et les images inutilisées, etc., sont libérées en fonction de la quantité conservée. En cas d'échec d'un nouveau transfert, les images valides jusqu'alors sont conservées.

Si vous mettez tous les 7 éléments à 0, la fonction d'image sera désactivée. Pour les 4 éléments de base, il n'est pas possible de ne mettre à 0 qu'une partie d'entre eux. Si vous ne mettez à 0 que la capacité du nom externe, le transfert externe sera désactivé. Si vous mettez à 0 les 2 éléments d'animation, l'animation pourra être désactivée. Pour les conditions exactes de configuration, veuillez consulter [terminal.h](../../../include/boxrig/terminal.h).

## Spécifications et réponses non prises en charge

La réponse suit `APC G` par l'ID d'image, etc., suivi de `OK` ou du nom d'une erreur. Les principales erreurs sont `EINVAL`, `EBADZLIB`, `EBADPNG`, `ENOENT`, `ENOSPC`, `ENOTSUP`, `EACCES` et `EIO`. `q=0` correspond à toutes les réponses, 1 uniquement aux erreurs, et 2 à l'absence de réponse. Aucune réponse n'est émise en l'absence d'ID d'image ou de numéro.

Les réponses sont ajoutées par lots de 160 octets au maximum. Si la file d'envoi est pleine, `WOULD_BLOCK` est retourné lors du dernier ST, et même en cas de nouvelle tentative, l'enregistrement et la réponse ne sont pas effectués deux fois.

Avec les ConPTY fournis par le système d'exploitation, la chaîne d'images peut se perdre lors de l'interprétation VT et de la réémission avant d'atteindre boxrig. Veuillez consulter [la discussion en amont](https://github.com/microsoft/terminal/issues/1985) et [la prise en charge par environnement](./platform-support.md). Le fait que le core puisse analyser la chaîne d'images et le fait que celle-ci parvienne telle quelle depuis un processus enfant sont deux conditions distinctes.

[Table des matières du document](../index.md)

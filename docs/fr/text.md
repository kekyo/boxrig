# Récupérer, sélectionner et rechercher des chaînes de caractères dans un terminal

[English](../en/text.md) · [العربية](../ar/text.md) · [Español](../es/text.md) · Français · [हिन्दी](../hi/text.md) · [日本語](../ja/text.md) · [한국어](../ko/text.md) · [Português](../pt/text.md) · [Русский](../ru/text.md) · [简体中文](../zh-CN/text.md)

Il est possible d'enregistrer le contenu affiché par le terminal dans un fichier, de rechercher une chaîne de caractères, ou de détecter l'apparition d'une sortie spécifique. Ces traitements peuvent être utilisés même avec uniquement boxrig core, sans qu'il soit nécessaire d'ouvrir un écran. Avec boxrig UI, il est également possible de combiner la sélection au moyen de la souris, la mise en surbrillance des résultats de recherche et la mise en forme des résultats de reconnaissance.

Pour enregistrer le contenu affiché, on utilise des snapshots. Pour rechercher l'utilisateur, on utilise une recherche exacte. Pour détecter la sortie, on utilise la surveillance ou la reconnaissance. Nous allons d'abord présenter un exemple d'extraction d'une chaîne de caractères à partir d'un terminal déjà créé.

## Récupérer une chaîne de caractères

La fonction suivante extrait la chaîne de caractères de l'écran primary et de l'historique de défilement à partir d'un terminal déjà créé. Elle est appelée après avoir passé les données reçues à `boxrig_terminal_feed()` dans l'application. Par exemple, pour le terminal de [l'exemple core du README](../../README_fr.md#interpréter-la-sortie-dun-terminal-sans-écran), `Hello` est inclus dans le corps du texte, à l'exception de la séquence de contrôle indiquée en texte en rouge. Le snapshot retourné en cas de réussite appartient à l'appelant.

```c
#include <boxrig/terminal.h>

boxrig_status snapshot_text(boxrig_terminal *terminal,
    boxrig_text_snapshot **snapshot_out)
{
    boxrig_text_snapshot_options options = {
        .screen = BOXRIG_TEXT_SCREEN_PRIMARY,
        .range = NULL,
        .byte_capacity = 1024u * 1024u,
        .line_capacity = 12000
    };
    return boxrig_terminal_create_text_snapshot(terminal, &options, snapshot_out);
}
```

Vous pouvez obtenir la chaîne de bytes UTF-8 ainsi que sa longueur à partir de `boxrig_text_snapshot_data()`. Ne supposez pas un terminaison par NUL. Utilisez la longueur pour le stockage. Une fois la lecture terminée, libérez avec `boxrig_text_snapshot_destroy()`. Même si le terminal est mis à jour après sa génération, le contenu du snapshot ne change pas.

En cas de dépassement de la capacité, il s'agit de `LIMIT_EXCEEDED`, et le document partiel n'est pas retourné comme réussi. Les résultats d'emprunt tels que `get_cell()`, qui ne lit temporairement que la cellule à l'écran, ne sont valables que jusqu'à la prochaine mise à jour du terminal.

## Ligne d'affichage et ligne logique

Les lignes rétrofléchies en raison de la largeur étroite du terminal sont traitées comme une seule ligne logique. Un saut de ligne normal constitue une séparation de lignes logiques. Lors des captures d'écran ou des recherches, aucun caractère n'est ajouté pour la rétroflèchissement, et la séparation de lignes logiques est projetée en LF.

La position n'est pas uniquement représentée par le numéro de ligne à l'écran, mais aussi par le type d'écran, l'ID de ligne logique, la position de colonne et la revision. L'écran primary contient l'historique de défilement, tandis que l'écran alternate est traité comme un document distinct. Il n'est pas possible de traiter le milieu d'un caractère large ou d'un caractère combiné comme une frontière de sélection libre.

## Sélection et copie

La vue dispose généralement des API de sélection par curseur et de sélection par rectangle. On commence avec `begin_selection()` ou `begin_selection_with_options()`, puis on met à jour le point final avec `update_selection()`. En utilisant les résultats du test de collision conformément à l'agencement des caractères, il est possible de faire correspondre l'apparence et la manipulation, même pour les caractères bidirectionnels.

Pour modifier la forme ou l'unité pendant une sélection, utilisez `boxrig_ui_view_update_selection_with_options()`. Afin de conserver les positions initiale et finale du pointeur, il est possible de passer d'une sélection normale à une sélection rectangulaire, puis de revenir à une sélection par mot ou par ligne. Même si le point de départ ou le point d'arrivée se déplace hors de l'écran, il n'est pas nécessaire de remettre la position de défilement. Lorsque vous transmettez le résultat du test de collision du nouveau point d'arrivée, la forme et le point d'arrivée sont mis à jour ensemble. Si la valeur est `NULL`, le point d'arrivée actuel est utilisé.
Cela est traité comme une mise à jour de la même sélection. Aucune sélection vide intermédiaire ni copie dans le presse-papiers du système d'exploitation n'a lieu. Lorsque la grille, les dimensions des caractères, les composants d'analyse, ou les caractères du point de départ et du point d'arrivée conservés changent, cette position devient invalide. Dans ce cas, ou en cas d'échec dû à une dépassement de capacité ou à un manque de mémoire, la forme et la plage précédentes sont conservées.

La copie est obtenue avec `boxrig_ui_view_create_selection_snapshot()`. La sélection rectangulaire est projetée ligne par ligne de l'affichage, les caractères larges ne sont pas chevauchés, et un LF est inséré entre les lignes. Même si l'apparence de la sélection change, le texte principal obtenu ne change pas.

La copie rectangulaire supprime par défaut, uniquement au sein de la sélection, les cellules vides et les espaces de largeur demi-caractère (U+0020) seuls, s'étendant jusqu'au bord droit visuel de chaque ligne physique. S'il existe des caractères à droite de la sélection, les espaces situés juste avant eux sont conservés. Les espaces de largeur plein-caractère, NBSP et les espaces accompagnés de caractères combinés ne sont pas supprimés. Le jugement se fait selon les colonnes d'affichage, et les caractères restants sont émis dans l'ordre logique au sein de la ligne. Par conséquent, même pour les caractères bidirectionnels, cela diffère d'un traitement qui se contente de couper la fin de la chaîne de caractères.

Pour conserver les espaces, définissez `boxrig_ui_view_config.rectangular_copy_policy` sur `BOXRIG_UI_RECTANGULAR_COPY_PRESERVE_SPACES`. La valeur par défaut est `BOXRIG_UI_RECTANGULAR_COPY_TRIM_TRAILING_SPACES`. Après création, vous pouvez modifier cette valeur avec `boxrig_ui_view_set_rectangular_copy_policy()` et la récupérer avec `boxrig_ui_view_get_rectangular_copy_policy()`.
Même si la politique est modifiée, l'affichage de la sélection et la plage restent inchangés, et il est possible de copier à nouveau à partir de la même sélection. Cela n'affecte pas la sélection normale. Cette politique au niveau de la vue s'applique également aux copies vers PRIMARY et CLIPBOARD.

Les lignes qui deviennent vides après suppression sont également conservées, et un LF est inséré entre chaque ligne. Par exemple, si la deuxième ligne est vide, on obtient `abc\n`. Si les trois lignes sont vides, on obtient `\n\n`. Aucun LF supplémentaire n'est ajouté à la fin. Si une sélection de largeur positive devient une chaîne de caractères vide, l'opération réussit et la destination de copie peut être mise à jour avec un corps vide. La capacité de copie est vérifiée sur le corps après suppression. En cas de dépassement de capacité, de manque de mémoire ou d'invalidation de la sélection, aucun corps partiel n'est retourné. L'appelant doit conserver le presse-papiers existant.

Lors de la mise à jour d'un rectangle, si les limites gauche et droite coïncident, une sélection vide est créée en conservant le point de départ. La mise à jour réussit et, en déplaçant vers la gauche ou vers la droite, il est possible de poursuivre la sélection depuis le même point de départ. Dans cet état, le nombre de requêtes de ligne et de plage est de 0, et il n'y a pas non plus de plage à rendre. La copie renvoie `BOXRIG_UI_UNAVAILABLE`. Traitez le presse-papiers existant sans l'écraser. L'appel à `clear_selection()` annule la sélection, y compris le point de départ.

Les points extrêmes du rectangle sont conservés via l'ID de ligne logique et la position de début de la ligne physique. Après le défilement, synchronisez le modèle et mettez à jour le point final avec les résultats du nouveau test de collision. Les numéros de ligne à l'intérieur de l'écran pour la sélection et le tronçonnage de ligne correspondent à `anchor_visual_row_valid`, `focus_visual_row_valid`, `visual_start_row_valid` et `visual_row_valid`.
Si ces valeurs sont `false`, la ligne cible se trouve en dehors de l'écran ou sur un écran masqué, et la valeur du numéro de ligne est 0. `row_sequence` représente l'ordre depuis le début de la zone rectangulaire entière, y compris les parties en dehors de l'écran.

Un rectangle peut être étiré au-delà de la hauteur de l'écran, y compris l'historique de défilement conservé. Le composant de rendu natif relie à la vue la même analyse des caractères que lors de l'affichage. Même pour les lignes jamais affichées, les caractères à largeur complète et les caractères combinés ne sont pas séparés, et la colonne d'affichage des caractères bidirectionnels est alignée sur le texte principal. La copie concerne l'ensemble du rectangle, et un caractère LF est inséré entre chaque ligne physique, y compris les lignes répétées. Le rendu ne concerne que la partie actuellement visible.

Dans les composants de rendu propriétaires, créez un handle du composant d'analyse avec `boxrig_ui_fragment_layout_provider_create()` et enregistrez-le dans `boxrig_ui_view_set_fragment_layout_provider()`. La fonction d'analyse renvoie une correspondance colonne par colonne complète pour l'écran et la ligne physique spécifiés, avec droit de propriété. Aucun changement de position d'affichage ni de rendu n'est nécessaire. Il est interdit de mettre à jour le terminal pendant l'analyse, de réentrer dans les opérations de sélection, ou de détruire le handle.
Enregistrez également une fonction qui renvoie la révision des conditions d'analyse, et mettez à jour une valeur non nulle lorsque vous modifiez la police ou l'orientation des caractères. Un rectangle créé avec les anciennes conditions devient `STALE` et ne peut plus être copié.

Le propriétaire du composant d'analyse appelle `boxrig_ui_fragment_layout_provider_destroy()` à la fin. La vue conserve une référence, mais n'appelle pas les fonctions d'analyse ni le contexte après destruction. Il est possible que la vue se termine en premier. Le remplacement ou la suppression de l'enregistrement constitue la condition rendant invalidu rectangle existant. Si vous souhaitez reprendre une sélection existante lors du premier enregistrement, utilisez un composant d'analyse appliquant la même politique d'affichage. Les informations de position des caractères affichés avant le remplacement sont conservées jusqu'à ce que le rendu suivant soit finalisé.
Toutefois, la nouvelle sélection utilisera les résultats d'analyse après le remplacement.

Les résultats de l'analyse sont traités ligne par ligne, et la limite pour une ligne est également vérifiée via `maximum_retained_layout_bytes`. Les limites des paramètres de vue s'appliquent respectivement au nombre de lignes conservées dans la sélection, à la plage de texte principal et à la capacité de copie. En cas de dépassement de la limite ou d'échec de l'analyse ou de l'allocation, la sélection effectuée jusqu'alors n'est pas remplacée par les résultats partiels. Elle est conservée. Les lignes non ASCII en dehors de l'écran, qui ne possèdent ni composant analysé ni mise en page d'affichage, voient leur mise à jour refusée avec la valeur `UNAVAILABLE`.

Pour examiner la cellule de l'historique de défilement sans déplacer sa position d'affichage, utilisez `boxrig_terminal_get_text_fragment_cell()`. `boxrig_terminal_resolve_text_fragment_cell()` normalise également les cellules continues de caractères à largeur variable au début du caractère, et retourne la plage complète du caractère. Comme l'indice de la ligne physique peut changer lors de la mise à jour du terminal, veillez à comparer l'ID de ligne logique avec la révision si vous souhaitez le conserver.

Le traitement de transmission du résultat de la sélection au système d'exploitation est distinct de la requête OSC 52 provenant d'une application au sein du terminal. Pour l'autorisation et le traitement de fin de cette dernière, veuillez consulter [l'intégration avec l'hôte](./host-integration.md).

## Recherche par correspondance exacte

Dans le noyau, une recherche est créée avec `boxrig_terminal_create_text_search()` et la poursuite s'effectue en passant une limite supérieure positive de charge de traitement à `boxrig_text_search_resume()`. Dans l'interface utilisateur, `boxrig_ui_view_begin_search()` et `resume_search()` gèrent l'état de recherche et le surlignage des résultats.

La chaîne de caractères de recherche effectue une correspondance exacte au niveau des octets UTF-8. Il est possible de spécifier si la recherche doit être avant ou après, depuis le début, ou depuis le début en contournant une seule fois au-delà de ce point. L'ignorance de la casse, la normalisation Unicode et la recherche avec n'importe quelle expression régulière ne font pas partie de cette API de recherche.

Les résultats sont « En cours », « Correspondance » ou « Non trouvé ». Si le résultat est « En cours », remettez le contrôle dans la boucle d'événements et reprenez. Si vous avez déplacé la position d'affichage avec `reveal_search_result()` après une correspondance, synchronisez le modèle avant d'effectuer le rendu.

## Surveiller l'apparition d'une chaîne de caractères

`register_text_monitor()` permet de spécifier une chaîne de caractères, l'écran à surveiller, ainsi que si le contenu existant doit être inclus lors de l'enregistrement. `FUTURE_ONLY` ne notifie que les correspondances générées par des modifications du texte après l'enregistrement. Le déplacement de la position d'affichage ou le réajustement de la mise en page avec un texte identique ne constituent pas une nouvelle apparition.

`EXISTING_AND_FUTURE` recherche d'abord dans un snapshot dont le texte principal lors de l'enregistrement est figé. Lorsque l'on passe une limite de charge de traitement à `dispatch_text_monitors()` pour poursuivre le balayage, les correspondances existantes sont publiées dans l'ordre des documents primary puis alternate, et les correspondances apparues entre-temps dans l'ordre de modification. L'événement contient des informations permettant de distinguer le contenu existant des nouvelles occurrences. L'application peek l'événement, puis le consume après traitement.
Les appels de callback de l'application ne sont pas effectués pendant l'analyse.

Même si des notifications ont été perdues en raison d'un manque d'espace, les entrées du terminal et le renouvellement de l'écran se poursuivent. Lorsque `text_monitor_needs_rescan()` devient vrai et qu'un espace se libère dans la file d'attente des notifications, `RESCAN_REQUIRED` est reçu. L'application doit traiter les événements restants et appeler `rescan_text_monitor()` pour rescanner le texte actuel. L'état nécessitant un rescanning persiste jusqu'à ce que celui-ci réussisse. Le rescanning ne permet d'obtenir que les correspondances actuelles. Les chaînes de caractères apparues puis disparues pendant la perte des notifications ne peuvent pas être restaurées.

La capacité de surveillance est spécifiée dans `boxrig_terminal_config` lors de la création du terminal.

| Cible | Limite par défaut | Gestion en cas de dépassement |
| --- | --- | --- |
| Nombre d'enregistrements / total des chaînes de caractères enregistrées | 32 éléments / 256 KiB | Refuser l'enregistrement et ne pas conserver d'état d'enregistrement partiel |
| Capture d'écran du contenu existant | 8 MiB, 262 144 lignes logiques | Refuser l'enregistrement ou le rebalayage, et ne pas retourner le texte partiel comme réussi |
| Nouvelles occurrences conservées lors du premier balayage | 1 024 par surveillance | Un rebalayage devient nécessaire |
| File d'attente des notifications transmises à l'application | 4 096 éléments sur l'ensemble du terminal | Un rebalayage devient nécessaire |
| Contenu enregistré à partir d'une seule modification de texte | 1 MiB, 4 096 lignes logiques | Continuer à mettre à jour l'écran, un rebalayage devient nécessaire |

## Relier les résultats de reconnaissance à la mise en forme et aux opérations

`register_text_recognizer()` est une API d'expression régulière à domaine restreint destinée à détecter des URL, etc. La syntaxe acceptée est la suivante.

| Syntaxe | Signification |
| --- | --- |
| Caractère UTF-8, `.` | Le caractère lui-même, une valeur scalaire Unicode arbitraire |
| Classe de caractères, plage, négation | Correspondance avec l'ensemble de caractères spécifié |
| Groupe, sélection | Regrouper des expressions, choisir parmi plusieurs expressions |
| `?`, `*`, `+`, `{m}`, `{m,n}` | Répétition. Une limite supérieure est également imposée à la spécification finie |
| `^`, `$` | Début et fin de la ligne logique |
| `\n`, `\r`, `\t`, `\\`, `\u{scalar}` | Retour à la ligne, retour arrière, tabulation, barre oblique inverse, valeur scalaire spécifiée |
| `\d`, `\s`, `\w` | Chiffres ASCII, espaces, caractères de mots |

Les expressions qui correspondent également au texte vide, les références arrière, le prélecture et le postlecture, la récursivité, ainsi que les classes de caractères dépendantes de la locale ne sont pas autorisés. La normalisation Unicode et l'ignorance de la casse ne sont pas non plus effectuées. En cas d'échec de l'enregistrement, veuillez vérifier le diagnostic ainsi que la position en octets au sein du motif.

La reconnaissance s'effectue ligne logique par ligne logique, en reliant les retours à la ligne, et ne dépasse pas les sauts de ligne ordinaires. La première correspondance à partir de la gauche est sélectionnée. En cas de même position de début, la correspondance la plus longue est utilisée. Les correspondances ne se chevauchent pas, et leurs extrémités sont limitées aux frontières de graphèmes qui ne fragmentent pas le caractère de jonction.

Lors de l'enregistrement, vous spécifiez la compilation, la longueur des lignes, le nombre de résultats et la limite de stockage. Avec les valeurs par défaut de `boxrig_text_recognizer_limits_default()`, il est possible de traiter jusqu'à 1 MiB et 1 048 576 colonnes par ligne, jusqu'à 4 096 correspondances par ligne, et jusqu'à 65 536 correspondances pour l'ensemble du reconnaiseur. Avec `resume_text_recognizers()`, vous divisez le traitement et récupérez les événements ainsi que les résultats actuels.
La limite de taille du document est vérifiée lors du traitement de continuation après l’enregistrement. Même si l’enregistrement réussit, si le document dépasse la limite, `SCOPE_INCOMPLETE` est notifié. Tous les résultats notifiés sont définitifs, mais il se peut qu’un traitement de libération des anciens résultats reste à effectuer. Veuillez continuer jusqu’à ce que `more_work_out` devienne false. La limite de volume de travail n’est pas une limitation de temps d’exécution. L’allocation de mémoire, la génération d’une seule capture, etc., ne sont pas divisées en cours de route.

Si vous définissez une annotation de texte pour l'UI dans la plage reconnue, vous pouvez appliquer une couleur ou un soulignement. Lorsque `RESCAN_REQUIRED` est reçu, les décorations apportées par ce détecteur sont supprimées et une nouvelle analyse est effectuée. `SCOPE_INCOMPLETE`, dont la longueur de ligne ou le nombre de correspondances a atteint la limite supérieure, ne constitue pas un résultat complet. Même si `INCOMPLETE` ou `STALE` est retourné lors de la consultation du résultat, n'appliquez pas le résultat précédent au texte courant.
Lors d'un clic, l'application exécute l'opération après avoir consulté le résultat de reconnaissance actuel.

La recherche de correspondance exacte, la surveillance de chaînes de caractères et la reconnaissance par expression régulière sont des API distinctes. Le prototype de recherche de conversion antérieur ne peut pas être utilisé comme fonction de recherche actuelle.

## Gestion de la position et du volume de traitement après mise à jour

Les snapshots conservent le texte au moment de leur acquisition, mais le curseur de recherche et les plages sont affectés par les mises à jour du terminal. Si `STALE` est retourné, n'appliquez pas directement la position précédente au texte actuel. Choisissez, en fonction de l'usage, une nouvelle acquisition, une nouvelle recherche ou une vérification à nouveau au moyen de `rebase_text_range()`.

La limite de charge de traitement est spécifiée par un entier représentant les cellules, les octets, etc. à parcourir. Divisez en utilisant une limite faible, et traitez également les entrées et le rendu. En distinguant les cas de capacité insuffisante, de plage invalide et de résultats obsolètes, il est possible de gérer même un historique de défilement long sans bloquer l'interface utilisateur.

[API du noyau](../../include/boxrig/terminal.h), [API de sélection et de recherche de l'interface utilisateur](../../include/boxrig/ui/view.h), [sommaire de la documentation](./index.md)

# Correspondance d'une expression régulière avec une chaîne de caractères arbitraire

[English](../en/regex.md) · [العربية](../ar/regex.md) · [Español](../es/regex.md) · Français · [हिन्दी](../hi/regex.md) · [日本語](../ja/regex.md) · [한국어](../ko/regex.md) · [Português](../pt/regex.md) · [Русский](../ru/regex.md) · [简体中文](../zh-CN/regex.md)

`boxrig/regex.h` est une API permettant de comparer des chaînes de caractères UTF-8 sans générer de terminal ni de GUI. Elle s'utilise en la liant à `libboxrig.a` ou à la bibliothèque partagée `libboxrig.so`. Il est possible d'effectuer des comparaisons avec la même grammaire et les mêmes règles de correspondance que le détecteur de chaînes de caractères à l'écran.

## Essayer en CLI

L'exemple suivant est une commande qui recherche la correspondance la plus longue et la plus à gauche depuis l'entrée standard.

```sh
make boxrig-regex
printf 'zaaa' | build/boxrig-regex 'a|aa' 0 1
```

Le résultat `match 1 3` indique une correspondance allant jusqu’au début des positions de octets 1 à 3 de l’entrée. `work` est la quantité de traitement utilisée pour le comparaison. Si le dernier argument est fixé à 1, le traitement reprend par unités de 1. La valeur par défaut de la position de départ en octets est 0, et la valeur par défaut de la quantité de traitement par passage est 4096. La valeur de sortie est 0 en cas de correspondance, 1 en cas de non-correspondance, et 2 en cas d’erreur sur l’entrée ou le motif.

Pour les motifs contenant NUL, utilisez `--pattern-file FILE`. Les NUL présents dans l'entrée font également l'objet de la comparaison. La capacité de la CLI est de 64 KiB pour le motif et de 1 MiB pour l'entrée. Si ces limites sont dépassées, une erreur se produit.

## Utilisation dans l'API

On crée les paramètres de capacité avec `boxrig_regex_limits_default()`, puis on transmet le motif et la longueur en octets à `boxrig_regex_compile()`. Le résultat de compilation obtenu est le `boxrig_regex_program` immuable. En cas d'échec, on vérifie la cause et la position à l'aide du code et de `pattern_offset` de `boxrig_text_regex_diagnostic`.
Le mode diagnostic est identique à celui du détecteur d'écran.

Pour la correspondance, on utilise `boxrig_regex_matcher_create()`. En spécifiant l'entrée, la longueur en octets et l'index d'octet de début, on peut obtenir un matcheur qui vérifie l'entrée et en effectue une copie. La vérification et la copie lors de la création sont des opérations synchrones qui prennent un temps proportionnel à la longueur de l'entrée. Pour les UTF-8 non valides ou les positions de début incorrectes, veuillez vérifier à l'emplacement d'erreur retourné.

Lorsque l'on passe une quantité de travail positive à `boxrig_regex_matcher_resume()`, la correspondance progresse. Tant que l'état est `IN_PROGRESS`, le même moteur de correspondance est repris. En cas de `MATCH`, la plage de correspondance s'étend de `start` jusqu'immédiatement avant `end`, et la position est exprimée en octets dans l'entrée d'origine. En cas de `NOT_FOUND`, la correspondance est terminée. Un moteur de correspondance terminé ne peut pas être repris.

Comme le vérificateur conserve l'entrée et le résultat de compilation, après sa création, l'entrée du côté appelant peut être modifiée ou libérée. La référence du programme du côté appelant peut également être libérée avec `boxrig_regex_program_destroy()`. Lorsque plusieurs propriétaires conservent un programme, utilisez `boxrig_regex_program_retain()`. Il est nécessaire de libérer chaque référence obtenue. Les opérations de partage et les modifications du compteur de références sur le même programme doivent être sérialisées côté appelant.
Le matcher lui-même est libéré avec `boxrig_regex_matcher_destroy()`.

## Grammaire et règles de concordance

Vous pouvez utiliser les littéraux, `.`, les classes de caractères, les groupes, `|`, `?`, `*`, `+`, `{m}`, `{m,n}`, `^`, `$`. L'escapement des métacharactères, `\n`, `\r`, `\t`, `\u{hex}` est également possible. `\d`, `\s`, `\w` sont des classes de caractères ASCII. La bibliothèque prend également en charge des éléments tels que `\p{L}` qui spécifient les catégories de caractères Unicode. Cela sera expliqué dans la section « Catégories de caractères Unicode » décrite plus loin.
Ne prend pas en charge les expressions correspondant à un texte vide, les références arrière, le prélecture et le postlecture, ni les spécificateurs de quantité consécutifs.

Compare les caractères au niveau des scalaires Unicode, et limite les extrémités de toute correspondance aux frontières de graphèmes étendus. Par exemple, un caractère combinant `a` et un accent grave ne correspond pas uniquement à `.`. Si le point de départ se trouve au milieu d’un graphème, la recherche commence à partir de la frontière de graphème suivante. Spécifier un octet de continuation UTF-8 comme point de départ entraîne une erreur.

`^` et `$` désignent le début et la fin de l'ensemble de l'entrée. Même si la position de départ change, la signification de « début » reste la même. `.` correspond également aux sauts de ligne, et aucune normalisation ni conversion en majuscules/minuscules n'est effectuée. Lorsqu'il existe plusieurs correspondances à la même position de départ, la plus longue est retournée.

Il est possible de définir des capacités distinctes pour la longueur du motif, le nombre d'états, le nombre d'itérations et la longueur de l'entrée. La valeur 0 n'est pas utilisée pour signifier une quantité illimitée. Pour un motif fixe, même en cas de non-conformité, le volume total de traitement de comparaison est proportionnel à la longueur de l'entrée. Une unité de volume de traitement correspond à la visite d'un état, à une transition ou à la vérification d'une position d'entrée. Lors de la visite d'une classe de caractères, la plage contenue dans cette classe est comparée. Pour les classes incluant des catégories de caractères Unicode, la catégorie de caractère est vérifiée au maximum une fois par visite, sur une période de temps déterminée.

## Type de caractère Unicode

La catégorie générale est une classification des caractères, des nombres, des symboles, etc. `\p{category}` correspond à un seul scalaire Unicode appartenant à cette catégorie. `\P{category}` correspond à un scalaire Unicode n'appartenant pas à cette catégorie. Le critère de classification est les données Unicode d'utf8proc fournies avec boxrig. Pour les définitions des catégories, consultez [le tableau des catégories générales Unicode](https://www.unicode.org/reports/tr44/#General_Category_Values). Pour l'API de classification, consultez [la documentation officielle d'utf8proc](https://juliastrings.github.io/utf8proc/doc/utf8proc_8h.html).

Les noms utilisables sont les abréviations suivantes. La casse est sensible et les crochets courbes ne peuvent pas être omis.

| Nom | Signification | Sous-catégorie |
|---|---|---|
| `L` | Caractère | `Lu`, `Ll`, `Lt`, `Lm`, `Lo` |
| `M` | Symbole de liaison | `Mn`, `Mc`, `Me` |
| `N` | Nombre | `Nd`, `Nl`, `No` |
| `P` | Symbole de ponctuation ou de séparation | `Pc`, `Pd`, `Ps`, `Pe`, `Pi`, `Pf`, `Po` |
| `S` | Symbole | `Sm`, `Sc`, `Sk`, `So` |
| `Z` | Séparateurs d'espaces, de lignes et de paragraphes | `Zs`, `Zl`, `Zp` |
| `C` | Caractères de contrôle, de formatage, réservés, non alloués, etc. | `Cc`, `Cf`, `Cs`, `Co`, `Cn` |
| `LC` | Majuscules, minuscules, caractères en titre | Ensemble de `Lu`, `Ll`, `Lt` |

Les sous-classes peuvent également être spécifiées telles quelles. Par exemple, `\p{Lu}` correspond aux majuscules, et `\p{Nd}` correspond aux chiffres décimaux. `Cs` est une classe de caractère de substitution, mais comme une entrée UTF-8 valide ne contient pas de caractères de substitution, elle ne correspond pas. Les systèmes d'écriture tels que `\p{Greek}`, les attributs autres que les catégories générales comme `\p{White_Space}`, ainsi que les noms longs comme `Letter` ne sont pas pris en compte. Les noms non pris en charge ou les erreurs dans les crochets ondulés entraînent `BOXRIG_TEXT_REGEX_INVALID_ESCAPE`, et la position correspond au barre oblique inversée en début de séquence d'échappement.

`\p` et `\P` peuvent être utilisés seuls ou à l'intérieur de `[]`. Chaque élément d'une classe de caractères est une union. Par exemple, `[\P{L}A]` correspond à « tout sauf un caractère, ou A ». `[^\P{L}]` nie cet ensemble, de sorte que la classe de caractères concernée est identique à `\p{L}`. Lorsqu'une classe de caractères est utilisée aux extrémités d'une plage, comme dans `[a-\p{L}]`, cela entraîne `BOXRIG_TEXT_REGEX_INVALID_RANGE`.
Si vous souhaitez inclure un trait d'union en tant que caractère, placez-le au début ou à la fin de la classe, ou échappez-le.

Dans l'expression suivante, il est possible d'obtenir le nom d'hôte contenant du japonais ainsi que le schéma qui le précède.

```sh
printf '前 https://example.みんな/' | build/boxrig-regex --captures '(?<scheme>https?)://(?<host>[\p{L}0-9.-]+)' 0 1
```

La correspondance complète commence à l’octet 4 inclus de l’entrée et se termine à l’octet 29 exclu. Les positions des groupes capturés sont relatives au début de la correspondance. Le groupe `scheme` va de 0 à 5 et `host` de 8 à 25. Cette expression extrait des noms d’hôtes possibles sans vérifier la validité du nom de domaine complet.

`\d`, `\s` et `\w` restent limités à l'ASCII. Par exemple, les chiffres en caractères larges correspondent à `\p{Nd}`, mais pas à `\d`. De plus, `\p{Zs}` inclut les espaces en caractères larges, mais pas les tabulations ni les sauts de ligne.

La règle de la frontière de graphème s'applique également. Pour un caractère combinant `e` et un accent grave, `e` appartient à `L` et l'accent grave à `M`. Comme `\p{L}+` ne peut pas terminer la correspondance complète au milieu d'un graphème, il ne correspond pas à ce caractère. Si vous souhaitez également inclure les signes diacritiques, utilisez `[\p{L}\p{M}]+`.

## Lire les groupes de capture

`(expression)` est une capture numérotée, `(?<name>expression)` est une capture nommée. Les numéros sont attribués à partir de 1 dans l'ordre des parenthèses ouvertes, et 0 représente la correspondance entière. `(?:expression)` ne fait que regrouper sans attribuer de numéro. Le nom est une chaîne de caractères ASCII conforme à `[A-Za-z_][A-Za-z_0-9]*`, et il n'est pas possible d'utiliser deux fois le même nom.

Lorsque l'étendue de la correspondance globale est identique, l'option de gauche et l'itération gloutonne ont la priorité. Par exemple, lors de la correspondance de `(a|aa)(a?)` avec `aa`, le groupe 1 est `a`. Lors de la correspondance de `(a*)(a*)b` avec `aaab`, le groupe 1 devient `aaa`. Avec une itération vide, le chemin qui revient au même emplacement d'entrée et au même état est interrompu. Par conséquent, lors de la correspondance de `(a?)*b` avec `aaab`, le groupe 1 correspond au dernier `a`. S'il ne s'agit que de `b`, il s'agit de la chaîne vide.
Dans un groupe répété, la dernière valeur qui y a participé reste. Si le groupe n'est pas traversé lors d'une itération ultérieure, c'est la valeur de participation précédente qui reste.

Lorsque vous appelez `boxrig_regex_matcher_result()` après `MATCH`, vous pouvez obtenir un résultat immuable. Pour l'obtenir par numéro, utilisez `boxrig_regex_result_get_capture()`. Pour l'obtenir par nom, utilisez `boxrig_regex_result_get_named_capture()`. Si `participated` est faux, la participation n'a pas eu lieu. Si la participation a eu lieu avec une chaîne vide, la valeur est true, et `start` et `end` sont égaux.

La position de la capture est exprimée en unités d'octets UTF-8, avec le début de la partie correspondante retournée par `boxrig_regex_result_data()` fixé à 0. Le référentiel diffère de la position dans l'ensemble de l'entrée retournée par le moteur de comparaison. Les deux extrémités de la capture sont des limites scalaires Unicode, et il est également possible de spécifier l'intérieur d'un graphème. Par exemple, si `(a)\u{0301}` correspond à un caractère composé de `a` et d'un accent grave lié, le groupe 1 correspond à l'intervalle d'octets `[0, 1)`.

Les résultats restent lisibles même après avoir libéré le comparateur ou le programme. Appelez `boxrig_regex_result_destroy()` pour chaque référence une fois que vous en avez terminé l'utilisation. Dans la CLI, en spécifiant `--captures` au début, vous pouvez afficher les plages par numéro ainsi que les non-captures.

```sh
printf 'zb' | build/boxrig-regex --captures '(?<missing>a)?(a*)b' 0 1
```

## Vérification du nom avant enregistrement des paramètres

Lorsque vous appelez `boxrig_regex_program_find_named_group()` sur un programme compilé, vous pouvez obtenir l'existence d'un nom ainsi que son numéro. Il n'est pas nécessaire de préparer d'entrée, d'analyseur de correspondance ni de terminal. Par exemple, pour valider `${path}` dans un modèle au moment de sa configuration et de sa sauvegarde, veuillez passer le nom `path`.

```c
bool found;
size_t group;
boxrig_status status = boxrig_regex_program_find_named_group(
    program, "path", &found, &group);
```

Si le nom est défini, `status` vaut `BOXRIG_STATUS_OK`, `found` est vrai, et `group` est un numéro supérieur ou égal à 1. S’il n’est pas défini, status reste `OK`, `found` est faux, et `group` vaut 0. Du côté de l’application, utilisez ce résultat pour refuser les références non définies. La casse est prise en compte, et les chaînes de caractères vides ou ne respectant pas la grammaire du nom sont également traitées comme non définies. Si un argument est NULL, `INVALID_ARGUMENT` est retourné, et les destinations de sortie autres que NULL sont réinitialisées à faux et 0.

Le `path` de `(?<path>a)?b` est défini même s'il ne participe pas au match. Il est également possible de rechercher un groupe dont le nombre d'itérations a été mis à 0 avec `{0}`. Les références par numéro sont valides de 0 à `boxrig_regex_program_group_count()`. Le numéro 0 correspond à la correspondance entière et n'a pas de nom. La recherche n'alloue pas de mémoire ni ne recompile, et ne modifie ni le contenu du programme ni le nombre de références. La sérialisation lors du partage du même programme est nécessaire, comme pour les autres API.

## Partagé avec le détecteur d'écran

Pour partager un programme, veuillez l'enregistrer avec `boxrig_terminal_register_compiled_text_recognizer()`. Comme le reconnaiseur conserve une référence au programme, vous pouvez libérer la référence du côté appelant après l'enregistrement. La taille de compilation est déjà déterminée par le programme. Lors de l'enregistrement, ce sont les tailles de balayage, d'aperçu et de résultat qui sont utilisées. La même capture est également disponible avec les API d'enregistrement existantes qui transmettent un motif.

Le résultat de l'écran est obtenu en passant l'ID du reconnaiseur, `match_id` et `result_set_revision` à `boxrig_terminal_text_recognizer_result()`. Comme il renvoie la capture effectuée au moment de la reconnaissance, la comparaison n'est pas reprise au moment de l'obtention. Après une modification du texte ou du layout, une mise à jour de la revision du résultat, ou la désactivation du reconnaiseur, il devient `STALE`. Les résultats obtenus avant cela restent valides même après une mise à jour ou la destruction du terminal.

## Taille de la capture

`capture_capacity` permet de limiter le nombre de groupes, et `capture_byte_capacity` permet de limiter la quantité de captures conservées pendant la vérification. Les valeurs par défaut sont 32 groupes et 16 MiB, et les valeurs maximales sont 256 groupes et 256 MiB. Même si l'entrée s'allonge, la quantité de captures conservées pendant la vérification ne augmente pas. Une expression qui dépasse la capacité entraîne une erreur de compilation. Une unité de charge de traitement inclut également la copie des informations des groupes restant dans la limite supérieure.

La propriété `result_byte_capacity` du détecteur d'écran limite, pour chaque ensemble de résultats, la somme de la séquence de bytes de la partie correspondante et des informations de capture. La valeur par défaut est de 16 MiB. Comme l'ensemble actuel et l'ensemble en cours de balayage suivant existent simultanément, un maximum de deux ensembles est conservé. Si la capacité est dépassée, une notification indiquant l'incomplétude est retournée et les résultats partiels ne sont pas rendus publics. La référence aux résultats acquis et conservés par l'application n'est pas incluse dans cette limite. L'application doit gérer elle-même le moment de la libération et le nombre de résultats conservés.

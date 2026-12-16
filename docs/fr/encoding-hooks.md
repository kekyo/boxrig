# Connecter un convertisseur d'encodage des caractères au terminal

[English](../en/encoding-hooks.md) · [العربية](../ar/encoding-hooks.md) · [Español](../es/encoding-hooks.md) · Français · [हिन्दी](../hi/encoding-hooks.md) · [日本語](../ja/encoding-hooks.md) · [한국어](../ko/encoding-hooks.md) · [Português](../pt/encoding-hooks.md) · [Русский](../ru/encoding-hooks.md) · [简体中文](../zh-CN/encoding-hooks.md)

boxrig utilise UTF-8 pour le texte principal traité dans l'écran et lors de la recherche, ainsi que pour la chaîne de caractères transmise à `boxrig_terminal_send_text()`. Avec un interlocuteur utilisant UTF-8, il est possible d'envoyer et de recevoir du texte multilingue avec les paramètres par défaut. Lorsque l'interlocuteur utilise un autre encodage des caractères, veuillez enregistrer un convertisseur correspondant à cet encodage pour chaque terminal.

## Sélectionner la zone à convertir

Les données reçues par le terminal comprennent les caractères à afficher à l'écran ainsi qu'une séquence de contrôle qui indique, par exemple, le déplacement du curseur. L'octet d'échappement utilisé au début de la séquence de contrôle est noté `ESC` (`0x1b`).

| Format de l'interlocuteur de communication | Configuration | Données transmises au convertisseur |
| --- | --- | --- |
| UTF-8, ou converti en UTF-8 au niveau de la couche de connexion | Ne pas enregistrer d'hook | Transmettre UTF-8 à `boxrig_terminal_feed()`. Si la réception se termine par un caractère incomplet, afficher `�` (U+FFFD) à la fin de la saisie |
| Utiliser un encodage des caractères différent pour le corps du texte et les titres, et envoyer la séquence de contrôle du terminal en ASCII | `BOXRIG_ENCODING_FIELDS` | Convertir séparément le corps du texte reçu et les titres en UTF-8. Convertir le texte à envoyer ainsi que le corps du texte collé dans l'encodage des caractères de la partie adverse |
| Encoder également la séquence de contrôle, ou utiliser ESC pour basculer d'ensemble de caractères | `BOXRIG_ENCODING_STREAM` | Convertir d'abord l'ensemble du flux reçu, y compris la séquence de contrôle, en UTF-8. Lors de l'envoi, convertir également la séquence de touches générée par le terminal, les délimiteurs de collage et les réponses aux requêtes |

Pour chaque champ, renvoyez l'UTF-8 pouvant être affiché dans le corps de l'écran et dans le titre (`OSC 0/1/2`). Par exemple, le `E9` du corps en ISO-8859-1 doit être converti en l'expression UTF-8 de `é`, `C3 A9`, tandis que l'URI UTF-8 de la notification du répertoire de travail (`OSC 7`) et les données de l'image Kitty peuvent être traités avec la séquence binaire d'origine. Le traitement des titres nécessite VT étendu.

Au niveau du flux, la séquence de contrôle est décodée avant que le terminal ne l'interprète. Par exemple, le résultat du décodage de `1B 00 5B 00` reçu en UTF-16LE est `ESC [`, qui représente le début de la séquence de contrôle.

Le traitement des caractères décodés est déterminé par le format de cellule choisi par l'application. Par exemple, si `é` est écrit dans une cellule Unicode, il est conservé tel quel. Son affichage dans une cellule ASCII ou en 16 couleurs se fait sous la forme d'une seule colonne de `?`. [Comment choisir le format de cellule et le contrôle du terminal](./core-features.md#choisir-la-configuration-parmi-les-fonctionnalités-nécessaires)

## Enregistrer un convertisseur en C99

Voici un exemple où la destination utilise l'ASCII à 7 bits. Lorsque l'on envoie `café` en UTF-8, `caf?` parvient à l'interlocuteur. Dans le corps du message et le titre reçus, tout ce qui n'est pas de l'ASCII imprimable est remplacé par `?`.

```c
#include <boxrig/terminal.h>

#if BOXRIG_FEATURE_ENCODING_HOOKS
static size_t ascii_field(boxrig_encoding_channel channel, const uint8_t *input,
    size_t length, uint8_t *output)
{
    size_t count = 0;
    for (size_t i = 0; i < length; ++i) {
        uint8_t byte = input[i];
        if (channel == BOXRIG_ENCODING_SEND && (byte & 0xc0u) == 0x80u)
            continue; /* One output byte per UTF-8 scalar. */
        if (output) {
            bool ascii = byte < 0x80 &&
                (channel == BOXRIG_ENCODING_SEND || (byte >= 0x20 && byte != 0x7f));
            output[count] = ascii ? byte : (uint8_t)'?';
        }
        ++count;
    }
    return count;
}

static boxrig_status convert_ascii(void *context, boxrig_encoding_channel channel,
    const uint8_t *input, size_t length, bool finish,
    boxrig_encoding_buffer *buffer, size_t *written)
{
    (void)context;
    if (finish) return BOXRIG_STATUS_OK; /* ASCII has no pending shift or input. */
    size_t needed = ascii_field(channel, input, length, NULL);
    uint8_t *output;
    boxrig_status status = boxrig_encoding_reserve(buffer, needed, &output);
    if (status != BOXRIG_STATUS_OK) return status;
    *written = ascii_field(channel, input, length, output);
    return BOXRIG_STATUS_OK;
}

boxrig_status attach_ascii(boxrig_terminal *terminal)
{
    const boxrig_encoding_hooks hooks = {
        .mode = BOXRIG_ENCODING_FIELDS, .convert = convert_ascii
    };
    return boxrig_terminal_set_encoding_hooks(terminal, &hooks);
}
#endif
```

Une fois le terminal généré, appelez `attach_ascii(terminal)` avant les premières entrées/sorties. boxrig copiera le contenu enregistré. Pour les convertisseurs possédant un état, transmettez l'état propre à l'application à `hooks.context`, et conservez-le jusqu'à ce que l'échange ou le désenregistrement réussisse, ou jusqu'à ce que le terminal soit abandonné. Dans un SDK avec `BOXRIG_FEATURE_ENCODING_HOOKS=0`, les types et les fonctions des hooks sont omis. L'utilisateur doit donc également les entourer de `#if`, comme dans l'exemple. [Types de l'API publique et des callbacks](../../include/boxrig/terminal.h)

## Gestion de l'entrée par segments et de l'attente d'envoi

Le texte reçu (`BOXRIG_ENCODING_RECEIVE`), le titre (`BOXRIG_ENCODING_TITLE`) et l'envoi (`BOXRIG_ENCODING_SEND`) utilisent des états de conversion indépendants. Pour la réception au niveau du flux, le titre est également traité avec `RECEIVE`. La séparation de la réception dépend du canal de communication. Si seule une partie d'un caractère représenté par plusieurs octets est reçue, celle-ci est conservée dans le convertisseur, et une sortie de 0 octet peut être renvoyée pour indiquer une réussite.

Lorsque `convert` réussit, cela signifie que toute l’entrée de cet appel a été reçue. Allouez une fois l’espace de destination avec `boxrig_encoding_reserve()` et retournez le nombre réel de octets écrits dans `*written`. La valeur initiale est 0. Un convertisseur doté d’un état doit allouer la quantité nécessaire avant d’avancer dans son état de conversion. Lorsque vous retournez une erreur, conservez l’état avant l’appel. Les pointeurs d’entrée/sortie ne sont valides que pendant le callback. Les exceptions C++ doivent être traitées à l’intérieur du callback. Effectuez les opérations sur le même terminal après le retour du callback.

| Résultat de l'appel | Traitement côté application |
| --- | --- |
| `feed()` ne consomme qu'une partie de l'entrée | Avance de `consumed_out` octets, traite les données en attente d'envoi et les requêtes de l'hôte, puis transmet à nouveau les octets reçus restants |
| L'envoi ou le traitement de fin retourne `BOXRIG_STATUS_WOULD_BLOCK` | Récupère avec `boxrig_terminal_output_peek()`, écrit dans le canal de communication, et consomme avec `boxrig_terminal_output_consume()` un nombre d'octets égal à celui des octets acceptés. Si une requête de l'hôte est en attente, y répond, puis réessaie la même opération |
| `BOXRIG_STATUS_LIMIT_EXCEEDED` lors de l'envoi | Une seule réservation dépasse la limite configurée. Divisez la chaîne de caractères à envoyer par des limites de caractères, ou ajustez `output_capacity` lors de la génération |

Le journal de réception brut n'est enregistré qu'une seule fois au moment où il est lu sur le canal de communication. Pour le journal converti ou les macros de réception, vous pouvez utiliser n'importe quel `hooks.received`. Le parseur notifie successivement les octets qu'il a reçus, y compris la séquence de contrôle, de sorte qu'il n'y a pas de doublons lors des tentatives répétées. La réception binaire telle que X/Y/ZMODEM est identifiée sur le canal de communication et transmise au traitement de transfert. Lors de l'envoi, avec l'un ou l'autre mode de conversion, `boxrig_terminal_send_bytes()` ajoute directement les octets spécifiés à la file d'envoi.

## Changer l'encodage des caractères pendant la connexion

1. Les nouvelles opérations de lecture et d'envoi sont temporairement interrompues. Les données déjà reçues avec l'ancien encodage des caractères sont traitées, et la collage déjà entamé est achevé. Si la session de communication contient des entrées en attente, on vérifie la disponibilité de la file d'attente et la présence d'une réponse de l'hôte, puis on poursuit le traitement avec `BOXRIG_SESSION_READY_NONE`.
2. Appelle `boxrig_terminal_finish_input()`. Le convertisseur reçoit `finish=true`, `input=NULL` et `length=0`. Les caractères inachevés sont traités selon la politique du convertisseur. Par exemple, si l'entrée se termine au milieu d'un caractère, vous pouvez retourner `�` (U+FFFD) pour les octets restants. Un canal terminé accepte la prochaine entrée dans son état initial.
3. `boxrig_terminal_finish_encoding_output()` permet de finaliser le côté émetteur, et l'ensemble des séquences de décalage d'arrêt nécessaires est également écrit dans le canal de communication. Si la valeur est `WOULD_BLOCK`, réessayez selon la procédure du tableau ci-dessus et envoyez l'intégralité de la sortie de l'ancien convertisseur.
4. Vous transmettez les inscriptions suivantes à `boxrig_terminal_set_encoding_hooks()`. Si la valeur est `NULL`, le système revient à l'UTF-8 standard. Si la valeur est `BOXRIG_STATUS_BUSY`, terminez le traitement en attente tout en conservant l'ancienne inscription, puis réessayez. En cas de remplacement réussi, vous pourrez afficher la même fenêtre ainsi que la suite de l'historique de défilement avec le nouvel encodage des caractères.

Avant de sauvegarder le point de contrôle, veuillez également annuler l’enregistrement selon cette procédure. L’état de conversion appartenant à l’application n’est pas pris en charge pour la sauvegarde, et l’export en cours d’enregistrement correspond à `BOXRIG_STATUS_BUSY`. Après la restauration, veuillez enregistrer un nouveau convertisseur avant de reprendre la communication. [Poursuite du terminal et de la session](./sessions.md#déplacer-un-terminal-en-cours-dexécution-vers-un-autre-processus)

## Migration des connexions existantes

Les applications qui utilisaient auparavant `boxrig_terminal_config.encoding` et `BOXRIG_ENCODING_SHIFT_JIS` doivent préparer et enregistrer un convertisseur adapté à la connexion. Lorsque vous déplacez une application qui effectue déjà la conversion au niveau de la couche de connexion vers le hook, transmettez directement les octets reçus depuis le canal de communication à `feed()` lors de la réception, et écrivez tels quels les octets récupérés de la file d'attente lors de l'envoi. La limite de vitesse de collage est calculée en fonction du nombre d'octets écrits dans le canal de communication après conversion.

Il existe un exemple d'assemblage en C++ qui enregistre réellement `TerminalTextStream` d'elder-terms. Lorsque l'on reçoit `日` ainsi que le premier octet incomplet en CP932, puis que l'on bascule en UTF-8 pour recevoir `語`, ce qui reste à l'écran et dans le journal après conversion est `日�語`. Le journal brut conserve les octets reçus à l'origine. Dans cet exemple, on peut également vérifier la réception par tronçons en ISO-2022-JP, la réponse à une requête en UTF-16LE, la colle envoyée par paquets de deux octets, ainsi que l'envoi de toutes les valeurs d'octet de 0 à 255. [Exemple de connexion du côté boxrig](../../tests/test_elder_terms_encoding.cpp), [Convertisseur d'elder-terms](https://github.com/kekyo/elder-terms/blob/254bddc8816b38f2e74a8baa22c971492053fcf1/elder-terms-terminal/src/terminal-sessions/terminal-text-stream.cpp)

```sh
make test-elder-terms-encoding ELDER_TERMS_DIR=../elder-terms
```

Si, dans la procédure de création de l'ancien SDK, vous avez spécifié `data/encoding/whatwg/LICENSE`, retirez cette référence de la liste des entrées du SDK, des cibles d'installation et de la vérification du paquet de distribution. Ce fichier était fourni avec la table de conversion Shift_JIS abandonnée. [Exemple de procédure de préparation de l'ancien SDK](https://github.com/kekyo/elder-terms/blob/254bddc8816b38f2e74a8baa22c971492053fcf1/scripts/prepare-boxrig.mts#L189)

[Réglages d'envoi et de réception](./terminal-io.md), [sommaire de la documentation](./index.md)

# Intégration dans Wayland natif

[English](../../en/platforms/wayland.md) · [العربية](../../ar/platforms/wayland.md) · [Español](../../es/platforms/wayland.md) · Français · [हिन्दी](../../hi/platforms/wayland.md) · [日本語](../../ja/platforms/wayland.md) · [한국어](../../ko/platforms/wayland.md) · [Português](../../pt/platforms/wayland.md) · [Русский](../../ru/platforms/wayland.md) · [简体中文](../../zh-CN/platforms/wayland.md)

L'utilisation de la version native Wayland de boxrig UI permet d'afficher le terminal en tant qu'enfant d'une surface détenue par l'application. Il s'agit d'une configuration combinant le rendu et la réception des entrées sur Wayland au sein de boxrig core, qui gère le contenu du terminal. Cette option est utilisée lorsque vous souhaitez construire une boucle d'événements Wayland sans passer par GTK. L'application gère display, la file d'événements dédiée, la surface parente et la configuration de niveau supérieur.

## Protocoles et bibliothèques requis

Le compiler utilise Wayland, xkbcommon, Pango/Cairo ainsi que wayland-protocols, qui est fixé dans le dépôt. Préparez le SDK avec `make install-wayland PREFIX=...`, puis vous pouvez effectuer le lien à l'aide des informations pkg-config de `boxrig-wayland`. Pour plus de détails, consultez le [guide de compilation](../building.md).

Le protocole obtenu au moment de l'exécution varie selon le compositeur. Jusqu'à ce que les fonctionnalités obligatoires soient réunies, le contexte est en cours d'initialisation, et les fonctionnalités d'entrée et de mise à l'échelle non prises en charge sont détectées à partir du diagnostic. La définition du protocole peut également être consultée dans les [wayland-protocols fixes](../../../deps/wayland-protocols).

## Préparer la surface et les composants

Voici un exemple de fonction qui crée une surface enfant afin de placer un terminal dans une surface parente préexistante. En plus de la surface parente, du terminal et du modèle UI, on prépare un contexte contenant les informations de connexion Wayland.

Lorsque l'on passe une connexion et une file d'attente dédiée à `boxrig_wayland_context_create()`, la recherche du registry commence de manière asynchrone. La fonction de génération elle-même n'effectue ni roundtrip ni lecture d'événements. Ce n'est qu'après avoir traité les événements et que le contexte est devenu READY que la partie de génération suivante est appelée. À `animations`, on passe le [runtime d'animation](../blinking.md) utilisé dans le même cycle.

```c
#include <boxrig/wayland.h>

boxrig_ui_status create_terminal_surface(boxrig_wayland_context *context,
    struct wl_surface *parent, boxrig_ui_model *model,
    boxrig_ui_animation_runtime *animations,
    boxrig_wayland_terminal_component **component_out)
{
    boxrig_wayland_terminal_component_config config =
        boxrig_wayland_terminal_component_config_default();
    config.animation_runtime = animations;
    return boxrig_wayland_terminal_component_create(
        context, parent, model, &config, component_out);
}
```

Un composant possède des surfaces enfant et des sous-surfaces. Il emprunte la surface parente, le contexte et le modèle. L'API actuelle repose sur le modèle de surface enfant. Le rendu vers n'importe quelle surface existante n'est pas traité par la même API de génération.

## Attente d'événements et rendu

Après le dispatch de la file d'attente dédiée, appelez `boxrig_wayland_context_dispatch()` et traitez les notifications reçues. Après avoir synchronisé les modifications apportées par la communication avec le modèle, appelez `frame()` du composant.

L'application effectue le flush vers le display et signale la réussite à `boxrig_wayland_context_note_flushed()`. Pour la procédure d'attente Wayland, incluant la préparation de la lecture et l'annulation, veuillez vous référer à [le véritable cycle d'événements](../../../examples/boxrig_term/wayland/event_loop.c). Les délais relatifs au display, au PTY, au presse-papiers, à l'IME, à la répétition des touches et au clignotement sont regroupés dans une seule attente.

Même si `frame_pending` est vrai, si `additional_dispatch` est faux, il se peut que l'on attende la libération du buffer ou le callback de frame. Répéter le rendu pendant cette période n'apportera aucun progrès.

## Taille · Facteur d'agrandissement · Décorations

Les positions et dimensions transmises à `allocate()` sont des coordonnées logiques de la surface. Le composant prépare une cible de rendu en pixels physiques adaptée au facteur de sortie. Il gère les facteurs entiers ainsi que le fractional scale lorsqu'il est disponible.

Lors d'un changement d'agencement d'un enfant, un commit du parent peut être nécessaire. Conformément à la requête extraite par `take_host_action()`, l'application effectue le commit du parent, puis renvoie la même revision à `complete_parent_commit()`. boxrig ne commite pas arbitrairement un parent qu'il emprunte.

La décoration de niveau supérieur relève de la responsabilité de l'application. La démo fournie utilise libdecor dans l'environnement disponible, mais ce n'est pas une condition obligatoire pour utiliser les composants de boxrig.

## Déplacer vers une autre surface parente

Avec `boxrig_wayland_terminal_component_request_reparent(component, parent, &revision)`, il est possible de demander le repositionnement vers la surface parente de la même connexion. Cette fonction s'applique aux composants ayant terminé leur première disposition. Tant pour le rendu en mémoire partagée que pour OpenGL, le composant conserve la surface enfant, la vue, la sélection, les paramètres d'affichage, le terminal ainsi que la session de communication.
Indiquez une surface parente valide. La surface elle-même et ses descendantes ne peuvent pas lui servir de parent.

`OK` indique l'acceptation de la requête. Afin de rompre le lien avec l'ancien parent au moment de l'acceptation, celui-ci peut être supprimé à ce stade. Le nouveau parent doit rester actif après l'achèvement du transfert, jusqu'à l'acceptation de la requête de transfert suivante ou à la suppression du composant. La surface enfant devient temporairement invisible pendant le transfert. Les conditions relatives aux relations parent-enfant et aux commits suivent la [spécification Wayland pour les subsurfaces](https://wayland.freedesktop.org/docs/html/apa.html#protocol-spec-wl_subsurface).

Avancez la `frame()` normale et commitez `action.parent` retourné par `take_host_action()`. Retournez la revision de cette requête à `complete_parent_commit()` et continuez l'envoi en file d'attente et le dispatch du contexte. Lorsque `effective_reparent_revision` du diagnostic correspond à la revision au moment de la requête, le serveur a traité le changement de parent.
Veuillez ne pas confondre cela avec l'achèvement de l'affichage à l'écran. Dans les notifications de fin de version ancienne, le nouveau transfert n'est pas terminé.

Lors du traitement d'entrée, de rendu et d'agencement, ou lors d'un autre transfert, il renvoie `BUSY` et conserve l'état précédent. Veuillez réessayer après la pression d'une touche ou d'une souris, après une entrée non confirmée et après une colle. En cas d'échec avant l'acceptation, l'ancien parent est conservé. Si la préparation d'une nouvelle relation après acceptation échoue en raison d'un manque de ressources, la requête est conservée et une nouvelle tentative est effectuée avec `frame()`. En cas de déconnexion, veuillez passer au traitement de terminaison normal.

Les saisies en cours de transfert sont abandonnées, et les saisies de l'ancienne génération mises en attente par l'application ne sont pas réenvoyées non plus. Si le focus du clavier se place sur le parent spécifié pendant l'attente de la fin, la saisie reprendra après la fin. Dans les autres cas, c'est à l'application de définir le focus de la destination. Après le transfert, le transfert des saisies vers le parent ne s'appliquera qu'au parent explicitement spécifié. Une fois l'emplacement de la destination déterminé, transmettez-le à `allocate()` et appliquez la modification du nombre de lignes et de colonnes à la destination de communication.

L'[exemple de transfert aller-retour](../../../examples/wayland/transfer.c) se déplace avec F6. Vous pouvez générer la version en mémoire partagée avec `make build/examples/wayland_transfer`, et la version OpenGL avec `make build/examples/wayland_transfer_opengl`.

## Entrée et presse-papiers

L'AUTO par défaut privilégie l'entrée via le compositeur lorsque la politique de suggestions n'est pas CLIENT et que text-input-v3 version 2 est disponible. Dans les autres cas, il détecte automatiquement IBus ainsi que fcitx 5/4. Il est également possible de spécifier explicitement le chemin d'entrée depuis l'application. Les résultats des chaînes de caractères périphériques, de l'affichage des suggestions et du chemin d'entrée sont consultés dans le contexte et lors du diagnostic du composant.

Le FD de transfert vers le presse-papiers est obtenu via `prepare_wait_sources()`, et l'état de préparation est transmis à `dispatch_wait_sources()`. Le FD est emprunté. Veuillez donc ne pas le fermer. Après Wayland ou après le dispatch du transfert, les sources d'attente sont récupérées à nouveau. Pour la connexion directe à l'IME, `prepare_ime_poll()` et `dispatch_ime_poll()` sont également utilisés.

L'API qui interdit l'entrée envoyée d'un composant vers le terminal est `boxrig_wayland_terminal_component_set_input_enabled(component, false)`. Chaque fois que l'entrée est interdite ou réactivée, la génération d'entrée change, et les touches en attente, la confirmation de l'IME, le presse-papiers en réception et le collage non démarré sont désactivés. Les touches maintenues enfoncées malgré l'interdiction ne sont pas envoyées tant qu'elles ne sont pas relâchées.
La sélection, la copie, le déplacement dans l'historique de défilement, les opérations locales de clavier et de souris, le rendu et les réponses aux requêtes adressées au terminal se poursuivent.

Si l'insertion du caractère de terminaison d'un paste déjà en cours n'est pas possible, la requête d'interdiction renvoie `BUSY` et l'état devient `STOPPING`. Continuez l'exécution du dispatch du contexte tout en traitant la sortie du core comme d'habitude. Lorsque l'état renvoyé par `get_input_state()` devient `DISABLED`, vous pouvez demander la reprise. La fin de l'arrêt est atteinte au moment où le caractère de terminaison nécessaire a été inséré dans le core. La fin de l'émission vers le canal de communication est gérée par l'hôte.
Même si l'appel est effectué depuis un callback en cours de traitement d'entrée, `BUSY` est retourné, mais dans ce cas, l'état n'est pas modifié. Comme le FD de transfert peut devenir invalide en raison de l'interdiction, veuillez reprendre l'objet à attendre.

## Sélection et arrêt d'OpenGL

La version OpenGL utilise `boxrig-wayland-ogl` et une [API de génération dédiée](../../../include/boxrig/wayland/opengl_component.h). Les entrées communes, l'agencement et la responsabilité du commit parent restent inchangés.

Lors de la terminaison, annulez l'inscription au mode veille et les appels de callback, détruisez le composant, et libérez le context. Ensuite, libérez la surface, la file d'attente et le display appartenant à l'application. La bibliothèque ne déconnecte pas le display emprunté.

[API publique de Wayland](../../../include/boxrig/wayland.h), [lancement de la démo](../boxrig_term.md), [sommaire de la documentation](../index.md)

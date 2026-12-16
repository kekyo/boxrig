# Intégration dans GTK 3/4

[English](../../en/platforms/gtk.md) · [العربية](../../ar/platforms/gtk.md) · [Español](../../es/platforms/gtk.md) · Français · [हिन्दी](../../hi/platforms/gtk.md) · [日本語](../../ja/platforms/gtk.md) · [한국어](../../ko/platforms/gtk.md) · [Português](../../pt/platforms/gtk.md) · [Русский](../../ru/platforms/gtk.md) · [简体中文](../../zh-CN/platforms/gtk.md)

En utilisant la version GTK de boxrig UI, vous pouvez placer des widgets de terminal dans une application GTK. Vous pouvez rendre les caractères et les images du terminal, ainsi que l'insertion par sélection, copie et IME, au sein de l'interface GTK. Le contenu du terminal est géré par boxrig core, tandis que GTK s'occupe de l'agencement des widgets et de l'entrée native. L'application relie la communication, la synchronisation du modèle et le traitement des trames.

## Version GTK et bibliothèques requises

Pour compiler avec GTK 3, utilisez la version 3.24 ou ultérieure. Avec GTK 4, utilisez la version 4.14 ou ultérieure. Les deux bibliothèques ont des types distincts. Liez votre application à la bibliothèque correspondant à la version de GTK qu’elle utilise.

| GTK | Installation du SDK | pkg-config | En-têtes publics |
| --- | --- | --- | --- |
| 3 | `make install-gtk3 PREFIX=...` | `boxrig-gtk3` | [gtk3.h](../../../include/boxrig/gtk3.h) |
| 4 | `make install-gtk4 PREFIX=...` | `boxrig-gtk4` | [gtk4.h](../../../include/boxrig/gtk4.h) |

Pour la préparation des dépendances et l'utilisation de `PREFIX`, consultez le [guide de compilation](../building.md).

## Placement des widgets

Voici la fonction qui, sous GTK 4, crée un widget terminal à ajouter à un conteneur existant. Il s'agit d'un extrait de la partie de génération appelée après avoir initialisé GTK, le terminal et le modèle UI. Une fois le widget placé et le traitement des frames ultérieur connecté, il est possible d'afficher les caractères et les images transmis au terminal.

```c
#include <boxrig/gtk4.h>

boxrig_ui_status create_terminal_widget(boxrig_ui_model *model,
    BoxrigGtk4TerminalWidget **widget_out)
{
    boxrig_gtk4_terminal_widget_config config =
        boxrig_gtk4_terminal_widget_config_default();
    return boxrig_gtk4_terminal_widget_create(model, &config, widget_out);
}
```

Ce qui est retourné est une référence flottante. Placez-la dans le conteneur GTK en cours d'utilisation et gérez la référence. Sous GTK 3, remplacez `gtk4`/`Gtk4` dans les en-têtes, les noms de types et les noms de fonctions par leurs équivalents GTK 3. Conservez le terminal et le modèle plus longtemps que le widget. Les règles de placement et de durée de vie propres à GTK suivent [la description de GtkWidget](https://docs.gtk.org/gtk4/class.Widget.html).

Le déploiement réel peut être consulté dans les [applications GTK 3](../../../examples/boxrig_term/gtk3/application.c) et les [applications GTK 4](../../../examples/boxrig_term/gtk4/application.c).

Pour spécifier une police dès la création, passez `boxrig_font_specification` à `initial_font` des paramètres. Si la valeur est `NULL`, la police par défaut est utilisée. Les données telles que le nom de la police sont copiées au moment de la création. Lorsque vous partagez une vue existante et un modèle, spécifiez une police ayant les mêmes dimensions de cellule. Par exemple, pour remplacer un widget arrêté, vous pouvez passer la spécification obtenue avec `get_font_specification()` du widget ancien.
Il est possible de générer tout en conservant les anciens widgets, ce qui permet d’éviter les situations où la génération échoue en raison d’une incohérence des dimensions de la police par défaut. Les identifiants de ressource des polices enregistrées depuis un fichier ou la mémoire sont propres à chaque widget et ne peuvent pas être réutilisés pour de nouveaux widgets.

## Relier la demande de frame à la communication

Le `frame_request_callback` des paramètres est une notification destinée à réserver le traitement pour la boucle principale de l'application. Il ne faut pas effectuer de rendu récursif depuis le callback. Il convient de regrouper les mêmes requêtes et de les traiter ultérieurement.

Dans ce traitement, on fait avancer la session et on appelle `boxrig_ui_model_synchronize()` puis `boxrig_gtk4_terminal_widget_frame()` dans cet ordre. Si GTK n'appelle que draw ou snapshot, les modifications du core ne sont pas synchronisées vers le modèle. `frame()` ne bloque pas et renvoie les tâches restantes ainsi que le planning des animations.

Pour un exemple concret de connexion de l'état de préparation de PTY au cycle principal de GTK, veuillez consulter [la source d'événements de GTK 4](../../../examples/boxrig_term/gtk4/event_source.c).

## Gestion de la taille et du défilement

Le layout est déterminé en fonction de la zone allouée par GTK. Le nombre de lignes et de colonnes souhaité est spécifié avec `set_preferred_grid()`, et le résultat réel de l'agencement est obtenu avec `get_layout()`. Après avoir appliqué la modification du nombre de lignes et de colonnes à la destination de communication, veuillez retourner `complete_grid_resize()` pour indiquer que l'opération est terminée.

La position de défilement peut être gérée à partir du modèle de barre de défilement commun à l'adjustment fourni par le widget. Si vous utilisez une barre propre à votre application, consultez [l'exemple GTK 3](../../../examples/gtk3/external_scrollbar.h) ou [l'exemple GTK 4](../../../examples/gtk4/external_scrollbar.h). Il s'agit d'exemples d'en-têtes à intégrer dans votre application, et non de programmes exécutables indépendamment.

## Choisir Cairo et OpenGL

La `render_policy` par défaut est Cairo. Il existe une configuration qui privilégie OpenGL, ainsi qu'une configuration qui rend OpenGL obligatoire. Cette dernière échoue si l'environnement de rendu requis n'est pas disponible. Toute prise en charge d'OpenGL peut être exclue du compiler avec `GTK_OPENGL=0`.

Une génération réussie ne signifie pas pour autant que l'initialisation du mode de rendu est terminée. Après que le widget a été réalisé et que le premier cadre a été achevé, vérifiez le mode réel avec `get_render_state()`. Traitez les cadres et les événements GTK jusqu'à ce que l'état `pending` pendant le changement soit résolu. En cas d'échec du changement, le mode de rendu précédent disponible peut être conservé.

## Déplacer vers une autre fenêtre

Lorsque vous déplacez le même widget terminal vers un autre conteneur, vous pouvez conserver la vue, la sélection, les paramètres d'affichage ainsi que la session de communication avec le terminal. Tant avec Cairo qu'avec OpenGL, utilisez les opérations standard d'extraction et d'ajout de GTK. Effectuez le déplacement depuis la boucle principale de GTK après le retour des appels de rappel d'entrée et de rendu.

Avant du retirer, conservez une référence au widget avec `g_object_ref_sink()` ou similaire. Si le parent direct de GTK3 est un GtkWindow, déplacez-le avec `gtk_container_remove()` et `gtk_container_add()`. Pour un GtkWindow de GTK4, retirez-le avec `gtk_window_set_child(window, NULL)` sur l'ancien parent, puis ajoutez-le avec la même fonction sur le nouveau parent.
Lorsque vous utilisez GtkBox, GtkScrolledWindow, etc., veuillez utiliser les API de suppression et d'ajout propres à chaque conteneur. Après l'ajout, libérez les références conservées par l'application et, si nécessaire, placez le focus sur le widget. Pour la gestion des références, consultez [la référence flottante de GObject](https://docs.gtk.org/gobject/floating-refs.html). Pour les modifications des relations parent-enfant, consultez [remove de GTK3](https://docs.gtk.org/gtk3/method.Container.remove.html) et [set_child de GTK4](https://docs.gtk.org/gtk4/method.Window.set_child.html).

Lors du retrait, mettez fin aux connexions d’entrée et aux entrées non confirmées, puis connectez-vous à une nouvelle fenêtre après le repositionnement. Vérifiez les entrées en attente de l’application par rapport à la génération de `get_input_state()` et n’envoyez pas à nouveau les entrées d’une génération antérieure. Jetez les collages non commencés ainsi que les anciennes réponses du presse-papiers. Les collages ayant commencé à être envoyés vers le terminal continueront d’envoyer le texte restant et la notification de fin, même après le transfert. Si vous appelez `quiesce()` pour le transfert, l’état passe à terminé et il n’est plus possible de reprendre.
La nouvelle disposition est reçue depuis GTK, et la modification du nombre de lignes et de colonnes est répercutée vers la destination de communication.

Les ressources de rendu OpenGL peuvent être libérées lors du retrait. Continuez le traitement des frames même après avoir été réalisé dans un nouveau parent, et vérifiez le mode de rendu ainsi que la préparation terminée avec `get_render_state()`. Conserver le même widget et conserver le même contexte GL sont deux conditions distinctes.

L'[exemple de transfert aller-retour](../../../examples/gtk/transfer.c) se déplace avec F6. Générez-le avec `make build/examples/gtk3_transfer` ou `make build/examples/gtk4_transfer`. Pour la version OpenGL, spécifiez `--gl` au démarrage. Dans cet exemple, vous pouvez vérifier l'entrée et la réponse vers le même PTY, le maintien des sélections et des paramètres, ainsi que la libération de l'ancienne fenêtre.

## Récupérer le texte à partir des technologies de support

Les widgets GTK 3 implémentent `AtkText`, et les widgets GTK 4 implémentent `GtkAccessibleText`. La publication du texte principal est désactivée par défaut. Dans les tests automatisés utilisant un logiciel de synthèse vocale ou l'obtention du texte principal, spécifiez `accessibility_enabled = true` dans les paramètres de génération. Pendant l'exécution, vous pouvez basculer avec `set_accessibility_enabled()` et récupérer la configuration avec `get_accessibility_enabled()`.
Lorsqu'il est désactivé, le texte en cours de publication est retiré, et la génération des données de texte ainsi que les notifications de modification sont interrompues. Lorsqu'il est réactivé, la plage d'affichage actuelle est publiée lors du prochain `frame()`. Pendant une sortie synchronisée, la publication est attendue jusqu'à l'achèvement de cette sortie. Cela n'affecte pas les fonctionnalités d'assistance standard de GTK, telles que les menus et les boutons. Même lorsqu'il est activé, si aucun changement n'est apporté au texte, aux attributs des caractères, à l'agencement, à la sélection ou à la position du curseur, les données de texte déjà publiées sont réutilisées. Le texte n'est pas regénéré uniquement en cas de clignotement ou d'affichage de texte en cours de composition par un IME.

Via AT-SPI, il est possible d'obtenir le texte affiché, le caret correspondant au curseur du terminal, ainsi que la sélection et les attributs de caractère par affichage. La position du texte est exprimée en unités scalaires Unicode. Les cellules continues de caractères à largeur complète ne sont pas ajoutées au nombre de caractères, et les caractères combinés font l'objet d'un comptage de leurs scalaires respectifs. La zone d'affichage des caractères pouvant être obtenue avec GTK 3 correspond aux cellules occupées par les graphèmes.

Le corps du texte ne comprend pas l'ensemble de l'historique de défilement, y compris les lignes situées dans la zone d'affichage. Il suit les déplacements dans l'historique, les changements d'écran alternatif ainsi que le réajustement du saut de ligne dû à une modification de la largeur. Le saut de ligne automatique n'ajoute pas de saut de ligne. Il renvoie LF pour les sauts de ligne réels et les lignes vides. Les cellules de fin de ligne inutilisées sont omises, mais les espaces explicitement émis et les espaces en début de ligne sont conservés. Les textes en cours de composition de l'IME ne sont pas inclus dans le corps du texte.

Lorsqu'une application traite `frame()`, elle notifie les modifications du texte, du curseur et de la sélection. Pendant une sortie synchrone, elle conserve le texte précédent et ne renvoie pas à nouveau le texte uniquement en cas de clignotement. Pendant une notification de suppression, le texte ancien est accessible. Pendant une notification d'insertion, le texte nouveau est accessible. Si le curseur se trouve en dehors de la zone d'affichage, la fonction renvoie la position à la fin du texte. Elle ne prend pas en compte les déplacements du curseur ni les modifications de sélection provenant d'outils d'assistance, et n'engendre pas d'entrée pour le processus enfant.

La quantité maximale de texte principal et d'informations de position pouvant être publiée en une seule fois est de 16 MiB. Si ce plafond est dépassé, `frame()` renvoie `BOXRIG_UI_LIMIT_EXCEEDED` et conserve le texte principal précédent. Pour les contrats des API de récupération, veuillez consulter [AtkText](https://docs.gtk.org/atk/iface.Text.html) et [GtkAccessibleText](https://docs.gtk.org/gtk4/iface.AccessibleText.html).

GTK 4 prend en charge les chaînes de caractères, le curseur, la sélection, les attributs de caractères et les notifications de modification pour la version minimale 4.14. Il ne fournit pas l’obtention de coordonnées à partir de 4.16, ni les modifications de curseur et de sélection à partir de 4.22. Même sous GTK 4.14, l’obtention des chaînes de caractères via AT-SPI ainsi que la génération de chaînes de caractères à lire par Orca ont été vérifiées. Lorsque seuls les attributs de caractères ont changé, il est possible d’obtenir les nouveaux attributs, mais GTK 4.14 ne dispose pas d’une API de notification publique dédiée aux attributs.
Les opérations et notifications disponibles suivent [l'API par version de GtkAccessibleText](https://docs.gtk.org/gtk4/iface.AccessibleText.html).

## Points d'attention concernant les entrées et les suppressions

Le choix de l'IME est indépendant du mode de rendu. Spécifiez vos préférences avec `ime_policy` et `candidate_policy`, puis vérifiez le chemin d'entrée réel ainsi que l'affichage des candidats avec `get_ime_state()`. L'entrée sur un terminal normal et l'entrée dans un document éditable appartenant à une application sont des connexions distinctes.

Pour interdire temporairement les entrées utilisateur, utilisez `set_input_enabled(widget, false)`. Cela arrête les événements clavier, de confirmation IME, de collage et de rapport de souris destinés au terminal pour le widget concerné, mais le sélecteur, la copie, les déplacements dans l'historique de défilement, le rendu ainsi que la réponse du terminal se poursuivent. Pour réactiver, utilisez `true` avec la même fonction. Les réponses IME et au presse-papiers avant l'interdiction sont abandonnées après réactivation, et les touches maintenues pendant l'interdiction ne sont pas envoyées tant qu'elles ne sont pas relâchées.

Si l'extrémité d'un paste déjà en cours ne peut pas être ajoutée au buffer d'envoi, la requête d'interdiction est acceptée, puis `BUSY` est retourné. Tant que `get_input_state()` retourne `STOPPING`, continuez le traitement normal des trames, puis reprenez une fois que l'état devient `DISABLED`. Si la requête provient d'un callback en cours de traitement de l'entrée, `BUSY` est également retourné, mais dans ce cas, l'état n'est pas modifié. `DISABLED` correspond à l'état où l'extrémité a été placée dans le core, et ne signifie pas que l'envoi vers la destination de communication est terminé.
Les données déjà transmises au core, ainsi que les entrées d'autres widgets utilisant le même terminal, ne relèvent pas de cette API.

Lors de la destruction, annulez la réservation du cadre et les références du côté communication, puis arrêtez le nouveau traitement avec `quiesce()` avant de détruire le widget. Ne libérez pas le modèle et le terminal au préalable. `quiesce()` ne peut pas être annulé.

[API de GTK 3](../../../include/boxrig/gtk3/terminal_widget.h), [API de GTK 4](../../../include/boxrig/gtk4/terminal_widget.h), [sommaire de la documentation](../index.md)

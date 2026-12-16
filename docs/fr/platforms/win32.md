# Intégration dans une application Win32

[English](../../en/platforms/win32.md) · [العربية](../../ar/platforms/win32.md) · [Español](../../es/platforms/win32.md) · Français · [हिन्दी](../../hi/platforms/win32.md) · [日本語](../../ja/platforms/win32.md) · [한국어](../../ko/platforms/win32.md) · [Português](../../pt/platforms/win32.md) · [Русский](../../ru/platforms/win32.md) · [简体中文](../../zh-CN/platforms/win32.md)

En utilisant le composant Win32 de boxrig UI, il est possible d' placer une fenêtre enfant de terminal à l'intérieur d'un `HWND` existant. Les caractères et images interprétés par boxrig core sont affichés, et l'interface peut être manipulée au moyen de touches, de la souris et d'un IME. Les mêmes opérations d'entrée, d'agencement et de gestion des frames sont disponibles pour le rendu standard, OpenGL et Direct3D 11.

La fenêtre parente et la boucle de messages sont fournies par l'application. Lorsque l'on exécute un shell, on connecte un PTY, mais il est également possible de s'en servir avec uniquement une chaîne de caractères fixe ou un canal de communication personnalisé.

## SDK et architecture cible

Le SDK est généré séparément pour amd64 et i686. La version standard utilise `make install-win32-amd64 PREFIX=...`, tandis que la version 32 bits utilise une cible dont la terminaison est `i686`. Assurez-vous que les architectures de l'application à lier et du SDK soient compatibles.

Les exigences système diffèrent pour core, UI et PTY. Le fait que UI fonctionne ne signifie pas que le ConPTY fourni avec le système d'exploitation est utilisable. Pour la génération et le lien du SDK, consultez le [guide de compilation](../building.md). Pour la connexion de la console virtuelle, consultez la [session](../sessions.md).

## Placer dans la fenêtre parente

Voici un exemple de fonction permettant de créer une fenêtre enfant terminal à l'intérieur d'une fenêtre parente existante. Vous transmettez la fenêtre parente créée sur le même thread UI, ainsi que le modèle UI qui référence le terminal. Il s'agit d'un extrait de la partie de génération. Veuillez donc relier l'agencement et le traitement des frames de messages conformément aux explications qui suivent.

```c
#include <boxrig/win32.h>

boxrig_ui_status create_terminal_child(HINSTANCE instance, HWND parent,
    boxrig_ui_model *model, boxrig_win32_terminal_component **component_out)
{
    boxrig_win32_terminal_component_config config =
        boxrig_win32_terminal_component_config_default();
    return boxrig_win32_terminal_component_create_child(
        instance, parent, model, &config, component_out);
}
```

Après génération, allouez une zone et activez l'affichage. Le composant possède la fenêtre enfant et la vue, tandis que le parent et le modèle les empruntent. Avec `create_on_target()`, qui se connecte à une cible de rendu appartenant à l'application, le transfert des messages ainsi que la durée de vie de la cible de rendu relèvent également de la responsabilité de l'application.

## Traitement des messages et rendu

Appelez `pretranslate_message()` depuis la boucle des messages et vérifiez si le message a été traité. Si le résultat de l'entrée transférée directement par l'application est `BLOCKED`, conservez cette entrée et réessayez après récupération de la capacité. Enregistrez également la génération de l'entrée lors de sa conservation, et lorsque la génération retournée par `get_input_state()` change, supprimez l'entrée ancienne. Traitez les messages des fenêtres parentes et sœurs par l'application comme d'habitude.

Nous exécutons successivement le traitement de la session, la synchronisation du modèle et `frame()` des composants. En l'absence d'`additional_dispatch`, nous attendons collectivement les messages natifs, l'activité de PTY et l'achèvement du rendu requis.

Selon le mode de rendu, `activity_handle()` renvoie un handle. `dispatch_activity()` n'est appelé que lorsque, en attente, la notification associée à ce handle est reçue. Il ne s'agit pas d'un usage visant à appeler la fonction sans attendre la notification afin de faire progresser le rendu. Pour l'ensemble de la connexion, veuillez consulter [exemple de composant](../../../examples/win32/component.c).

## Interdire temporairement les entrées

L'entrée peut être désactivée avec `boxrig_win32_terminal_component_set_input_enabled(component, false)`. Cela arrête les touches non envoyées au terminal, la confirmation de l'IME et le collage depuis le presse-papiers. La sélection, la copie, la navigation dans l'historique de défilement, le rendu et le routeur d'entrée de l'application restent disponibles.

`get_input_state()` renvoie l’état de la saisie (`ENABLED`, `STOPPING` ou `DISABLED`) et son numéro de génération. Si le tampon d’envoi ne peut pas accueillir le marqueur de fin d’un collage en cours, la demande de désactivation renvoie `BUSY` et l’état passe à `STOPPING`. Réessayez avec `frame()` et réactivez la saisie avec `true` une fois l’état `DISABLED` atteint. Si vous faites la demande depuis la fonction de rappel de saisie, elle renvoie également `BUSY`, sans modifier l’état.
Les octets insérés dans le core avant l'interdiction sont conservés, et le core répond également aux requêtes du terminal. Veuillez vérifier du côté de l'application que l'évacuation vers la destination de transmission est terminée.

Les touches qui traversent une période d’interdiction puis une reprise ne sont pas envoyées au terminal tant qu’elles ne sont pas relâchées. L’ancien `WM_CHAR` est supprimé jusqu’à la nouvelle pression après la reprise, et la confirmation de l’IME n’est pas acceptée jusqu’au début d’une nouvelle conversion ou d’une nouvelle reconversion. Appliquez également la génération d’entrée en cours de conservation aux messages natifs mis en attente par l’application ainsi qu’aux callbacks de composition appelés directement. Pendant l’interdiction, le contexte IMM est temporairement retiré de la fenêtre, puis rétabli lors de la reprise et de la libération.
Pendant cette période, l'application doit maintenir en vie le contexte emprunté et ne pas modifier l'association. Cette condition d'emprunt est conforme au [contrat de durée de vie d'ImmAssociateContext](https://learn.microsoft.com/en-us/windows/win32/api/imm/nf-imm-immassociatecontext).

## Déplacer vers une autre fenêtre parente

Avec `boxrig_win32_terminal_component_reparent(component, parent)`, vous pouvez déplacer la fenêtre enfant qu'il possède vers un autre parent. La même API est utilisée pour le rendu standard, OpenGL et Direct3D 11. Il conserve l'HWND enfant, la vue, la sélection, les paramètres d'affichage et la session de communication avec le terminal.

Créez le parent dans le même processus et le même thread UI, et configurez-le avec la même prise en compte du DPI que l’enfant. `create_on_target()` utilisé sur soi-même, sur ses descendants ou sur un objet emprunté n’est pas concerné. Pour les contraintes liées au changement de parent et à la prise en compte du DPI imposées par le système d’exploitation, consultez la [spécification de SetParent](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setparent).

Lors de la pression d'une touche ou d'une souris, de la capture d'entrée, de l'entrée non confirmée d'un IME, de la collation, des rappels de rendu et d'entrée, etc., `BUSY` est retourné. Une fois ce traitement terminé, veuillez réessayer dans la boucle d'événements. Les entrées mises en attente par l'application sont abandonnées lorsque la génération de `get_input_state()` change.

Si la valeur est `OK`, l'échange du parent est terminé et l'ancien parent peut être supprimé. En cas d'échec, l'ancien parent est conservé. Le nouveau parent doit rester actif jusqu'au prochain transfert ou jusqu'à la suppression du composant. Comme l'agencement et le nombre de lignes et de colonnes ne changent pas, transmettez la zone de destination à `allocate()`. Le focus doit être spécifié séparément avec `request_focus()`. Si le DPI de la destination change, il est également nécessaire de mettre à jour la taille de la police dans la section suivante.

[L'exemple de transfert aller-retour](../../../examples/win32/transfer.c) déplace la même session ConPTY entre deux fenêtres avec F6. Il peut être généré avec `make build/win32/amd64/examples/win32_transfer.exe`. Pour la version 32 bits, remplacez `amd64` par `i686` dans le chemin.

## DPI et redimensionnement

Transmettre la zone client réelle à `allocate()` et refléter le nombre de lignes et de colonnes définitif dans le terminal et le PTY. Comme les dimensions des cellules changent également en fonction des modifications du DPI ou de la police, ne continuez pas à calculer le nombre de colonnes à partir des anciennes dimensions. Lorsque le DPI de sortie change, mettez à jour `dpi_x` et `dpi_y` des paramètres obtenus via `get_font_rendering_policy()`, puis transmettez-les à `set_font_rendering_policy()`.
Ensuite, transmettez la nouvelle zone à `allocate()` et terminez la requête de mise en page comme d'habitude. L'API de déplacement elle-même ne récupère pas le DPI et conserve les paramètres de police. Il n'existe qu'un seul facteur déterminant pour le nombre de lignes et de colonnes par rapport au modèle.

Lorsqu'un parent se déplace sur l'écran, cela se reflète également dans la position de la fenêtre candidate. `resynchronize_ime_placement()` est une API qui notifie à nouveau la position de l'IME après son déplacement. Celle-ci ne réalise pas elle-même de rendu ni de synchronisation du modèle.

## Sélectionner le mode de rendu

| Utilisation | API et guide |
| --- | --- |
| Affichage Win32 standard | `create_child()` de cette page |
| Fenêtre enfant OpenGL | [Composant OpenGL](../../../include/boxrig/win32/opengl_component.h) et [mode de rendu](../renderers.md) |
| Fenêtre enfant Direct3D 11 | [Composant Direct3D 11](../d3d11-component.md) |
| Cible de rendu Direct3D propriétaire de l'application | [Rendu Direct3D 11](../d3d11-renderer.md) |

Même en changeant de mode, le terminal et le modèle peuvent être conservés. Libérez le pouvoir de décision sur le layout et les ressources de rendu détenus par l'ancien composant, puis connectez le nouveau composant.

## Transparence et conditions de la fenêtre parente

Le paramètre qui applique un alpha à l'arrière-plan du terminal et le paramètre qui rend le niveau supérieur transparent vers le bureau sont distincts. Une configuration de la fenêtre parente adaptée au mode de rendu est nécessaire, et les composants ne modifient pas le style de la fenêtre parente.

Un exemple de rendu standard se trouve dans [host_opacity.c](../../../examples/win32/host_opacity.c), et un exemple de Direct3D 11 se trouve dans [guide dédié](../d3d11-component.md#transparence-et-modification-de-la-taille). Ne considérez pas qu'une opération est réussie uniquement sur la base de la valeur définie. Récupérez l'état réel de transparence.

## Vérification du déverrouillage et des destinations de distribution

Dans le thread UI créé, arrêtez l’enregistrement en attente et les entrées, puis détruisez le composant. Ensuite, libérez les ressources du modèle, du terminal et du parent. S’il existe une session de communication, arrêtez-la également avant le terminal et le PTY.

Lors du déploiement, on vérifie séparément la disponibilité de l'API de rendu, du GPU et de ConPTY. Un exemple d'installation ainsi que les détails de l'API publique sont accessibles via les [en-têtes Win32](../../../include/boxrig/win32.h) et le [compilation du SDK](../building.md).

[sommaire de la documentation](../index.md)

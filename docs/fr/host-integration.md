# Traitement des requêtes du terminal vers l'hôte

[English](../en/host-integration.md) · [العربية](../ar/host-integration.md) · [Español](../es/host-integration.md) · Français · [हिन्दी](../hi/host-integration.md) · [日本語](../ja/host-integration.md) · [한국어](../ko/host-integration.md) · [Português](../pt/host-integration.md) · [Русский](../ru/host-integration.md) · [简体中文](../zh-CN/host-integration.md)

En fonction de la séquence de contrôle envoyée par un programme exécuté dans le terminal, il est possible de modifier le titre de la fenêtre ou d'utiliser le presse-papiers ainsi que les notifications du bureau. C'est boxrig core qui analyse les requêtes, tandis que c'est l'application qui intègre le terminal qui manipule réellement le système d'exploitation. Tout comme pour le rendu et la réception des entrées, l'application peut choisir quelles opérations autoriser et comment se connecter au système d'exploitation.

## Réception des exigences telles que les titres

La fonction `boxrig_terminal_host_item_peek()` lit la première requête. Il est possible d’obtenir le type, les flags, le payload avec sa longueur, ainsi que l’ID de requête si nécessaire. Les données empruntées restent valides jusqu’à la prochaine modification du terminal. Par conséquent, si vous les conservez de manière asynchrone, copiez les éléments nécessaires.

Voici une fonction destinée aux applications qui ne fournissent pas d'interopérabilité avec le système d'exploitation et qui traitent l'élément en tête de file. Lorsqu'on lui transmet le terminal après y avoir inséré les données reçues, elle extrait la requête de la file d'attente et, si une réponse de confirmation est nécessaire, renvoie « indisponible ». Elle peut également être utilisée dans une configuration ne comprenant que le core, sans fenêtre.

```c
#include <boxrig/terminal.h>

boxrig_status discard_host_item(boxrig_terminal *terminal)
{
    boxrig_host_item item;
    if (!boxrig_terminal_host_item_peek(terminal, &item))
        return BOXRIG_STATUS_OK;

    /* Copy the ID before consuming the borrowed queue item. */
    uint64_t request_id = item.request_id;
    boxrig_status status = boxrig_terminal_host_item_consume(terminal);
    if (status != BOXRIG_STATUS_OK || request_id == 0) return status;
    return boxrig_terminal_complete_host_request(terminal, request_id,
        BOXRIG_HOST_REQUEST_UNAVAILABLE, NULL, 0);
}
```

L'ID de requête des éléments qui n'ont pas besoin d'une réponse de fin, tels que les titres et les sonneries, est 0. Le titre comprend l'objet de la fenêtre/icône ainsi que les flags de sauvegarde et de restauration.

## Gestion de la demande de modification du nombre de lignes et de colonnes

`CSI 8 ; rows ; columns t` est notifié sous la forme `BOXRIG_HOST_ITEM_GRID_RESIZE`. Le type de `item.grid_resize` est `boxrig_grid_size_request`, qui conserve les spécifications respectives des lignes et des colonnes. Cette valeur peut être copiée directement et conservée.

| Spécification | mode | Interprétation sur l'hôte |
| --- | --- | --- |
| Omission | `BOXRIG_GRID_SIZE_KEEP` | Conserver les dimensions actuelles lors du traitement |
| Entier positif | `BOXRIG_GRID_SIZE_EXPLICIT` | Nombre de lignes et de colonnes spécifiés par `cells` |
| `0` | `BOXRIG_GRID_SIZE_DISPLAY` | Déterminer le nombre de lignes et de colonnes à partir des dimensions de l'affichage |

Par exemple, `CSI 8 ; ; 132 t` demande 132 colonnes tout en conservant le nombre de lignes. La distinction entre omission et `0` suit [la spécification d'XTerm](https://invisible-island.net/xterm/ctlseqs/ctlseqs.html). La valeur explicite va de `1` à `UINT32_MAX`. Le core ne redimensionne pas l'écran ni l'historique de défilement lors de la réception. L'application doit vérifier les autorisations et les limites de ressources, puis déterminer le nombre réel de lignes et de colonnes.

Dans l'UI commune, vous pouvez passer le nombre de lignes et de colonnes autorisé à `boxrig_ui_view_set_preferred_grid()` de la vue disposant de l'autorité de layout. Les dimensions de la fenêtre sont ajustées à l'aide de l'action de layout et de la révision existantes, puis la grille finalisée est reflétée dans le core et le canal de communication. En cas de refus, il suffit de consommer l'élément host. L'ID de requête est `0`. Aucune appel à l'API de finition ni réponse au terminal n'est nécessaire.
Les adaptateurs hôtes X11 et Win32 standard ainsi que le terminal fourni consomment les données sans appliquer les modifications de taille provenant du destinataire de la communication. Les applications utilisant une politique personnalisée doivent traiter cet élément lors du traitement de la file d'attente hôte.

Si la file d'attente de l'hôte est pleine, `feed()` renvoie `WOULD_BLOCK` comme pour une requête normale. Après avoir traité la file d'attente, réinsérez les données non consommées à partir de `consumed_out`.

## Retourner une réponse et une confirmation

Une requête qui doit être terminée ne renvoie le résultat qu'une seule fois, avec le même identifiant, après avoir été consommée. Il est possible de distinguer le succès, le rejet en raison de la politique de l'application et l'indisponibilité en tant qu'environnement.

Les requêtes de lecture peuvent faire attendre les envois ultérieurs afin de préserver l'ordre des réponses. Veuillez également renvoyer un statut d'achèvement pour les requêtes qui ne sont pas exécutées. Vous ne pouvez pas renvoyer un statut d'achèvement pour les ID restant dans la file, les ID inconnus ou les ID ayant déjà été achevés. Les données lues en cas de succès sont soumises à la limite de taille indiquée par la requête.

## Gestion du presse-papiers

Dans OSC 52, les requêtes d'écriture et de lecture sont reçues. Il convient de traiter séparément la configuration de la capacité de réception et l'accès au presse-papiers du système d'exploitation. L'application autorise en fonction de l'usage prévu, puis renvoie le résultat de la lecture ou un refus.

La colle normale depuis l'UI peut également devenir asynchrone. Lors de la terminaison, veuillez arrêter le traitement de manière à ce que la notification de fin ne fasse pas référence à un terminal ou une fenêtre déjà supprimés. Lorsque vous utilisez l'arrêt et la suppression des composants standard, respectez les contrats de chaque environnement.

## Gestion des liens et du répertoire de travail

L'URI d'OSC 7 est le répertoire de travail signalé par la destination de communication. Le lien d'OSC 8 est une information associée à la cellule. Aucun des deux ne provoque, par simple réception, de modification du répertoire de l'hôte ni d'ouverture d'un navigateur.

L'opération d'ouverture d'un lien associe l'opération choisie par l'application, telle qu'un clic de l'utilisateur. Le type d'URI autorisé ainsi que la méthode de lancement sont également déterminés par l'application. Pour les opérations concrètes du terminal associé, veuillez consulter [boxrig_term](./boxrig_term.md).

## Connecter les notifications de bureau

Les notifications OSC 99 comportent des conditions d'affichage telles que le titre, le corps, l'identifiant, le niveau d'urgence et le focus. Les requêtes normalisées de core peuvent être connectées à une [API de diffusion des notifications](../../include/boxrig/ui/notification_dispatch.h) commune ainsi qu'à des providers spécifiques à l'environnement.

Le fournisseur de notifications Linux est un module optionnel qui utilise GLib/GIO. Installez-le avec `make install-notification PREFIX=...` et liez `boxrig-notification`. Le fournisseur de notifications n'est pas obligatoire simplement parce que vous utilisez des widgets GTK. Veuillez également gérer le cas où aucun service de notifications n'est disponible.

## Autoriser les données d'images externes

Le transfert de fichiers d'images Kitty ou via la mémoire partagée n'est pas une fonction permettant au core d'ouvrir directement un fichier arbitraire. La requête `GRAPHICS_DATA` contient le nom, l'offset, la taille, la capacité, la requête de suppression après lecture, etc. L'hôte détermine si l'autorisation de lecture et de suppression est accordée, puis renvoie le résultat.

Même lors de l'utilisation des [API auxiliaires POSIX](../../include/boxrig/posix.h), la politique d'autorisation relève de la responsabilité de l'appelant. Ne confondez pas le fait d'avoir pu lire les données, d'avoir autorisé la suppression, et d'avoir renvoyé une indication de fin au terminal.

## Définir la politique d'autorisation de l'application

Les fonctionnalités qui affectent l'environnement de l'utilisateur sont autorisées individuellement en fonction de l'usage de l'application. Par exemple, si l'application ne sert qu'à afficher des journaux, il est possible de ne refléter que le titre et de rendre indisponibles la lecture du presse-papiers ainsi que l'utilisation de données d'images externes.

La limite de capacité du core ne remplace pas l'autorisation du hôte. De plus, les paramètres initiaux choisis par le terminal associé ne constituent pas la politique de l'ensemble de la bibliothèque. Veuillez implémenter l'ordre des requêtes en cours de maintien, des réponses non envoyées et de la terminaison en coordination avec la [session de communication](./sessions.md).

[API des requêtes hôte](../../include/boxrig/terminal.h), [sommaire de la documentation](./index.md)

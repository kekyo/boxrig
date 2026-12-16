# Concepts de base de boxrig

[English](../en/architecture.md) · [العربية](../ar/architecture.md) · [Español](../es/architecture.md) · Français · [हिन्दी](../hi/architecture.md) · [日本語](../ja/architecture.md) · [한국어](../ko/architecture.md) · [Português](../pt/architecture.md) · [Русский](../ru/architecture.md) · [简体中文](../zh-CN/architecture.md)

En utilisant boxrig, vous pouvez créer des applications qui intègrent un terminal dans une interface existante, ainsi que des programmes qui analysent la sortie du terminal sans ouvrir d'interface. Choisissez boxrig core et boxrig UI en fonction de votre usage, et connectez le canal de communication lorsque vous communiquez avec un shell, etc. Cette page explique les traitements que l'on peut confier à la bibliothèque ainsi que les parties que l'application doit fournir.

## Rôles du noyau, de l'interface utilisateur et de la communication

boxrig core interprète la séquence de octets reçue et gère les caractères, les couleurs, le curseur ainsi que l'état de l'écran et de l'historique de défilement. Comme il ne dépend ni du système de fenêtres ni des périphériques d'entrée/sortie, il est possible d'effectuer un rendu personnalisé à l'aide des résultats du core, même dans des environnements d'affichage non pris en charge par boxrig UI. Il est également possible de sauvegarder et de rechercher des chaînes de caractères sans utiliser l'écran, ou de surveiller une sortie spécifique.

boxrig UI est une bibliothèque permettant d'afficher l'état du core et de recevoir des entrées provenant des touches, de la souris et de l'IME. En utilisant des sous-fenêtres X11 ou Win32, des widgets GTK et des surfaces filles Wayland, il est possible d'insérer le terminal dans des applications existantes. Pour la communication, il suffit d'ajouter une session ou de connecter le traitement de communication propre à l'application.

Dans l'API publique, ces rôles sont gérés par les objets suivants.

| Composant | Rôle | Ce que l'application doit fournir |
| --- | --- | --- |
| `boxrig_terminal` du noyau | Interprète les données reçues et gère l'écran, les attributs des caractères, le curseur et l'historique de défilement | Données reçues et événements d'entrée. Récupération et traitement des résultats |
| `boxrig_ui_model` | Transmet les modifications du terminal à chaque vue | Appel de synchronisation après mise à jour du terminal |
| Vues et composants de l'UI | Gère l'agencement des caractères, le rendu, la sélection, l'IME, etc. | Fenêtre parente, agencement, traitement des événements, moment d'avancer le rendu |
| `boxrig_session` | Poursuivre l'envoi et la réception entre un canal de communication non bloquant et un terminal | Canal de communication, traitement en attente, politique de terminaison |

X11, GTK et PTY ne sont pas nécessaires pour la réutilisation du core. utf8proc, libpng et zlib sont fournis pour le traitement Unicode et le décodage d'images, et ils sont intégrés à la bibliothèque du core. Pour les conditions relatives à chaque bibliothèque, veuillez consulter [Conditions de distribution](./reference/distribution.md#licences-tierces-et-provenance).

## Données du terminal jusqu'à l'écran

Par exemple, si vous souhaitez afficher « Hello rouge », vous transmettez la séquence de contrôle de spécification de couleur ainsi que la chaîne de caractères à `boxrig_terminal_feed()`. Le noyau interprète la séquence de contrôle et enregistre le caractère ainsi que l'attribut rouge dans la cellule. Cette séquence d'octets est interprétée de la même manière, que vous la transmettiez directement depuis l'application comme dans [l'exemple d'implémentation du README](../../README_fr.md#exemples-dintégration), ou que vous la receviez depuis le destinataire de la communication.

Lorsque vous utilisez l'UI, appelez ensuite `boxrig_ui_model_synchronize()` et effectuez le rendu lors du traitement des frames des composants. Le rendu n'est pas automatiquement effectué par le simple chargement des données.

```mermaid
flowchart LR
    child["Processus enfant"] -->|"Octets reçus"| session["Communication"]
    session -->|feed| terminal["État du terminal"]
    terminal -->|synchronize| model["Modèle d’interface"]
    model --> view["Vue"]
    view -->|frame| window["Écran"]
```

Lorsque vous n'utilisez que le core, vous obtenez le caractère, la largeur et les attributs de la cellule avec `boxrig_terminal_get_cell()` et effectuez vous-même le rendu. La cellule est l'unité de stockage à l'écran. En raison de la présence de caractères combinés et de caractères larges, une seule position de code Unicode ne correspond pas toujours à une cellule.

## Données de la saisie de touche à l'envoi

Les entrées telles que les touches, la souris et le collage sont transmises à `boxrig_terminal_send_*()`. Le noyau génère les données à envoyer en fonction du mode terminal actuel. Par exemple, la séquence d’octets à envoyer pour les touches de curseur varie selon le mode choisi par le programme dans le terminal.

La chaîne de bytes générée est extraite de la file d'attente de sortie et envoyée à l'interlocuteur de communication. La réponse à la requête reçue est également insérée dans cette file d'attente de sortie. L'utilisation d'une session permet de relier des traitements comprenant des écritures partielles et des attentes d'envoi.

Le titre de la fenêtre, le presse-papiers, les notifications, etc., ne peuvent pas être implémentés uniquement avec les cellules de l'écran. Les requêtes sont récupérées depuis le core, puis traitées conformément à la politique de l'application. Veillez à distinguer les opérations gérées par les composants UI des requêtes transmises au côté hôte.

## Modèle et plusieurs vues

Plusieurs vues peuvent être connectées à un même terminal. Le contenu du terminal est partagé, tandis que les paramètres propres aux vues, tels que la sélection et la couleur d'affichage, sont gérés individuellement. `boxrig_ui_model_synchronize()` diffuse les modifications du terminal à toutes les vues actuelles.

Le nombre de lignes et de colonnes du terminal est égal à un. Lorsque plusieurs fenêtres sont connectées au même terminal, il est spécifié quelle vue détermine le nombre de lignes et de colonnes. Lorsqu'une demande de redimensionnement est générée lors d'un changement d'agencement, les tailles du terminal et de la partie avec laquelle la communication est établie sont modifiées, et le succès ou l'échec du traitement est renvoyé au composant.

La position de défilement fait partie de l'état du terminal. Lorsque plusieurs vues font référence au même terminal, elles n'ont pas d'historiques de défilement distincts.

## Droits de propriété et terminaison

La question de savoir qui détruit l'objet généré est définie pour chaque API. Les relations communes sont les suivantes.

| Objet | Ce à quoi il fait référence | Conditions de libération |
| --- | --- | --- |
| Modèle UI | terminal | Libérer en premier la vue connectée |
| Composant UI | modèle, fenêtre parente, connexion spécifique à l'environnement | Ne pas détruire le modèle et la fenêtre parente tant qu'ils sont utilisés |
| Session | terminal et canal de communication | La propriété du canal de communication suit la méthode de création et les paramètres |
| Référence de cellule | données caractères au sein du terminal | Ne pas conserver au-delà de la prochaine modification du terminal |

En règle générale, libérez les composants, les modèles et le terminal dans cet ordre, puis fermez la fenêtre parente ou la connexion d'écran. Lorsqu'une session est connectée à un terminal, mettez fin à la session avant de détruire le terminal.

Les opérations doivent être effectuées de manière fondamentale depuis le même thread propriétaire. Ne concevez pas le système de manière à modifier simultanément le même terminal depuis des threads différents ou des callbacks. Les requêtes asynchrones telles que le transfert vers le presse-papiers sont terminées ou annulées conformément aux procédures de fermeture de chaque composant.

## Partie implémentée par l'application

relie le traitement de l'affichage et de la communication au cycle d'événements de l'application. Tant que le traitement suivant reste en attente, il est exécuté avant que l'application n'entre en pause. Notez que même si les entrées et sorties sont vides, des délais existent pour le rendu et le clignotement.

| Action à effectuer | Informations à vérifier |
| --- | --- |
| Poursuivre la communication | Est-il nécessaire de traiter les lectures, les écritures et les entrées conservées ? |
| Mettre à jour l'écran | Restent-il des modifications de modèle, des requêtes de rendu ou d'autres traitements ? |
| Modifier la taille | Le nombre de lignes et de colonnes calculé à partir de la configuration, ainsi que la notification de fin du traitement |
| Répondre aux requêtes de l'hôte | Les opérations autorisées, les résultats succès, refus ou non pris en charge |
| Terminer | Les requêtes inachevées et la durée de vie des objets empruntés |

Même sous GTK 3/4, placer des widgets et connecter les communications ainsi que les requêtes de trame sont deux choses distinctes. Les widgets GTK empruntent le modèle et le terminal. La gestion de leur durée de vie respective s'effectue lors du traitement de fermeture côté application.

Sous Win32, l'application fournit la fenêtre parente et la boucle de messages. Même lors de l'utilisation de composants enfants, le composant doit être libéré avant la destruction de la fenêtre parente.

Même lorsqu'on gère un état de terminal commun, la prise en charge de l'IME, du presse-papiers, de la transparence, etc., varie selon l'environnement. Veuillez vérifier la combinaison des composants utilisés et des fonctionnalités requises dans [État de prise en charge](./compatibility.md).

Si vous souhaitez apprendre les implémentations dans l'ordre, veuillez vous rendre à [guide pas à pas pour l'UI](./step-by-step/step-by-step-ui.md). Si vous souhaitez effectuer un rendu personnalisé, veuillez vous rendre à [guide pas à pas pour le core](./step-by-step/step-by-step-core.md).

[Retour au sommaire de la documentation](./index.md)

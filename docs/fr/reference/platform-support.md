# Prise en charge par environnement et portée de validation

[English](../../en/reference/platform-support.md) · [العربية](../../ar/reference/platform-support.md) · [Español](../../es/reference/platform-support.md) · Français · [हिन्दी](../../hi/reference/platform-support.md) · [日本語](../../ja/reference/platform-support.md) · [한국어](../../ko/reference/platform-support.md) · [Português](../../pt/reference/platform-support.md) · [Русский](../../ru/reference/platform-support.md) · [简体中文](../../zh-CN/reference/platform-support.md)

Les configurations consistant à interpréter la sortie du terminal uniquement avec boxrig core, à l'afficher via boxrig UI, et à faire exécuter un shell via PTY présentent chacune des conditions d'environnement différentes. Ce tableau permet de déterminer, en fonction de la configuration utilisée, le système d'exploitation requis ainsi que les fonctionnalités de rendu et d'entrée. Pour une vue d'ensemble des fonctionnalités, consultez [État de prise en charge](../compatibility.md). Pour les procédures d'intégration, consultez [Guide par environnement](../index.md#intégrer-boxrig-à-une-application).

Nous présentons séparément les conditions d'utilisation dans le code et les méthodes pour vérifier ces fonctionnalités. La possibilité d'utiliser réellement l'affichage et la saisie dépend également des fonctionnalités de la destination de connexion, du système d'exploitation et des pilotes.

## Exigences pour le noyau, l'interface utilisateur et le PTY

| Couche | Éléments requis | Principale méthode de vérification |
| --- | --- | --- |
| core | C99, bibliothèque standard C. Les dépendances Unicode, PNG et compression sont intégrées dans la bibliothèque statique | test du core portable |
| UI commune | core. Aucun système de fenêtres spécifique n'est requis | tests unitaires du modèle, de l'entrée, de l'agencement et de l'horloge |
| UI par environnement | bibliothèques de rendu et d'entrée du paragraphe suivant | tests des composants, du SDK et de l'écran |
| PTY POSIX | PTY POSIX et E/S non bloquante | tests de la session et des processus enfants |
| Win32 PTY | Environnement d'exécution fournissant ConPTY | Tests séparant les versions incluses dans le système d'exploitation et les versions fournies avec le logiciel |

Pour la méthode de compilation, consultez [Compilation et installation](../building.md). Pour la connexion du canal de communication, consultez [Session](../sessions.md).

## Linux et chaque frontend

| Configuration | Conditions de compilation et de connexion | Principales méthodes de vérification |
| --- | --- | --- |
| X11 | Xlib, Pango 1.50 ou supérieur, Cairo 1.18 ou supérieur, IBus 1.5.29 ou supérieur | Tests de rendu, d'entrée et du presse-papiers avec Xvfb |
| GTK 3 | GTK 3.24 ou supérieur, Pango, Cairo et IBus communs | Tests des SDK de widgets GDK X11/Wayland, Cairo/OpenGL |
| GTK 4 | GTK 4.14 ou supérieur, Pango, Cairo et IBus communs | Tests des SDK de widgets GDK X11/Wayland, Cairo/OpenGL |
| Wayland natif | wayland-client 1.22 ou supérieur, xkbcommon 1.6 ou supérieur, Pango, Cairo, IBus | Tests de rendu et d'entrée sous Weston, ainsi que tests de protocole sur un serveur simulé |
| OpenGL | OpenGL 3.3 core ou OpenGL ES 3.0. GTK utilise libepoxy, X11/Wayland utilise EGL, etc. | Tests de rendu avec GL logiciel. Vérifier la GPU et les pilotes selon l'environnement d'utilisation |

Le compiler pour Wayland utilise un XML fixe de wayland-protocols 1.50. wayland-server est destiné aux tests. xdg-shell, les décorations de fenêtres, ainsi que n'importe quelle libdecor 0.2 ou supérieure, sont utilisés du côté du terminal associé disposant d'une fenêtre de niveau supérieur.

Les composants Wayland natifs nécessitent `wl_compositor`, `wl_shm` et `wl_subcompositor`. S'ils ne sont pas présents au moment de la génération, ils ne peuvent pas être utilisés. S'ils sont perdus pendant le fonctionnement, ils sont traités comme un état de connexion critique. Un seat est requis pour le clavier et le pointeur, text-input-v3 pour l'IME, et les protocoles data-device/primary-selection correspondants sont nécessaires séparément pour la copie.
viewporter et fractional-scale sont combinés pour prendre en charge l'échelle fractionnaire. Dans une configuration ne disposant pas des protocoles requis, cette fonctionnalité n'est pas disponible.

Dans la version 2 de l'interface text-input-v3, les attributs de morphème sont pris en charge, tandis que la version 1 gère le texte en cours de composition traditionnel. Même en mettant à jour uniquement la définition du protocole, les fonctionnalités absentes du destinataire de la connexion ne s'ajoutent pas. Veuillez consulter [le protocole original](https://github.com/wayland-mirror/wayland-protocols/blob/1.50/unstable/text-input/text-input-unstable-v3.xml) et [la procédure d'intégration](../platforms/wayland.md). Il n'est pas pris en charge pour touch, DnD, ni pour le presse-papiers HTML et image.

## Conditions hiérarchiques sous Windows

| Fonctionnalité | Condition dans le code | Principale méthode de vérification |
| --- | --- | --- |
| core i686, UI commune, bases de communication | Basé sur Windows 2000. `_WIN32_WINNT=0x0500`, PE 5.0 | Audit des imports des livrables et tests fonctionnels du core, de l'UI commune et de la session |
| mêmes parties de base pour amd64 | Basé sur Windows XP x64. `_WIN32_WINNT=0x0502`, PE 5.2 | Audit des imports des livrables et tests fonctionnels du core, de l'UI commune et de la session |
| Interface utilisateur Win32 standard | Vista SP2+Platform Update, ou DirectWrite à partir de Windows 7 | Test des fonctionnalités et du rendu de Wine. Vérification séparée sur Windows réel lors du test P2 |
| Fenêtre enfant OpenGL | En plus des conditions de rendu de caractères de base, OpenGL 3.3 core ou l'extension WGL ES correspondante avec ES 3.0 | Vérification des capacités de la GPU, de l'ICD et du format de pixels lors de la génération |
| Rendu D3D11 | Direct2D 1.1 depuis Windows 7 SP1+Platform Update, périphérique prenant en charge BGRA | Test de renderer indépendant |
| Composant D3D11 | HWND swapchain avec DXGI 1.2. Pour la composition alpha, DirectComposition depuis Windows 8 | Test du composant et du SDK. La composition finale doit être vérifiée sur un appareil physique |
| ConPTY fourni par le système d'exploitation | Windows 10 1809 et ultérieurs | Résolu dynamiquement. Indisponible en l'absence de ConPTY |
| arrière-plan du système | Windows 11 build 22621 et ultérieures | Interroger les capacités des effets d'arrière-plan au moment de l'exécution |

La partie de base destinée à Windows 2000 ne comprend pas l'UI native ni ConPTY. En l'absence de la nouvelle API de fallback de polices DirectWrite, on utilise la factory de base et la liste des polices. La nouvelle API DPI dispose également d'un chemin de substitution au moment de l'exécution. Comme DirectComposition n'est pas non plus fourni dans [Windows 7 Platform Update](https://learn.microsoft.com/en-us/windows/win32/direct3darticles/platform-update-for-windows-7), les conditions de rendu D3D11 et d'alpha d'arrière-plan sont séparées.

L'ABI de base est `make test-win32-core-artifacts test-win32-ui-artifacts`, qui audite le format des artefacts et les imports. L'audit des imports et l'exécution sous Wine ne suffisent pas à confirmer le fonctionnement sur chaque ancien système d'exploitation. Pour le choix entre ConPTY fourni avec le système d'exploitation et la version packagée, veuillez consulter [les conditions de distribution](./distribution.md).

## Mode de rendu et transparence/effets d'arrière-plan

| Configuration | Alpha avec uniquement l'arrière-plan | Flou du système d'exploitation, etc. |
| --- | --- | --- |
| X11 | Un visual ARGB et un compositor sont requis | Exigences envers le gestionnaire de fenêtres correspondant |
| GTK | Dépend de la cible de rendu de GDK et du compositor | Tout provider. Des conditions supplémentaires pour la connexion GTK 4 Wayland |
| Wayland natif | Le compositor composite l'alpha de la surface | Un protocole d'effets d'arrière-plan correspondant est requis |
| Rendu standard Win32 | Conditions requises telles que le rendu DirectWrite prenant en charge l'alpha et des enfants en couches | Prise en charge de DWM et du système d'exploitation cible requise |
| OpenGL Win32 | Dépend du format de pixels de WGL et de la composition finale de la fenêtre | Idem |
| D3D11 Win32 | Dépend de la composition swapchain et de DirectComposition | Idem |

Le simple fait de définir un alpha sur une couleur ne garantit pas que le bureau situé en arrière-plan soit visible. Il s'agit également d'une fonctionnalité distincte de la transparence de l'ensemble de la fenêtre, y compris les caractères. Les exigences et l'état réel sont expliqués dans [Fond](../background.md) et [Mode de rendu](../renderers.md). Le résultat d'une API réussie sous Wine n'est pas considéré comme identique à la composition finale sous Windows.

## IME · Notifications · Presse-papiers · Accessibilité

### Chemin de l'IME

| Chemin | Chaînes de caractères périphériques et édition | Conditions et contraintes |
| --- | --- | --- |
| GTK 3/4 | Référence au document et remplacement par le propriétaire de synchronisation | L'API de GTK 3 ne transmet pas d'anchor de sélection |
| GTK 4＋module IBus standard | Idem | Dans le chemin de widget propriétaire d'IBus 1.5.29-rc2, l'anchor n'atteint pas l'engine |
| IBus direct | Transmet cursor et anchor, affiche les suggestions dans le terminal | Une connexion à IBus est requise |
| fcitx 5 direct | cursor et anchor, remplacement synchronisé, texte en cours de composition décoré, suggestions de page | Connexion à une instance 5 en cours d'exécution. Affichage CLIENT non confirmé avant réception des notifications de suggestions |
| fcitx 4 direct | panneau de chaînes de caractères incluant curseur et ancre, substitution synchronisée, texte en cours de composition | Manipuler les suggestions au clavier. L'affichage SYSTEM utilise du texte en cours de composition décoré |
| native Wayland text-input-v3 | Traiter la suppression et la confirmation comme une seule substitution | Le protocole de destination est requis |
| XIM | Fournir à un serveur correspondant l'édition au niveau du contexte et au niveau du caractère | Indisponible si le serveur ne rend pas publique sa capacité de conversion de chaînes de caractères |
| Win32 | DOCUMENTFEED, retransformation de la chaîne de caractères sélectionnée | La confirmation normale de l'IME est envoyée à PTY. Le changement ne se produit pas uniquement avec un propriétaire de synchronisation commun |

Si l'application n'enregistre pas le document, elle envoie le caractère de confirmation habituel vers le PTY. Dans les XIM GTK/Wayland compatibles qui ne rendent public que le contexte, elle refuse la suppression du document et n'envoie pas le caractère de confirmation suivant vers le PTY. L'édition nécessite l'enregistrement d'un propriétaire synchronisé. Voir [Entrée et IME](../input-ime.md).

Le contexte transmis à GTK/Wayland ne contient pas de NUL. La fenêtre transmise à Wayland/XIM ne peut pas dépasser 4 000 octets. Si l'ensemble de la sélection ne tient pas, cette fonctionnalité n'est pas prise en charge. Les requêtes qui ne peuvent pas être exprimées dans la locale de XIM sont également rejetées. La mise en forme GTK utilise les limites scalaires UTF-8 et n'exclut que les plages non valides. Les mises en forme dépassant 256 intervalles sont omises. Wayland version 2 limite à 128 plages différentes au sein d'une même appelée à done. En cas de dépassement, les caractères valides et la confirmation sont conservés.

La sélection automatique de GTK privilégie un `GTK_IM_MODULE` non vide. Pour l'affichage des segments dans GTK 4 Wayland, il est nécessaire à la fois d'utiliser GTK 4.23.4 ou une version ultérieure du runtime et text-input-v3 version 2. Si ces conditions ne sont pas remplies, une voie de détection directe d'IBus/fcitx 5/4 est également prévue. Les critères de sélection des voies sont disponibles dans [Implémentation de la sélection de l'IME](../../../src/gtk/ime_probe.c), et les conditions d'utilisation du contexte et de l'édition dans [Entrée et IME](../input-ime.md).

Dans le chemin GTK 4 normal d'IBus 1.5.29-rc2, il existe une contrainte sur la notification d'annulation du mode de synchronisation par défaut. Le terminal associé ne sélectionne `IBUS_ENABLE_SYNC_MODE=2` que si ce paramètre n'est pas défini. La bibliothèque ne modifie pas l'environnement de processus. Les sources sont [le traitement de synchronisation d'IBus](https://github.com/ibus/ibus/blob/1.5.29-rc2/src/ibusinputcontext.c#L1557) et [le module GTK](https://github.com/ibus/ibus/blob/1.5.29-rc2/client/gtk2/ibusimcontext.c#L945).

### Notifications et presse-papiers

Dans les 5 environnements, le terminal fourni en exemple transmet OSC 99 au fournisseur de notifications. Sous Linux, il utilise freedesktop Notifications en mode asynchrone avec GLib/GIO. Sous Win32, il utilise la zone de notification du shell. Les notifications sont refusées par défaut. Une fois activées, elles disposent d’un quota initial de 5 envois. Il se reconstitue à raison de 1 envoi toutes les 2 secondes, dans la limite de 5. Si une notification transmise avec succès est répétée dans la seconde avec le même identifiant non vide et le même contenu, elle n’est pas renvoyée au système. Si la visibilité est inconnue, la fenêtre est considérée comme visible.

Le titre d'une notification Win32 peut contenir jusqu'à 63 unités de code UTF-16, et son corps jusqu'à 255. En cas de dépassement, les paires substitutives ne sont pas scindées et sont omises. Elles peuvent ne pas s'afficher selon les paramètres du système d'exploitation. Veuillez consulter [NOTIFYICONDATA](https://learn.microsoft.com/en-us/windows/win32/api/shellapi/ns-shellapi-notifyicondataw) et [freedesktop Notifications](https://specifications.freedesktop.org/notification-spec/latest/).

| Composition | Copier/coller par l'utilisateur | OSC 52 du terminal associé |
| --- | --- | --- |
| X11 et GTK 3/4 | PRIMARY et CLIPBOARD | Écriture dans la sélection correspondante. Lecture refusée par défaut |
| Wayland natif | Gestion de la sélection selon le protocole et le numéro de série de l’événement d’entrée | Aucun fournisseur connecté. L’écriture renvoie UNAVAILABLE et la lecture DENIED |
| Win32 | `CF_UNICODETEXT`. Conversion des sauts de ligne si nécessaire | `c/s/0` désignent le presse-papiers système. Lecture refusée par défaut |

Par défaut, l’interface accepte jusqu’à 8 MiB par collage et reprend les envois par fragments de 4 KiB. Le terminal fourni reprend explicitement les limites de 32 KiB/64 KiB du noyau. Il convertit les fins de ligne en LF et supprime les caractères de contrôle à l’exception de LF et des tabulations. Si l’envoi est en attente, le collage reprend là où il s’est arrêté. Sous Win32, si `EmptyClipboard()` réussit puis que `SetClipboardData()` échoue, la restauration du contenu précédent n’est pas garantie. Cette limite tient au [fonctionnement du presse-papiers de Windows](https://learn.microsoft.com/en-us/windows/win32/dataxchg/clipboard-operations).

GTK 3 définit `ATK_ROLE_TERMINAL` et GTK 4 définit `GTK_ACCESSIBLE_ROLE_TERMINAL`. Lorsque l'exposition du texte est activée, il est possible d'obtenir, depuis `AtkText` de GTK 3 et `GtkAccessibleText` de GTK 4, le texte affiché, le curseur, la sélection, les attributs des caractères et les notifications de modification. L'exposition du texte est désactivée par défaut. GTK 4 ne fournit ni l'obtention des coordonnées du texte, ni les modifications de curseur et de sélection provenant des technologies d'assistance. Le rôle seul n'active pas l'exposition du texte. Pour connaître la méthode de configuration et la portée, consultez [GTK](../platforms/gtk.md#récupérer-le-texte-à-partir-des-technologies-de-support).

## Méthode de vérification et confirmation dans l'environnement réel

Pour les tests habituels et l'entrée du test P2 sur un ordinateur Windows réel, veuillez consulter [Procédure de test](../development/testing.md). Lors des tests avec Xvfb, Weston, Wine ou des rappels simulés, nous vérifions le rendu, l'entrée et les transitions d'état des API. Veuillez également vérifier, dans l'environnement réel utilisé, la position des suggestions d'IME du système d'exploitation, la composition avec transparence avec le bureau, ainsi que le comportement des pilotes GPU.

En général, la position des emplacements candidats sous GTK 4 Wayland dépend du [traitement des multiples entiers d'IBus](https://github.com/ibus/ibus/blob/1.5.29-rc2/client/gtk2/ibusimcontext.c#L1585) et du [traitement des coordonnées logiques de GNOME Shell 46](https://github.com/GNOME/gnome-shell/blob/46.0/js/ui/ibusCandidatePopup.js#L211). Veuillez vérifier les positions candidats avec des multiples fractionnaires, y compris le déplacement du terminal et les modifications du focus.

La conversion de chaîne de caractères de XIM ne considère pas comme une communication réussie avec le serveur externe le seul succès du rappel simulé. Le traitement des réponses de libX11 1.8.7 présente un problème de référence NULL et un problème de source de copie. La cible est `modules/im/ximcp/imCallbk.c` dans [la source officielle](https://www.x.org/releases/individual/lib/libX11-1.8.7.tar.xz). Dans une connexion XIM IBus dépourvue de la capacité de conversion de chaîne de caractères, l'entrée se poursuit sans utiliser cette capacité.

## Source des spécifications externes

Outre les contraintes ci-dessus, vous pouvez consulter [DirectWrite](https://learn.microsoft.com/en-us/windows/win32/api/dwrite/nn-dwrite-idwritefactory), [ConPTY](https://learn.microsoft.com/en-us/windows/console/createpseudoconsole), [effets d'arrière-plan de DWM](https://learn.microsoft.com/en-us/windows/win32/api/dwmapi/ne-dwmapi-dwm_systembackdrop_type), [chaînes de caractères périphériques de GTK](https://docs.gtk.org/gtk4/method.IMContext.set_surrounding_with_selection.html) et [conversion de chaînes de caractères de Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html#String_Conversion_Callback). Veuillez vérifier l'existence des API externes ainsi que les conditions d'utilisation dans boxrig en parallèle avec ce tableau.

[Table des matières du document](../index.md)

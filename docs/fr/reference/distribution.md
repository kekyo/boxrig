# Distribution d'applications utilisant le SDK

[English](../../en/reference/distribution.md) · [العربية](../../ar/reference/distribution.md) · [Español](../../es/reference/distribution.md) · Français · [हिन्दी](../../hi/reference/distribution.md) · [日本語](../../ja/reference/distribution.md) · [한국어](../../ko/reference/distribution.md) · [Português](../../pt/reference/distribution.md) · [Русский](../../ru/reference/distribution.md) · [简体中文](../../zh-CN/reference/distribution.md)

Le paquet de distribution d'une application intégrant boxrig varie selon que l'on n'utilise que le core, ou que l'on y ajoute l'UI ou les PTY. Sur cette page, après avoir présenté les SDK actuellement disponibles, nous expliquons les dépendances au moment du lien et au moment de l'exécution, les éléments inclus selon le système d'exploitation, ainsi que la licence. Pour la procédure de création d'un SDK, consultez [Compilation et installation](../building.md). Pour le premier exemple d'utilisation, consultez [README pour le SDK](../../../README_pack.md).

## SDK et modules actuellement fournis

Le SDK est conçu pour être installé dans un préfixe arbitraire, comprenant les en-têtes, les bibliothèques, les définitions pkg-config, les exemples d'utilisation et les documents de licence. Il ne s'agit pas d'une description indiquant qu'un archive commune incluant toutes les fonctionnalités peut être téléchargée.

| Configuration | Cible d'installation · nom de pkg-config |
| --- | --- |
| Core statique uniquement | `install-core`. Lier directement en utilisant l'en-tête de configuration fourni et `libboxrig.a`. [Créer un SDK en spécifiant des fonctionnalités](../core-features.md#créer-un-sdk-en-spécifiant-des-fonctionnalités) |
| Bibliothèques de base 4 de la version partagée Linux | `install-shared-base`. `boxrig`, `boxrig-ui`, `boxrig-session`, `boxrig-posix` |
| GTK pour la version partagée Linux | `install-shared-gtk3`/`install-shared-gtk4`. Pour les deux versions, `install-shared`. `boxrig-gtk3`/`boxrig-gtk4` et les 4 bibliothèques de base |
| GTK 3/4 | `install-gtk3`/`install-gtk4`，`boxrig-gtk3`/`boxrig-gtk4` |
| Wayland natif | `install-wayland`，`boxrig-wayland` |
| Renderur OpenGL commun | `install-render-ogl`, `boxrig-render-ogl` |
| Composant OpenGL pour X11/Wayland | `install-x11-opengl`/`install-wayland-opengl`, `boxrig-x11-ogl`/`boxrig-wayland-ogl` |
| Core pour Windows, composant standard | `install-core-win32-{amd64,i686}`, `install-win32-{amd64,i686}`. `boxrig`, `boxrig-win32` |
| OpenGL pour Windows | `install-win32-opengl-{amd64,i686}`. `boxrig-render-ogl`, `boxrig-win32-ogl` |
| D3D11 sous Windows | `install-render-d3d11-{amd64,i686}`, `install-win32-d3d11-{amd64,i686}`. `boxrig-render-d3d11`, `boxrig-win32-d3d11` |

L'objectif install traditionnel fournit une bibliothèque statique. Les objectifs partagés Linux et les paquets de distribution incluent également les `.so.0` de core, UI, session, POSIX, GTK3 et GTK4. Pour OpenGL sous Windows, il existe également une configuration avec des DLL et une bibliothèque d'import. L'installation actuelle de D3D11 est une bibliothèque statique. Veuillez séparer les préfixes par ABI cible.

## Dépendances au moment du lien et au moment de l'exécution

Les en-têtes se trouvent dans `include/boxrig/`, la bibliothèque et les fichiers `.pc` dans `lib/` et `lib/pkgconfig/`, les exemples d'utilisation dans `share/boxrig/examples/`, et les documents de licence dans `share/licenses/boxrig/`. Les exemples d'utilisation inclus varient selon le module.

`.pc` permet de déterminer le préfixe à partir de sa propre position, ce qui autorise un déplacement par répertoire. Les six `.pc` de la version partagée Linux permettent de spécifier la version avec `BOXRIG_VERSION`. Dans les paquets de distribution, ils correspondent à la version distribuée. Les autres `.pc` ont la valeur `0.0.0`. Pour les liens destinés à Windows, ne configurez `PKG_CONFIG_LIBDIR` que pour le SDK cible, et n’ajoutez pas les `.pc` du Linux hôte.
Les dépendances supplémentaires à lier statiquement sont obtenues avec `pkg-config --static --libs`.

Même si vous liez une bibliothèque statique, les bibliothèques partagées du système telles que GTK, Pango et Cairo ne sont pas intégrées dans le fichier exécutable. Les dépendances en temps d'exécution nécessaires varient en fonction de la configuration choisie.

Le core par défaut inclut utf8proc, libpng et zlib. Pour les cellules de petite taille, utf8proc est omis. Comme libpng sert aux images et zlib à la compression des images et de l'historique de défilement ainsi qu'aux points de contrôle, l'objet de liaison varie en fonction des fonctionnalités choisies. [Licence tierce](#licences-tierces-et-provenance)

## Distribution sous Linux

Les dépendances de core pour Unicode, PNG et la compression sont intégrées dans `libboxrig.a` et `libboxrig.so.0`. La version partagée n’exporte pas les symboles des codecs. Si vous l’utilisez, regroupez les fichiers `.so.0` nécessaires à boxrig dans un même répertoire. Ajoutez ce répertoire au chemin de recherche des bibliothèques, par exemple dans le RUNPATH de l’application ou dans `LD_LIBRARY_PATH`.
Les fonctions `BOXRIG_PRIVATE_0` qui ne figurent pas dans l'en-tête public ne doivent pas être utilisées depuis l'application, et les bibliothèques au sein du SDK doivent être alignées sur la même version. Les applications utilisant l'UI ont besoin des bibliothèques partagées choisies, telles que X11, GTK, Wayland, Pango, Cairo, IBus, etc. OpenGL nécessite également EGL/GL de l'environnement cible ainsi que les pilotes.

L'initialisation par URL du terminal associé utilise cardio, mais une application embarquée peut choisir son propre traitement d'hôte. Il n'est pas nécessaire d'imposer l'ensemble des dépendances du terminal associé à une application ne reposant que sur le core.

Pour la gestion de la licence lors de la distribution, veuillez vérifier la configuration réellement utilisée conformément aux [documents de licence tiers audités](../../../packaging/licenses/README_fr.md). Les conditions de vérification diffèrent selon l'utilisation d'une bibliothèque partagée par le système, ainsi que selon l'inclusion de cette bibliothèque elle-même ou son lien statique. Vous pouvez également consulter le [texte original de la LGPL 2.1](https://www.gnu.org/licenses/old-licenses/lgpl-2.1.html).

## Distribution sous Windows

Avec le lien statique standard, la DLL de boxrig elle-même n'est pas nécessaire. Si vous avez choisi la configuration DLL OpenGL, les DLL liées ainsi que le runtime requis sont fournis avec l'ABI correspondant. Veuillez vérifier les imports, y compris les dépendances ajoutées par le fichier exécutable.

Le terminal associé utilise `boxrig_term_launcher.exe` situé au même endroit que `boxrig_term.exe`. Ce lanceur sert à lancer le processus enfant de la démo et n'est pas un fichier obligatoire pour l'ensemble des applications utilisant le SDK.

DirectWrite, DWM, Direct3D et OpenGL sont fournis par le système d'exploitation et les pilotes. Il n'est pas possible d'ajouter ces fonctionnalités à un ancien système d'exploitation en plaçant uniquement les fichiers de boxrig. Les conditions nécessaires à la transparence d'arrière-plan et au rendu GPU sont réparties dans [Compatibilité par environnement](./platform-support.md).

## Choisir la version incluse avec ConPTY fourni avec le système d'exploitation

La valeur par défaut est `BOXRIG_WIN32_PTY_RUNTIME_SYSTEM`, qui charge dynamiquement le ConPTY fourni par le système d'exploitation. Dans cette configuration, les DLL et les exécutables Microsoft ne sont pas inclus.

| Sélection | Comportement |
| --- | --- |
| SYSTEM | Utiliser la version incluse avec le système d'exploitation |
| PACKAGED_PREFERRED | Privilégier la version incluse dans le répertoire spécifié. Revenir à la version incluse avec le système d'exploitation si les fichiers ou fonctionnalités cibles ne sont pas disponibles |
| PACKAGED_REQUIRED | N'utiliser que la version incluse. En cas d'échec, ne pas revenir à la version incluse avec le système d'exploitation |

PREFERRED n'est pas une configuration qui masque tous les échecs. Elle n'effectue pas de basculement pour les échecs liés aux droits d'accès, au manque de ressources, etc., ni pour relancer un processus enfant déjà lancé. Les informations relatives aux hôtes candidats affichées dans le diagnostic sont également distinguées de la preuve que le processus a bien été démarré. Pour la définition de la configuration, consultez [pty.h](../../../include/boxrig/win32/pty.h).

Tout `make conpty-runtime-assets` obtient ConPTY 1.24.260710001 fixé dans le Makefile et vérifie la correspondance SHA-256. `conpty.dll` doit être adapté à l'ABI de l'application, et `OpenConsole.exe` à l'architecture du système d'exploitation. Lors de la distribution, conservez les configurations host nécessaires pour x86/x64/arm64, et incluez également `LICENSE.conpty.txt` et `NOTICE.conpty.md`.
[Paquet cible](https://www.nuget.org/packages/Microsoft.Windows.Console.ConPTY/1.24.260710001) et [version en amont correspondante](https://github.com/microsoft/terminal/releases/tag/v1.24.11911.0) sont les sources.

## Licences tierces et provenance

boxrig est sous la [licence MIT](../../../LICENSE). Les conditions relatives au code et aux données tiers restent telles quelles dans leur texte d'origine. Le répertoire `share/licenses/boxrig/` du SDK contient des documents relatifs à utf8proc, libpng, zlib, Unicode, Wayland par configuration, cardio, MinGW-w64, GCC, etc.

L'URL de provenance et le hash se trouvent dans [sources.json](../../../packaging/licenses/sources.json). La description pour chaque configuration se trouve dans [documents de licence tiers](../../../packaging/licenses/README_fr.md). L'[Exception de la bibliothèque de runtime GCC](https://www.gnu.org/licenses/gcc-exception-3.1.html) concerne également le runtime GCC. Si vous distribuez avec une chaîne d'outils d'une autre version, veuillez la comparer au texte original de cette version.

## Fonction de distribution non fournie

Le SDK peut être créé avec la cible install du Makefile, et peut également être archivé avec `build_package.sh`. La version partagée Linux possède un SONAME ainsi qu'une version de symboles, mais elle ne garantit pas la compatibilité ABI entre versions, ni n'automatise les vérifications de compatibilité.

[Table des matières du document](../index.md)

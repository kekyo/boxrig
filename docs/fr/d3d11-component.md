# Utiliser une sous-fenêtre Direct3D 11

[English](../en/d3d11-component.md) · [العربية](../ar/d3d11-component.md) · [Español](../es/d3d11-component.md) · Français · [हिन्दी](../hi/d3d11-component.md) · [日本語](../ja/d3d11-component.md) · [한국어](../ko/d3d11-component.md) · [Português](../pt/d3d11-component.md) · [Русский](../ru/d3d11-component.md) · [简体中文](../zh-CN/d3d11-component.md)

L'utilisation du composant Direct3D 11 de boxrig UI permet de placer un terminal dessiné par GPU à l'intérieur d'une fenêtre Win32 existante. Les API de terminal, de modèle, d'entrée et d'agencement sont communes aux composants Win32 standard. L'application fournit la fenêtre parente, et le composant gère l'attente de la finalisation du dispositif, de la swapchain et de l'affichage.

Dans [exemple d'exécution](#exemple-dexécution), vous pouvez tester l'affichage d'une chaîne de caractères fixe, la transparence et le changement de mode de rendu. Si vous dessinez sur une texture déjà détenue par l'application, veuillez utiliser le [rendeur Direct3D 11](./d3d11-renderer.md).

## Environnements et SDK pris en charge

Direct3D 11 et Direct2D 1.1 sont requis. Les conditions d'offre de l'API incluent Windows 7 SP1 avec Platform Update ou Windows 8 et versions ultérieures, mais il est également requis de pouvoir générer les interfaces effectivement nécessaires ainsi que la cible de rendu. La composition avec transparence nécessite des fonctionnalités supplémentaires. Veuillez consulter [la description du Platform Update de Microsoft](https://learn.microsoft.com/en-us/windows/win32/direct3darticles/platform-update-for-windows-7).
Pour connaître la méthode de vérification de l'affichage et de la transparence dépendant du système d'exploitation et de la carte graphique, veuillez consulter [Procédure de test sur matériel réel](./development/testing.md#préparer-un-ordinateur-windows-physique).


Au niveau de la racine du répertoire, on crée un SDK distinct pour chaque architecture.

```sh
make install-win32-d3d11-amd64 PREFIX="$PWD/build/sdk-d3d11-amd64"
export PKG_CONFIG_LIBDIR="$PWD/build/sdk-d3d11-amd64/lib/pkgconfig"
x86_64-w64-mingw32-gcc -std=c99 -Wall -Wextra -Wpedantic -Werror \
  build/sdk-d3d11-amd64/share/boxrig/examples/win32/d3d11_component.c \
  $(pkg-config --cflags --libs --static boxrig-win32-d3d11) \
  -o build/d3d11_component.exe
```

Sur i686, modifiez la cible, le préfixe et le compilateur pour i686. Ce module est une bibliothèque statique. Il n'est pas nécessaire d'ajouter et de placer la DLL de boxrig.

## Placer dans la fenêtre parente

Voici la fonction qui crée une sous-fenêtre de terminal affichée sur GPU. Il s'agit d'un extrait de la partie de génération appelée après avoir préparé COM, la fenêtre parente, le terminal et le modèle UI. Lorsque l'agencement et le traitement des frames sont connectés, les caractères transmis au core peuvent être affichés. La raison détaillée de l'échec de la génération est renvoyée dans `native_result`.

```c
#include <boxrig/win32/d3d11_component.h>

boxrig_ui_status create_d3d11_child(HINSTANCE instance, HWND parent,
    boxrig_ui_model *model, HRESULT *native_result,
    boxrig_win32_terminal_component **component_out)
{
    boxrig_win32_terminal_component_config config =
        boxrig_win32_terminal_component_config_default();
    boxrig_win32_d3d11_config graphics = boxrig_win32_d3d11_config_default();
    graphics.creation_result = native_result;
    return boxrig_win32_d3d11_terminal_component_create_child(
        instance, parent, model, &config, &graphics, component_out);
}
```

Par défaut, il demande un périphérique matériel. Même en cas d'échec, il ne réchoisit pas automatiquement WARP ou le rendu standard. Le pointeur de sortie lors de la génération n'est utilisé que pendant la génération et n'est pas conservé dans le composant. Le succès ou l'échec global est déterminé par `boxrig_ui_status`.

## Procéder au rendu et à l'attente

Après la synchronisation du modèle, on appelle la fonction normale `boxrig_win32_terminal_component_frame()`. Lorsque `additional_dispatch` devient faux, on attend en combinant les messages natifs et `activity_handle()`. Une fois que l'on a effectivement reçu la notification de ce handle, on appelle `dispatch_activity()` pour faire avancer le prochain frame.

N'continuez pas à exécuter la boucle uniquement parce que `frame_pending` est vrai. La génération, l'entrée, le rendu et la destruction s'effectuent dans le thread de création. Vous pouvez vérifier le lien avec l'attente dans [run_component](../../examples/win32/d3d11_component.c) de l'exemple complet.

## Transparence et modification de la taille

La transparence du plan de fond et la transparence au niveau suprême sont distinguées. L’alpha de la surface d’affichage fourni par un composant ne garantit pas nécessairement une transparence jusqu’au bureau. L’application qui gère le parent définit les conditions de composition.

L'exemple `--transparent` fourni correspond à une configuration utilisant `WS_EX_NOREDIRECTIONBITMAP` sur un parent non layered. Pour la signification des styles de parent, veuillez consulter [les styles de fenêtre étendus de Windows](https://learn.microsoft.com/en-us/windows/win32/winmsg/extended-window-styles). Avec `--fallback`, le composant et la fenêtre parente sont supprimés, et un parent destiné au rendu standard est recréé. Il s'agit d'une configuration qui ne transmet pas tel quel le style du parent destiné à la transparence au rendu opaque.

Pour la configuration permettant de basculer entre la transparence d'arrière-plan et l'opacité globale tout en conservant le parent habituel, veuillez consulter le [contrôle de la transparence](../../examples/boxrig_term/win32/opacity.c) du terminal fourni. Le rendu d'arrière-plan du parent ainsi que l'application de ses attributs sont effectués par le propriétaire du parent.

La modification de taille est transmise à la fonction `allocate()` commune. Même pendant la préparation de la nouvelle cible de rendu, l'affichage récemment terminé est conservé. Une fois les dimensions natives et le nombre de lignes et de colonnes du terminal déterminés, veuillez renvoyer les opérations de finalisation correspondantes.

## Diagnostic des pannes et restauration

`get_diagnostics()` conserve HRESULT, l'échec de la composition, les générations du périphérique et de la cible de rendu, l'alpha réel, ainsi que le nombre de frames acceptées. Si seule DirectComposition n'est pas disponible, il peut être possible d'utiliser un rendu opaque. Si la demande de transparence obligatoire ne peut pas être satisfaite, l'opération échoue.

En cas de perte d'un dispositif géré, le composant reconfigure les ressources. Si la récupération est impossible, l'application supprime le composant ainsi que les parents nécessaires, et génère une autre méthode avec le même terminal et le même modèle. Le traitement qui choisit le basculement est explicitement placé du côté de l'application.

## Exemple d'exécution

L'exécution de `d3d11_component.exe` sous Windows affiche un terminal avec une chaîne de caractères fixe. `--check` termine après avoir achevé le premier cadre. `--transparent --fallback` effectue une refonte du rendu depuis la transparence vers le rendu standard, et `--warp` vérifie le fonctionnement avec le WARP spécifié.

[Source complète](../../examples/win32/d3d11_component.c), [Intégration Win32](./platforms/win32.md), [Sommaire de la documentation](./index.md)

# Licences de boxrig et des composants tiers

[English](./README.md) · [العربية](./README_ar.md) · [Español](./README_es.md) · Français · [हिन्दी](./README_hi.md) · [日本語](./README_ja.md) · [한국어](./README_ko.md) · [Português](./README_pt.md) · [Русский](./README_ru.md) · [简体中文](./README_zh-CN.md)

Le code de boxrig lui-même est sous licence MIT. Le texte principal se trouve dans `LICENSE`. Les bibliothèques intégrées et les données générées sont soumises à leurs propres mentions de droits d'auteur et conditions de distribution. Veuillez conserver le texte principal et les mentions correspondant au résultat redistribué. Ce répertoire rassemble les mentions à utiliser pour chaque configuration du SDK destiné au même système d'exploitation. Lorsque vous n'utilisez que des bibliothèques individuelles, il n'est pas nécessaire d'utiliser tous les composants indiqués dans le tableau.

## Code et données embarqués communs

| Composant | Lieu d'utilisation | Texte de la licence |
| --- | --- | --- |
| [utf8proc](https://github.com/JuliaStrings/utf8proc) | Traitement Unicode du noyau | `utf8proc-LICENSE.md`. Texte intégral incluant MIT et l'affichage des données Unicode |
| [libpng](https://github.com/pnggroup/libpng) | Traitement PNG du noyau | `libpng-LICENSE`. Licence de la bibliothèque de référence PNG |
| [zlib](https://github.com/madler/zlib) | Traitement de compression du noyau | `zlib-LICENSE` |
| [Unicode 18.0.0](https://www.unicode.org/Public/18.0.0/ucd/) | Table des limites de mots de l'interface | `Unicode-LICENSE.txt`. Licence Unicode V3 |

Les remerciements lors de la distribution binaire de libpng et zlib ne sont pas obligatoires, mais le SDK contient le texte correspondant. Nous conservons à la fois l'affichage des données Unicode contenues dans utf8proc et la licence Unicode V3 de l'UI. Cela ne remplace pas la licence MIT de boxrig pour ces fichiers.

## Linux

Pour Linux, nous incluons `cardio-LICENSE` de [cardio](https://github.com/kekyo/cardio) utilisé dans le traitement de lancement de l'URL de la démo, ainsi que `Wayland-protocols-COPYING` et `Wayland-protocols-NOTICES.md` du [protocole Wayland](https://gitlab.freedesktop.org/wayland/wayland-protocols). Pour ce dernier, nous conservons les mentions de droits d'auteur et les conditions de chaque XML ayant servi de base au code généré.

Des bibliothèques partagées du système telles que GTK 3, GTK 4, Pango, GLib/GObject/GIO, IBus, ATK et glibc sont utilisées. La LGPL s'applique à ces bibliothèques ainsi qu'à leur utilisation. Le texte principal se trouve dans `LGPL-2.1.txt`. Cairo peut être choisi entre LGPL 2.1 et MPL 1.1. Dans cette distribution, LGPL 2.1 est choisi. Les références sont [GTK](https://docs.gtk.org/gtk4/), [Cairo](https://www.cairographics.org/) et [LGPL 2.1](https://www.gnu.org/licenses/old-licenses/lgpl-2.1.html).

Le fichier exécutable distribué suppose une configuration qui effectue des liens dynamiques vers les bibliothèques partagées présentes sur le système de l'utilisateur. Cela n'empêche pas le remplacement par une version modifiée compatible avec l'interface, ni les modifications ou le reverse engineering nécessaires à la vérification de son bon fonctionnement. Lorsque les bibliothèques système elles-mêmes sont incluses ou intégrées de manière statique, il est nécessaire de respecter séparément les conditions de distribution, telles que la fourniture des sources correspondantes ou des moyens de relinking.

## Windows et runtime GCC

Pour Windows, l'affichage de la bibliothèque d'exécution MinGW-w64 est inclus sous le nom `MinGW-w64-LICENSE.txt`. Pour la bibliothèque d'exécution GCC, les fichiers `GPL-3.0.txt` et `GCC-Runtime-Library-Exception.txt` sont inclus. La démo en C++ pour Linux utilise également la bibliothèque d'exécution GCC. Pour un compiler satisfaisant [la clause d'exception de GCC](https://www.gnu.org/licenses/gcc-exception-3.1.html), le code de boxrig lui-même peut être distribué sous la licence MIT. Si vous redistribuez la bibliothèque d'exécution elle-même, veillez à respecter les conditions, telles que la fourniture des sources, pour cette bibliothèque. Veuillez consulter [la description de GCC](https://www.gnu.org/licenses/gcc-exception-3.1-faq.html).

La configuration Windows standard utilise ConPTY fourni avec le système d'exploitation et n'inclut pas l'exécutable Microsoft. Si vous choisissez la version ConPTY incluse, veuillez conserver `LICENSE.conpty.txt` et `NOTICE.conpty.md` avec l'exécutable. La NOTICE source contient également des affichages destinés aux autres configurations de Windows Terminal. Les cibles sont [ConPTY 1.24.260710001](https://www.nuget.org/packages/Microsoft.Windows.Console.ConPTY/1.24.260710001) et la [Windows Terminal v1.24.11911.0](https://github.com/microsoft/terminal/releases/tag/v1.24.11911.0) correspondante.

## Origine et utilisation à partir des sources

Le texte source upstream, copié dans `packaging/licenses/` du dépôt, enregistre l'URL d'origine et le SHA-256 dans `sources.json`. Le texte source de MinGW-w64 correspond au paquet de distribution upstream 11.0.1, et celui de GCC correspond au paquet de distribution upstream 13.2.0. Lorsque vous créez un paquet de distribution avec une chaîne d'outils différente, veuillez vérifier les conditions de cette version. La version du code dépendant peut être consultée via la référence de submodule du dépôt, et la version des données générées peut être vérifiée dans les informations d'origine de chaque jeu de données.

Même lorsque vous utilisez boxrig depuis un submodule ou depuis un ZIP des sources GitHub, veuillez conserver les licences associées au code et aux données dépendants. Lorsque vous redistribuez le résultat, joignez l'indication correspondant à la configuration utilisée. En cas de désinstallation partielle du SDK, conservez l'indication de licence utilisée par les autres modules.

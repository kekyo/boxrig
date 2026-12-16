# Primeros pasos

[English](../en/getting-started.md) · [العربية](../ar/getting-started.md) · Español · [Français](../fr/getting-started.md) · [हिन्दी](../hi/getting-started.md) · [日本語](../ja/getting-started.md) · [한국어](../ko/getting-started.md) · [Português](../pt/getting-started.md) · [Русский](../ru/getting-started.md) · [简体中文](../zh-CN/getting-started.md)

Si deseas mostrar un terminal en la pantalla de un microcontrolador con Arduino o ESP-IDF, comienza con [Instrucciones de instalación para LovyanGFX](./platforms/lovyangfx.md).

Probaremos un ejemplo de mostrar un shell en boxrig UI y un ejemplo de leer caracteres y colores en boxrig core. Primero, consulta [Funcionalidades y ejemplos de visualización del README](../../README_es.md#funciones) y elige una configuración similar a la aplicación que deseas crear. Se asume que puedes compilar programas en C99.

## Seleccionar lo que se va a crear

Si desea incrustar un terminal en una ventana, empiece con boxrig UI. Puede colocar componentes con fuentes y procesamiento de entrada en aplicaciones de X11, GTK 3/4, Wayland nativo y Win32.

Para entornos de renderizado propios o para procesos de análisis que no disponen de pantalla, se utiliza boxrig core. Permite interpretar la secuencia de bytes enviada al terminal y obtener estados como caracteres, colores y cursor.

| Configuración a probar | Resultado a verificar en esta página | Guía para aprender la implementación |
| --- | --- | --- |
| boxrig UI | Operar el shell en una ventana X11 | [Paso a paso para la UI](./step-by-step/step-by-step-ui.md) |
| boxrig core | No abrir una ventana y emitir `H color=1` | [Paso a paso para core](./step-by-step/step-by-step-core.md) |

Para operar el shell, además de la visualización, se necesita un canal de comunicación como PTY. La generación del core y el inicio del proceso hijo son operaciones distintas. Consulte también [Rol de los componentes](./architecture.md).

## Preparar el entorno y el SDK necesarios

Si se prueba a partir del árbol de fuentes, asegúrese de tener Git, GCC, GNU Make y pkg-config, y obtenga los fuentes dependientes siguiendo los [pasos de compilación](./building.md). Ejecute los comandos siguientes en la raíz del repositorio.

```sh
git submodule update --init
make build/libboxrig.a
```

Con esto se puede preparar la biblioteca estática de core. No es necesario enlazar X11 o GTK para el análisis del terminal. Sin embargo, el Makefile común actual consulta cada dependencia de la UI mediante pkg-config al leer la configuración. Si aparece un mensaje de falta de dependencias, consulte la [tabla del entorno de compilación](./building.md#preparar-el-código-fuente-y-las-dependencias).

Si ya has instalado el SDK, puedes utilizar los encabezados públicos y las bibliotecas de dicho SDK. Para los destinos de instalación y los nombres de pkg-config que se ofrecen actualmente, consulta [Lista de instalaciones](./building.md#instalar-los-módulos-necesarios). Si deseas probar desde el SDK sin utilizar el árbol de fuentes, continúa con [Ejemplo de uso de la README para el SDK](../../README_pack.md#your-first-example). A continuación, se utilizarán las bibliotecas y los ejemplos de ejecución preparados en el árbol de fuentes.

## Ejecutar el ejemplo de uso mínimo

### Mostrar el shell en la UI

Al ejecutar lo siguiente en un entorno donde se pueda utilizar X11, se abrirá una ventana de terminal desde la que se podrá manipular el shell. Este es un ejemplo de ejecución que resume todas las etapas paso a paso destinadas a la UI.

```sh
make -C docs/ja/step-by-step
./docs/ja/step-by-step/simple_ui_term
```

`simple_ui_term` combina la inicialización del shell y la comunicación con PTY con la visualización y entrada mediante boxrig UI. Si al principio deseas crear un programa que muestre una cadena fija, continúa con [la implementación de la primera versión](./step-by-step/step-by-step-ui.md#implementación-de-la-primera-versión). Si deseas probar la visualización en entornos distintos de X11, puedes elegir desde [cómo iniciar boxrig_term](./boxrig_term.md#ejecutar-en-cada-entorno).

### Obtener caracteres y colores en core

Este es un ejemplo de interpretación de la salida del terminal que incluye especificaciones de color sin abrir una pantalla. [El ejemplo de core en README](../../README_es.md#interpretar-la-salida-del-terminal-sin-pantalla) es un extracto del cuerpo de la función. Se escribe `#include <boxrig/terminal.h>` y `#include <stdio.h>` en `hello_core.c`, y se coloca el código del ejemplo en el cuerpo de `int main(void) { ... }`. Se utilizan `include/` y `build/libboxrig.a`, y se compila de la siguiente manera.

```sh
cc -std=c99 -Wall -Wextra -Wpedantic -Werror \
  -Iinclude hello_core.c build/libboxrig.a -o hello_core
./hello_core
```

El resultado de la ejecución es el siguiente.

```text
H color=1
```

Este ejemplo envía `Hello` que contiene una especificación de texto en rojo al terminal y lee la celda de la esquina superior izquierda. La secuencia de control en sí no aparece en la celda, y puede obtenerse como el carácter `H` y el número de color de la paleta `1`.

## Comprobar el resultado de la ejecución

El ejemplo de core devuelve éxito con un código de salida 0. Dado que se leen y se evalúan realmente el número de color y el carácter, la condición de éxito no se limita únicamente a que se haya podido compilar.

Si el ejemplo de la UI no puede abrir la pantalla, comprueba que se pueda utilizar una conexión X11 y que existan los fuentes necesarios. En Wayland también existe la opción de usar XWayland, pero difiere del método de integración nativo de Wayland. Si el entorno objetivo no es X11, elige el frontend que se utiliza en [Cómo iniciar la demostración incluida](./boxrig_term.md).

## Selecciona la siguiente guía

| Siguiente paso | Documentación a leer |
| --- | --- |
| Crear un terminal pequeño paso a paso | [Guía paso a paso para la UI](./step-by-step/step-by-step-ui.md) |
| Renderizar celdas por uno mismo | [Guía paso a paso para el core](./step-by-step/step-by-step-core.md) |
| Saber qué procesos implementar en la aplicación | [Conceptos básicos](./architecture.md) |
| Cambiar la configuración de compilación o el destino de instalación | [Compilación e instalación](./building.md) |
| Usar una función específica | [Índice de la documentación](./index.md) |

[Volver al índice de la documentación](./index.md)

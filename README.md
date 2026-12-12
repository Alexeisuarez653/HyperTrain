# HyperTrain · MuscleTrain para iOS

Aplicación nativa de iPhone para registrar entrenamientos de fuerza, consultar el historial y seguir la evolución de las cargas y el peso corporal. **HyperTrain** es el nombre del repositorio; la interfaz se presenta como **MuscleTrain**.

Proyecto de portafolio que integra interfaz declarativa, persistencia local y reglas de entrenamiento separadas de la presentación.

## Recorrido visual

<p align="center">
  <img src="docs/images/inicio.png" alt="Inicio de MuscleTrain con los seis grupos musculares" width="260" />
  <img src="docs/images/ejercicios.png" alt="Progreso con los ejercicios de bíceps desplegados" width="260" />
  <img src="docs/images/progreso.png" alt="Gráfico de carga máxima e historial de un ejercicio de prueba" width="260" />
</p>

**Entrenar → revisar ejercicios → consultar progreso.** Capturas reales de un simulador aislado, con el modo `--ui-testing` y almacenamiento en memoria. Los registros visibles son ejemplos de prueba, no datos personales.

## Qué permite hacer

- Organizar ejercicios semanales por grupo muscular y registrar cargas, repeticiones y series.
- Mantener sesiones en curso y completar entrenamientos.
- Consultar actividad desde el calendario y revisar el historial de ejercicios.
- Visualizar la evolución de las cargas y registrar el peso corporal.
- Acceder a opciones de respaldo y configuración desde **Más**.
- Elegir entre español e inglés; el proyecto también incluye una extensión de widgets.

## Tecnologías y habilidades demostradas

| Área | Implementación |
| --- | --- |
| Interfaz iOS | Swift y SwiftUI, navegación por pestañas y formularios de entrenamiento. |
| Persistencia | SwiftData para los registros locales de la aplicación. |
| Arquitectura | Capas de presentación, aplicación, dominio y datos; contrato de repositorio. |
| Visualización | Gráficos de progreso y calendario de actividad. |
| Calidad | Pruebas de lógica y persistencia con SwiftPM, y pruebas de interfaz con XCTest. |
| Plataforma | Localización y extensión de widgets con WidgetKit. |

**Flujo principal:** pantallas SwiftUI → `WorkoutStore` → contrato `GymRepository` → `SwiftDataGymRepository`.

El dominio no depende de SwiftUI ni de SwiftData. La implementación `GymStore` se conserva y se prueba por separado; el adaptador de persistencia de la app es `SwiftDataGymRepository`.

## Ejecutar localmente

Necesitás **macOS, Xcode y un simulador de iPhone**. El objetivo mínimo de la aplicación es **iOS 17**.

1. Cloná el repositorio y entrá en su carpeta:

   ```bash
   git clone https://github.com/Alexeisuarez653/HyperTrain.git
   cd HyperTrain
   open GymApp.xcodeproj
   ```

2. En Xcode, elegí el esquema **GymApp** y un simulador instalado.
3. Ejecutá con **Run**. Para un dispositivo físico, configurá la firma con tu equipo de desarrollo.

También podés compilar desde la terminal:

```bash
xcodebuild -project GymApp.xcodeproj -scheme GymApp \
  -destination 'platform=iOS Simulator,name=iPhone 17' build
```

Reemplazá `iPhone 17` por el nombre de un simulador que tengas instalado. No hace falta un servidor para el flujo local de entrenamiento.

## Pruebas

```bash
# Lógica, repositorios y persistencia incluidos en el paquete
swift test

# Pruebas del proyecto, incluidas las de interfaz
xcodebuild -project GymApp.xcodeproj -scheme GymApp \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

**Verificación de esta documentación:** compilación para el simulador correcta con Xcode 27; `swift test` ejecutó **69 pruebas sin fallos** y las **2 pruebas de interfaz de `ProgressUITests` pasaron**. Las capturas de ejercicios y gráfico se exportaron de sus adjuntos de XCTest. No se ejecutó toda la suite de interfaz ni se probó un dispositivo físico.

## Estructura y documentación

```text
GymApp/
  App/             Composición y arranque
  Presentation/    Pantallas SwiftUI
  Application/     Coordinación del entrenamiento
  Domain/          Modelos y contrato de repositorio
  Data/            Persistencia
GymAppWidget/      Extensión de widgets
GymAppTests/       Pruebas de lógica y repositorios
GymAppUITests/     Pruebas de interfaz
```

- [Producto y alcance](PRODUCT.md)
- [Arquitectura y dependencias](ARCHITECTURE.md)
- [Sistema visual](DESIGN.md)

## Alcance actual

El proyecto se centra en el registro y seguimiento local del entrenamiento. **No incluye sincronización en la nube, funciones sociales, coaching ni planes automáticos.** Las capturas y pruebas describen una ejecución local; no implican distribución en App Store ni validación en dispositivos físicos.

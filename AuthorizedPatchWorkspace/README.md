# Parches — espacio de trabajo independiente

Aplicación iOS independiente, sin entitlements especiales ni dependencia del explorador del repositorio. Usa el selector de documentos de iOS para leer copias y guarda sus datos en Application Support de su propio contenedor.

## Uso
1. Nuevo parche: nombre y archivos originales y reemplazos. En parches con varios archivos, los nombres deben coincidir.
2. Guardar el parche. El interruptor restaura o selecciona la versión nueva **dentro del espacio de trabajo**. Ambas versiones se conservan, y el estado se persiste en una escritura atómica.
3. Toca un archivo para exportar su versión seleccionada mediante el selector de documentos de iOS.
4. Exporta/importa el conjunto en JSON. Un parche importado empieza desactivado. No compartas paquetes si contienen datos privados.

No escribe directamente sobre archivos importados, no conserva sus rutas externas, no accede a otros contenedores y no aplica cambios a aplicaciones externas. No admite importación recursiva de carpetas: selecciona los archivos individualmente. Límites: 8 MB por archivo, 24 pares por parche, 48 MB en el espacio de trabajo.

## Compilación
Abre `AuthorizedPatch.xcodeproj` en Xcode (iOS 16+), elige un equipo de desarrollo para ejecutar en un dispositivo. Para compilar sin firma con el simulador:
```sh
xcodebuild -project AuthorizedPatch.xcodeproj -target AuthorizedPatch -sdk iphonesimulator -configuration Debug CODE_SIGNING_ALLOWED=NO build
```

No es una modificación del ejecutable principal ni una IPA firmada; es un proyecto separado.

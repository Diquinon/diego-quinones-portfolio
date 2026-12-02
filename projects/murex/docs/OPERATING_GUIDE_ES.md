# Guía técnica y operativa (ES)

## Objetivo
Demostrar un flujo de análisis y reportería financiera con un DataMart relacional genérico y datos sintéticos. No replica el modelo propietario de MUREX.

## Flujo
1. Cargar referencias de contrapartes e instrumentos.
2. Cargar operaciones, precios y flujos de caja.
3. Validar claves, integridad referencial, fechas y disponibilidad de precios.
4. Construir vistas de reportería.
5. Conciliar importes esperados frente a importes liquidados.
6. Exponer excepciones para revisión operativa.

## Controles implementados
- Claves primarias y foráneas.
- Restricciones `CHECK` para estados, sentido BUY/SELL e importes.
- Clave única de referencia de operación.
- Índices para fecha/libro, contraparte y vencimiento/estado.
- Tolerancia de conciliación de 0,01.
- Detección de diferencias de liquidación y operaciones canceladas con flujos asociados.

## Preguntas que responde el reporte
- ¿Cuántas operaciones activas hay por libro, producto y moneda?
- ¿Cuál es el nominal neto firmado por grupo?
- ¿Qué flujos están pendientes, parciales o presentan diferencias?
- ¿Qué excepciones de calidad requieren seguimiento?
- ¿Qué operaciones no tienen precio disponible?

## Consideraciones para un entorno MUREX real
Antes de implementar lógica equivalente en un entorno real, se deben confirmar con el propietario de la plataforma y del dato:
- Diccionario y versión de MUREX aplicables.
- Modelo físico y lógico autorizado del DataMart.
- Definición de estados y eventos de operación.
- Convenciones de signo, moneda, nominal y valoración.
- Reglas de negocio, calendarios, zonas horarias y fechas de corte.
- Frecuencia de extracción, incrementalidad, re-procesos y trazabilidad.
- Reglas de acceso, confidencialidad y segregación.

No se deben trasladar estos nombres de tablas o reglas de ejemplo a producción sin validación funcional y técnica.

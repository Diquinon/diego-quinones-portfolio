# Guía técnica y operativa — MUREX DataMart & Financial Reporting

## 1. Objetivo

Demostrar un flujo de ingeniería de datos, análisis y reportería financiera mediante un DataMart analítico construido con DuckDB y datos sintéticos.

El proyecto es una simulación técnica independiente. No replica el modelo propietario de MUREX, sus estructuras oficiales, sus APIs ni el entorno productivo de una institución financiera.

Su objetivo es demostrar capacidades en:

- Ingesta y procesamiento de datos.
- Validación y transformación.
- Modelado de datos.
- Consultas SQL y vistas analíticas.
- Conciliación financiera.
- Control de calidad de datos.
- Monitoreo ilustrativo de riesgo de contraparte.
- Desarrollo de APIs y dashboards.

## 2. Arquitectura general

El flujo se organiza en cinco etapas:

1. Fuentes de datos sintéticas.
2. Ingesta y staging.
3. Transformación hacia el esquema core.
4. Vistas SQL de reporting y control.
5. API Flask y dashboard.

### Componentes tecnológicos

| Componente | Tecnología | Función |
|---|---|---|
| Fuentes | CSV | Datos financieros sintéticos |
| Procesamiento | Python | Carga, validación y transformación |
| Base de datos | DuckDB | Almacenamiento analítico |
| Transformaciones | SQL | Modelado y reportería |
| Backend | Flask | Exposición de información mediante API |
| Frontend | HTML, CSS y JavaScript | Interfaz del dashboard |
| Visualización | Chart.js | Gráficos e indicadores |

## 3. Flujo operativo de datos

### 3.1 Fuentes de información

El proyecto utiliza archivos sintéticos para representar:

- Contrapartes.
- Instrumentos financieros.
- Operaciones.
- Precios de mercado.
- Flujos de caja.

Los registros son ficticios y están diseñados para demostrar escenarios de reportería y control.

### 3.2 Ingesta y staging

Los archivos fuente se cargan en estructuras de staging.

Durante esta etapa se realiza la preparación de los datos para su posterior transformación.

El proceso contempla:

- Inspección de tablas y columnas.
- Revisión de tipos de datos.
- Conteo de registros.
- Validación de información de referencia.
- Identificación de problemas antes de cargar el modelo analítico.

### 3.3 Transformación hacia CORE

El proceso de transformación utiliza Python y DuckDB para cargar las entidades de staging hacia las tablas analíticas.

Las principales estructuras son:

| Tabla | Descripción |
|---|---|
| `core.dim_counterparty` | Información de contrapartes |
| `core.dim_instrument` | Catálogo de instrumentos |
| `core.fact_trade` | Operaciones financieras |
| `core.fact_market_price` | Precios de mercado |
| `core.fact_cashflow` | Flujos de caja |
| `core.counterparty_risk_limits` | Límites ilustrativos de riesgo |

La transformación contempla normalización de textos, conversión de fechas y valores numéricos, validación de referencias y manejo de registros duplicados mediante controles de conflicto.

**Nota técnica:** existen diferencias identificadas entre el esquema DuckDB guardado en SQL, la estructura actual de la base y algunas columnas esperadas por la transformación. Estas diferencias están documentadas y no deben considerarse resueltas por esta guía.

## 4. Módulos funcionales del dashboard

### 4.1 Overview

Presenta una visión general del DataMart y sus principales indicadores.

Permite consultar métricas consolidadas para obtener una primera perspectiva de la información procesada.

### 4.2 Financial Analytics

Permite analizar información financiera agregada mediante indicadores y visualizaciones.

Se utiliza para observar tendencias y distribuciones de la actividad financiera sintética.

### 4.3 Trade Blotter

Presenta información detallada de las operaciones financieras.

Incluye atributos como:

- Identificador de operación.
- Fecha de operación.
- Fecha de valor.
- Libro.
- Contraparte.
- Instrumento.
- Sentido BUY/SELL.
- Nominal.
- Moneda.
- Estado.

Su fuente principal es `main.vw_trade_enriched`.

### 4.4 Daily Position

Presenta posiciones agregadas por:

- Fecha de operación.
- Libro.
- Tipo de producto.
- Moneda.

Incluye cantidad de operaciones activas, nominal neto firmado y valor de mercado ilustrativo.

Su fuente es `main.vw_daily_position`.

### 4.5 Cashflow Reconciliation

Permite analizar flujos de caja esperados y liquidados.

Incluye importes esperados, importes liquidados, diferencias y estados de conciliación.

El proyecto dispone de dos vistas con propósitos diferentes:

- `main.vw_cashflow_reconciliation`: variación de liquidación y clasificación operativa.
- `core.vw_cashflow_reconciliation`: detalle de conciliación, importe pendiente y variación absoluta.

La tolerancia utilizada en los cálculos es 0,01 en la moneda de la transacción.

Las clasificaciones y estados admitidos dependen de la vista y de las reglas de transformación implementadas.

### 4.6 Reconciliation Summary

Presenta información agregada de conciliación por resultado y moneda.

Permite analizar:

- Cantidad de flujos.
- Total esperado.
- Total liquidado.
- Total pendiente.
- Diferencias acumuladas.

Su fuente es `core.vw_reconciliation_summary`.

### 4.7 Data Quality

Presenta excepciones identificadas durante el procesamiento y análisis de los datos.

Entre las condiciones contempladas por el SQL revisado se encuentran:

- Operaciones activas sin precio de mercado.
- Fechas de valor inválidas.
- Diferencias de liquidación.
- Operaciones canceladas asociadas a flujos de caja.

Su fuente es `main.vw_data_quality_exceptions`.

Las excepciones son elementos para revisión operativa; no representan por sí mismas una corrección automática de los datos.

### 4.8 Counterparty Risk

Permite analizar la exposición financiera ilustrativa por contraparte y moneda.

Los principales indicadores son:

- Exposición.
- Nominal neto firmado.
- Valor de mercado ilustrativo.
- Límite configurado.
- Utilización del límite.
- Límite disponible.
- Clasificación de riesgo.

Su fuente es `core.vw_counterparty_risk`, que utiliza la exposición calculada en `main.vw_counterparty_exposure`.

Los filtros funcionales disponibles permiten consultar por contraparte, moneda y estado de riesgo.

### 4.9 Treasury Risk Alerts

Presenta alertas asociadas a la utilización de los límites de riesgo configurados en el proyecto.

Las clasificaciones utilizadas son:

| Estado | Interpretación |
|---|---|
| NORMAL | Utilización inferior al umbral de advertencia |
| WARNING | Utilización igual o superior al umbral de advertencia |
| CRITICAL | Utilización igual o superior al umbral crítico |
| NO_LIMIT | Exposición sin límite configurado |

Los umbrales de demostración son 80% para advertencia y 100% para crítico.

Los límites son datos de prueba y no representan aprobaciones crediticias reales.

## 5. Controles y reglas de negocio

El proyecto incorpora controles en diferentes etapas del procesamiento.

### 5.1 Integridad y estructura

El esquema DuckDB define restricciones para diferentes entidades, incluyendo:

- Claves primarias.
- Relaciones mediante claves foráneas.
- Unicidad de referencias de operación.
- Restricciones de valores permitidos.
- Validación de nominal positivo.
- Validación de sentido BUY/SELL.
- Validación de fechas de operación y valor.

La implementación debe interpretarse junto con las diferencias de esquema documentadas en las notas técnicas.

### 5.2 Conciliación financiera

La lógica de conciliación utiliza una tolerancia de 0,01.

Se comparan importes esperados y liquidados para identificar diferencias y situaciones que requieren revisión.

### 5.3 Calidad de datos

Las vistas de excepciones permiten identificar condiciones que pueden afectar la calidad y consistencia de la información.

### 5.4 Riesgo de contraparte

La exposición se compara con límites ilustrativos configurados por contraparte y moneda.

Los porcentajes de utilización y los estados de riesgo permiten identificar escenarios de advertencia y criticidad.

## 6. Acceso al dashboard

La aplicación se ejecuta localmente mediante Flask.

Desde la raíz del repositorio, activa el entorno virtual y ejecuta la aplicación:

```powershell
.\projects\murex\.venv\Scripts\Activate.ps1
python .\projects\murex\dashboard\app.py
```

Una vez iniciada la aplicación, abre:

`http://127.0.0.1:5000/`

Para detener el servidor, utiliza `Ctrl + C` en la terminal donde se está ejecutando Flask.

## 7. API de reporting

El backend expone los siguientes endpoints:

| Endpoint | Función |
|---|---|
| `/` | Interfaz del dashboard |
| `/api/health` | Estado de conexión con la base |
| `/api/dashboard` | Información consolidada |
| `/api/report/<report_name>` | Dataset de un reporte específico |

La aplicación Flask utiliza una conexión de solo lectura a DuckDB para consultar la información de reporting.

Las respuestas se exponen en formato JSON.

## 8. Consideraciones técnicas

El proyecto utiliza información sintética y cálculos simplificados.

Es importante tener presentes las siguientes limitaciones:

- No existe conexión con un entorno MUREX real.
- Los datos no corresponden a operaciones financieras reales.
- Los precios y valores de mercado son ilustrativos.
- Los límites de riesgo no representan límites aprobados.
- No se realiza conversión entre monedas.
- Los nombres de tablas y reglas de negocio no corresponden a estructuras oficiales de MUREX.
- Algunas diferencias entre el esquema SQL, la base existente y las transformaciones están documentadas como pendientes de alineación.

## 9. Consideraciones para una implementación MUREX real

Antes de implementar lógica equivalente en un entorno real, se deben confirmar con el propietario de la plataforma y del dato:

- Diccionario y versión de MUREX aplicables.
- Modelo físico y lógico autorizado del DataMart.
- Definición de estados y eventos de operación.
- Convenciones de signo, moneda, nominal y valoración.
- Reglas de negocio, calendarios, zonas horarias y fechas de corte.
- Frecuencia de extracción, incrementalidad, reprocesos y trazabilidad.
- Reglas de acceso, confidencialidad y segregación.

No se deben trasladar estos nombres de tablas o reglas de ejemplo a producción sin validación funcional y técnica.

## 10. Resumen

El proyecto demuestra un flujo integral de ingeniería de datos y reportería financiera:

1. Ingesta de información sintética.
2. Validación y preparación en staging.
3. Transformación hacia un modelo analítico.
4. Construcción de vistas SQL.
5. Conciliación financiera.
6. Identificación de excepciones de calidad.
7. Monitoreo ilustrativo de riesgo de contraparte.
8. Exposición de información mediante Flask.
9. Visualización mediante un dashboard interactivo.

La solución permite demostrar conocimientos de Python, SQL, DuckDB, ETL, modelado de datos, APIs, reportería financiera y visualización.
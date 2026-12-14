# Consulta de Bases de Datos - Sumativa 3 (Semana 8)

Actividad **"Aplicando control de acceso a bases de datos"** - PRY2205, caso DBMS COLLEGE (biblioteca).

**Autor:** Gabriel Urra

## Contenido

- `Sumativa3_ConsultaBasededatos_GabrielUrra.sql`: script único con todas las sentencias organizadas por usuario.

## Casos resueltos

| Caso | Usuario | Descripción |
|------|---------|-------------|
| 1 | ADMIN / SYSTEM y PRY2205_USER1 | Estrategia de seguridad: usuarios, roles (`PRY2205_ROL_D`, `PRY2205_ROL_P`), privilegios y sinónimos públicos/privados. |
| 2 | PRY2205_USER2 | Informe Detalle Mensual de Préstamos: secuencia `SEQ_DET_PRESTAMO_MENSUAL` e `INSERT ... SELECT` en `DETALLE_PRESTAMO_MENSUAL` con cálculo de multas y rebajas. |
| 3 | PRY2205_USER1 | Vista `VW_RESUMEN_PRESTAMO_MENSUAL` e índices para optimizar su plan de ejecución. |

## Orden de ejecución

1. Conectado como **ADMIN** (Oracle Cloud) o **SYSTEM** (Oracle XE): sección del Caso 1.
2. Conectado como **PRY2205_USER1**: ejecutar el script que crea y pobla las tablas y luego su sección del Caso 1.
3. Conectado como **PRY2205_USER2**: Caso 2.
4. Conectado como **PRY2205_USER1**: Caso 3.

> En Oracle XE reemplazar el tablespace `DATA` por `USERS`.

## Herramientas

- Oracle Database (Cloud 19c / XE 21c)
- Oracle SQL Developer

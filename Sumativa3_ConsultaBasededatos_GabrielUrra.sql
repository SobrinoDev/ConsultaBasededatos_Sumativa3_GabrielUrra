/* =====================================================================
   PRY2205 - CONSULTA DE BASES DE DATOS - SEMANA 8
   Actividad: "Aplicando control de acceso a bases de datos"
   Caso: DBMS COLLEGE - Gestión de préstamos de biblioteca

   ORDEN DE EJECUCIÓN DEL SCRIPT
     1) USUARIO ADMIN (Oracle Cloud)  o  SYSTEM (Oracle XE)  -> CASO 1
     2) USUARIO PRY2205_USER1  -> ejecuta script crea/pobla tablas,
                                  sinónimos y grants sobre sus objetos (CASO 1)
     3) USUARIO PRY2205_USER2  -> CASO 2 (secuencia + informe detalle)
     4) USUARIO PRY2205_USER1  -> CASO 3 (vista + índices)

   NOTA: Las fechas se obtienen en forma PARAMÉTRICA a partir de SYSDATE.
         Fecha de proceso = mes y año de ejecución (MM/YYYY); se analizan
         los préstamos iniciados ese mismo mes del AÑO ANTERIOR.
   ===================================================================== */


/* #####################################################################
   ##                     USUARIO ADMIN / SYSTEM                       ##
   ##                CASO 1: ESTRATEGIA DE SEGURIDAD                   ##
   ##################################################################### */

-- ---------------------------------------------------------------------
-- Limpieza previa (permite re-ejecutar el script sin errores)
-- ---------------------------------------------------------------------
BEGIN
    EXECUTE IMMEDIATE 'DROP USER PRY2205_USER1 CASCADE';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP USER PRY2205_USER2 CASCADE';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP ROLE PRY2205_ROL_D';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP ROLE PRY2205_ROL_P';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- ---------------------------------------------------------------------
-- Creación de usuarios
--   Oracle Cloud : tablespace DATA
--   Oracle XE    : reemplazar DATA por USERS
-- ---------------------------------------------------------------------

-- Usuario dueño de las tablas del modelo (necesita espacio para tablas e índices)
CREATE USER PRY2205_USER1
IDENTIFIED BY "Bibliot3ca_DBMS1"
DEFAULT TABLESPACE DATA
TEMPORARY TABLESPACE TEMP
QUOTA UNLIMITED ON DATA;

-- Usuario desarrollador (solo consulta; secuencias y procedimientos ocupan poco)
CREATE USER PRY2205_USER2
IDENTIFIED BY "Bibliot3ca_DBMS2"
DEFAULT TABLESPACE DATA
TEMPORARY TABLESPACE TEMP
QUOTA 10M ON DATA;

-- ---------------------------------------------------------------------
-- Creación de roles
--   Se usan ROLES para agrupar privilegios relacionados que conforman un
--   perfil de trabajo (desarrollo / consulta), de modo que si mañana
--   ingresa otro usuario con el mismo perfil basta con asignarle el rol.
-- ---------------------------------------------------------------------
CREATE ROLE PRY2205_ROL_D;   -- Perfil dueño/diseñador de objetos  -> USER1
CREATE ROLE PRY2205_ROL_P;   -- Perfil consulta de tablas de USER1 -> USER2

-- ---------------------------------------------------------------------
-- Privilegios de sistema del rol PRY2205_ROL_D (Tabla 2 - USER1)
--   Crear tablas, índices (sobre sus propias tablas basta CREATE TABLE),
--   vistas y sinónimos privados y públicos.
-- ---------------------------------------------------------------------
GRANT CREATE SESSION,
      CREATE TABLE,
      CREATE VIEW,
      CREATE SYNONYM,
      CREATE PUBLIC SYNONYM
TO PRY2205_ROL_D;

-- ---------------------------------------------------------------------
-- Privilegios de sistema del rol PRY2205_ROL_P
--   Solo conexión. Los privilegios de OBJETO (SELECT/INSERT sobre las
--   tablas estrictamente necesarias) los otorga el dueño PRY2205_USER1
--   a este rol más abajo, en su sección.
-- ---------------------------------------------------------------------
GRANT CREATE SESSION TO PRY2205_ROL_P;

-- ---------------------------------------------------------------------
-- Asignación de roles a los usuarios (Tabla 3)
-- ---------------------------------------------------------------------
GRANT PRY2205_ROL_D TO PRY2205_USER1;
GRANT PRY2205_ROL_P TO PRY2205_USER2;

-- ---------------------------------------------------------------------
-- Privilegios INDIVIDUALES para PRY2205_USER2 (Tabla 2)
--   Crear secuencias, procedimientos y roles son privilegios que solo
--   necesita este usuario puntual, por lo que se asignan directamente
--   (no se justifica un rol para un único usuario). Además, los
--   privilegios recibidos vía rol NO se consideran dentro de un
--   procedimiento almacenado, por lo que CREATE PROCEDURE debe ser
--   directo.  -> Principio de menor privilegio.
-- ---------------------------------------------------------------------
GRANT CREATE SEQUENCE  TO PRY2205_USER2;
GRANT CREATE PROCEDURE TO PRY2205_USER2;
GRANT CREATE ROLE      TO PRY2205_USER2;

-- Verificación de usuarios, roles y privilegios
SELECT grantee, privilege FROM dba_sys_privs
WHERE  grantee IN ('PRY2205_USER1','PRY2205_USER2','PRY2205_ROL_D','PRY2205_ROL_P')
ORDER  BY grantee, privilege;

SELECT grantee, granted_role FROM dba_role_privs
WHERE  grantee IN ('PRY2205_USER1','PRY2205_USER2')
ORDER  BY grantee;


/* #####################################################################
   ##                       USUARIO PRY2205_USER1                      ##
   ##                CASO 1: OBJETOS, SINÓNIMOS Y ACCESOS              ##
   ##################################################################### */

-- ---------------------------------------------------------------------
-- PASO PREVIO: conectado como PRY2205_USER1 ejecutar el script entregado
-- que CREA y POBLA las tablas del Modelo Relacional (Figura 1).
-- ---------------------------------------------------------------------

-- ---------------------------------------------------------------------
-- SINÓNIMOS PÚBLICOS
--   Para las tablas que deben ser accedidas por OTRO usuario
--   (PRY2205_USER2 en el CASO 2) y también por USER1 en el CASO 3.
--   Un sinónimo público es visible para todos los usuarios, por lo que
--   USER2 no necesita conocer el esquema ni el nombre real de la tabla.
--   (El sinónimo NO otorga acceso: el acceso lo controla el GRANT.)
-- ---------------------------------------------------------------------
CREATE OR REPLACE PUBLIC SYNONYM SYN_PRESTAMO        FOR PRY2205_USER1.PRESTAMO;
CREATE OR REPLACE PUBLIC SYNONYM SYN_ALUMNO          FOR PRY2205_USER1.ALUMNO;
CREATE OR REPLACE PUBLIC SYNONYM SYN_CARRERA         FOR PRY2205_USER1.CARRERA;
CREATE OR REPLACE PUBLIC SYNONYM SYN_LIBRO           FOR PRY2205_USER1.LIBRO;
CREATE OR REPLACE PUBLIC SYNONYM SYN_VALOR_MULTA     FOR PRY2205_USER1.VALOR_MULTA_PRESTAMO;
CREATE OR REPLACE PUBLIC SYNONYM SYN_REBAJA_MULTA    FOR PRY2205_USER1.REBAJA_MULTA;
CREATE OR REPLACE PUBLIC SYNONYM SYN_DETALLE_PRESTAMO FOR PRY2205_USER1.DETALLE_PRESTAMO_MENSUAL;

-- ---------------------------------------------------------------------
-- SINÓNIMOS PRIVADOS
--   Para objetos que SOLO utiliza el propio USER1 (no se exponen a nadie
--   más). Un sinónimo privado existe únicamente en su esquema.
-- ---------------------------------------------------------------------
CREATE OR REPLACE SYNONYM SYN_RESUMEN_PRESTAMO FOR PRY2205_USER1.RESUMEN_PRESTAMO_MENSUAL;
CREATE OR REPLACE SYNONYM SYN_ESCUELA          FOR PRY2205_USER1.ESCUELA;

-- ---------------------------------------------------------------------
-- PRIVILEGIOS DE OBJETO AL ROL PRY2205_ROL_P (Tabla 3)
--   El dueño otorga al rol SOLO las tablas estrictamente necesarias para
--   construir el informe del CASO 2 (menor privilegio):
--   - SELECT en las tablas origen del informe.
--   - SELECT e INSERT en DETALLE_PRESTAMO_MENSUAL para registrar el
--     resultado del proceso mensual.
-- ---------------------------------------------------------------------
GRANT SELECT         ON PRESTAMO                 TO PRY2205_ROL_P;
GRANT SELECT         ON ALUMNO                   TO PRY2205_ROL_P;
GRANT SELECT         ON CARRERA                  TO PRY2205_ROL_P;
GRANT SELECT         ON LIBRO                    TO PRY2205_ROL_P;
GRANT SELECT         ON VALOR_MULTA_PRESTAMO     TO PRY2205_ROL_P;
GRANT SELECT         ON REBAJA_MULTA             TO PRY2205_ROL_P;
GRANT SELECT, INSERT ON DETALLE_PRESTAMO_MENSUAL TO PRY2205_ROL_P;


/* #####################################################################
   ##                       USUARIO PRY2205_USER2                      ##
   ##            CASO 2: INFORME DETALLE MENSUAL DE PRÉSTAMOS          ##
   ##################################################################### */

-- ---------------------------------------------------------------------
-- Secuencia para el número correlativo: aumenta en 1 por cada fila
-- insertada en DETALLE_PRESTAMO_MENSUAL.
-- ---------------------------------------------------------------------
BEGIN
    EXECUTE IMMEDIATE 'DROP SEQUENCE SEQ_DET_PRESTAMO_MENSUAL';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
CREATE SEQUENCE SEQ_DET_PRESTAMO_MENSUAL
START WITH 1
INCREMENT BY 1
NOCACHE
NOCYCLE;

-- ---------------------------------------------------------------------
-- Poblamiento de DETALLE_PRESTAMO_MENSUAL (INSERT con SELECT, sin WITH)
--   * FECHA_PROCESO  : mes y año de ejecución, formato MM/YYYY.
--   * Período        : préstamos con FECHA_INICIO en el mismo mes del año
--                      anterior (ej.: ejecución 10/2025 -> préstamos 10/2024).
--   * Días de atraso : fecha de entrega - fecha de término (0 si no hay
--                      atraso o si el libro aún no se devuelve).
--   * Valor multa    : tramo de VALOR_MULTA_PRESTAMO (Tabla 4) donde caen
--                      los días de atraso. Si cae en 2 tramos (ej.: 3 días)
--                      se toma el primero; si no cae en ninguno (ej.: 6
--                      días) la multa es 0, tal como muestra la Figura 2.
--   * Rebaja         : carreras en convenio (REBAJA_MULTA, Tabla 5).
--   * Valores redondeados a enteros.
--   * Todas las tablas se acceden por SINÓNIMOS PÚBLICOS (CASO 1).
--   * Las columnas se insertan en el orden de la tabla (Figura 2):
--     CORRELATIVO, FECHA_PROCESO, PRESTAMOID, LIBRO, EJEMPLARID, ALUMNO,
--     CARRERA, DIAS_ATRASO_DEVOLUCION, VALOR_MULTA
-- ---------------------------------------------------------------------
INSERT INTO SYN_DETALLE_PRESTAMO
SELECT SEQ_DET_PRESTAMO_MENSUAL.NEXTVAL       AS correlativo,
       m.fecha_proceso                        AS fecha_proceso,
       m.prestamoid                           AS prestamoid,
       m.libro                                AS libro,
       m.ejemplarid                           AS ejemplarid,
       m.alumno                               AS alumno,
       m.carrera                              AS carrera,
       m.dias_atraso                          AS dias_atraso_devolucion,
       -- multa por tramo de días, menos la rebaja si la carrera tiene convenio
       CASE
           WHEN m.dias_atraso > 0 THEN
                ROUND(
                    NVL((SELECT MIN(vm.valor_multa)
                           FROM SYN_VALOR_MULTA vm
                          WHERE m.dias_atraso BETWEEN vm.cant_dias_ini
                                                  AND vm.cant_dias_ter), 0)
                  * (1 - NVL((SELECT rm.porc_rebaja_multa
                                FROM SYN_REBAJA_MULTA rm
                               WHERE rm.carreraid = m.carreraid), 0) / 100)
                )
           ELSE 0
       END                                    AS valor_multa
FROM (
        SELECT TO_CHAR(SYSDATE, 'MM/YYYY')                          AS fecha_proceso,
               p.prestamoid                                         AS prestamoid,
               l.nombre_libro                                       AS libro,
               p.ejemplarid                                         AS ejemplarid,
               INITCAP(a.nombre || ' ' || a.apaterno || ' ' || a.amaterno)
                                                                    AS alumno,
               c.carreraid                                          AS carreraid,
               c.descripcion                                        AS carrera,
               CASE
                   WHEN p.fecha_entrega > p.fecha_termino
                   THEN ROUND(TRUNC(p.fecha_entrega) - TRUNC(p.fecha_termino))
                   ELSE 0
               END                                                  AS dias_atraso
          FROM SYN_PRESTAMO p
          JOIN SYN_ALUMNO   a ON a.alumnoid  = p.alumnoid
          JOIN SYN_CARRERA  c ON c.carreraid = a.carreraid
          JOIN SYN_LIBRO    l ON l.libroid   = p.libroid
         WHERE p.fecha_inicio >= ADD_MONTHS(TRUNC(SYSDATE, 'MM'), -12)
           AND p.fecha_inicio <  ADD_MONTHS(TRUNC(SYSDATE, 'MM'), -11)
         ORDER BY p.fecha_inicio, p.prestamoid
     ) m;

COMMIT;

-- ---------------------------------------------------------------------
-- Informe Detalle Mensual de Préstamos (Figura 2), ordenado por correlativo
-- ---------------------------------------------------------------------
SELECT d.correlativo              AS "CORRELATIVO",
       d.fecha_proceso            AS "FECHA_PROCESO",
       d.prestamoid               AS "PRESTAMOID",
       d.libro                    AS "LIBRO",
       d.ejemplarid               AS "EJEMPLARID",
       d.alumno                   AS "ALUMNO",
       d.carrera                  AS "CARRERA",
       d.dias_atraso_devolucion   AS "DIAS_ATRASO_DEVOLUCION",
       d.valor_multa              AS "VALOR_MULTA"
  FROM SYN_DETALLE_PRESTAMO d
 WHERE d.fecha_proceso = TO_CHAR(SYSDATE, 'MM/YYYY')
 ORDER BY d.correlativo;


/* #####################################################################
   ##                       USUARIO PRY2205_USER1                      ##
   ##            CASO 3: OPTIMIZACIÓN DE SENTENCIAS SQL                ##
   ##################################################################### */

-- =====================================================================
-- CASO 3.1: CREACIÓN DE VISTA VW_RESUMEN_PRESTAMO_MENSUAL
--   * Fuente: DETALLE_PRESTAMO_MENSUAL (resumen), vía sinónimos CASO 1.
--   * Join con CARRERA para obtener el total de alumnos de cada carrera
--     (subconsulta sobre ALUMNO).
--   * Devuelto en plazo  : DIAS_ATRASO_DEVOLUCION = 0
--     Devuelto fuera     : DIAS_ATRASO_DEVOLUCION > 0
--   * Correlativo con ROWNUM sobre la subconsulta ordenada por carrera.
--   * Vista de solo lectura (WITH READ ONLY).
-- =====================================================================
CREATE OR REPLACE VIEW VW_RESUMEN_PRESTAMO_MENSUAL
    (CORRELATIVO, FECHA_PROCESO, CARRERA, TOTAL_ALUMNOS_CARRERA,
     TOTAL_ALUMNOS_SOLICITA_LIBRO, TOTAL_DEVOL_EN_PLAZO,
     TOTAL_DEVOL_FUERA_PLAZO, VALOR_TOTAL_MULTA)
AS
SELECT ROWNUM,
       r.fecha_proceso,
       r.carrera,
       r.total_alumnos_carrera,
       r.total_alumnos_solicita,
       r.total_devol_en_plazo,
       r.total_devol_fuera_plazo,
       r.valor_total_multa
FROM (
        SELECT d.fecha_proceso                                       AS fecha_proceso,
               c.descripcion                                         AS carrera,
               -- subconsulta: total de alumnos de la carrera
               (SELECT COUNT(a.alumnoid)
                  FROM SYN_ALUMNO a
                 WHERE a.carreraid = c.carreraid)                    AS total_alumnos_carrera,
               COUNT(DISTINCT d.alumno)                              AS total_alumnos_solicita,
               SUM(CASE WHEN NVL(d.dias_atraso_devolucion, 0) = 0
                        THEN 1 ELSE 0 END)                           AS total_devol_en_plazo,
               SUM(CASE WHEN NVL(d.dias_atraso_devolucion, 0) > 0
                        THEN 1 ELSE 0 END)                           AS total_devol_fuera_plazo,
               ROUND(SUM(NVL(d.valor_multa, 0)))                     AS valor_total_multa
          FROM SYN_DETALLE_PRESTAMO d
          JOIN SYN_CARRERA c ON UPPER(TRIM(c.descripcion)) = UPPER(TRIM(d.carrera))
         WHERE d.fecha_proceso = TO_CHAR(SYSDATE, 'MM/YYYY')
         GROUP BY d.fecha_proceso, c.carreraid, c.descripcion
         ORDER BY c.descripcion ASC
     ) r
WITH READ ONLY;

-- Sinónimo privado para que USER1 consulte el informe sin el nombre real
CREATE OR REPLACE SYNONYM SYN_VW_RESUMEN_PRESTAMO FOR PRY2205_USER1.VW_RESUMEN_PRESTAMO_MENSUAL;

-- Consulta del informe (Figura 3)
SELECT * FROM SYN_VW_RESUMEN_PRESTAMO;

-- =====================================================================
-- CASO 3.2: CREACIÓN DE ÍNDICES
-- ---------------------------------------------------------------------
-- 1) Plan de ejecución ANTES de los índices (F10 en SQL Developer o
--    EXPLAIN PLAN). Se observa TABLE ACCESS FULL / STORAGE FULL sobre
--    ALUMNO (subconsulta por CARRERAID) y sobre DETALLE_PRESTAMO_MENSUAL
--    (filtro por FECHA_PROCESO y join por CARRERA).
-- =====================================================================
EXPLAIN PLAN FOR SELECT * FROM VW_RESUMEN_PRESTAMO_MENSUAL;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- 2) Índices sobre las columnas de filtro / join usadas por la vista
BEGIN
    EXECUTE IMMEDIATE 'DROP INDEX IDX_ALUMNO_CARRERA';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP INDEX IDX_DET_PRESTAMO_FECHA_CARR';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/
BEGIN
    EXECUTE IMMEDIATE 'DROP INDEX IDX_CARRERA_DESCRIPCION';
EXCEPTION WHEN OTHERS THEN NULL;
END;
/

-- Subconsulta del total de alumnos: ALUMNO.CARRERAID = CARRERA.CARRERAID
CREATE INDEX IDX_ALUMNO_CARRERA
    ON ALUMNO (carreraid);

-- Filtro por mes de proceso + columna de agrupación/join (CARRERA)
CREATE INDEX IDX_DET_PRESTAMO_FECHA_CARR
    ON DETALLE_PRESTAMO_MENSUAL (fecha_proceso, UPPER(TRIM(carrera)));

-- Join de CARRERA por su descripción (índice basado en función)
CREATE INDEX IDX_CARRERA_DESCRIPCION
    ON CARRERA (UPPER(TRIM(descripcion)));

-- Estadísticas actualizadas para que el optimizador considere los índices
BEGIN
    DBMS_STATS.GATHER_TABLE_STATS(USER, 'ALUMNO',                   cascade => TRUE);
    DBMS_STATS.GATHER_TABLE_STATS(USER, 'CARRERA',                  cascade => TRUE);
    DBMS_STATS.GATHER_TABLE_STATS(USER, 'DETALLE_PRESTAMO_MENSUAL', cascade => TRUE);
END;
/

-- 3) Plan de ejecución DESPUÉS de los índices: deben aparecer
--    INDEX RANGE SCAN y TABLE ACCESS BY INDEX ROWID (Figura 5).
EXPLAIN PLAN FOR SELECT * FROM VW_RESUMEN_PRESTAMO_MENSUAL;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY);

-- Verificación de índices creados
SELECT index_name, table_name, column_name, column_position
  FROM user_ind_columns
 WHERE index_name IN ('IDX_ALUMNO_CARRERA', 'IDX_DET_PRESTAMO_FECHA_CARR',
                      'IDX_CARRERA_DESCRIPCION')
 ORDER BY index_name, column_position;

/* ============================ FIN DEL SCRIPT ======================== */

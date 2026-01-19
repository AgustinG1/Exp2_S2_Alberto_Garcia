SET SERVEROUTPUT ON;
SHOW USER;

TRUNCATE TABLE USUARIO_CLAVE;

DECLARE
    -- ============================
    -- VARIABLES DE CONTROL FECHA
    -- ============================
    -- Fecha de proceso 
    v_fecha_proceso DATE := SYSDATE;

    -- ============================
    -- VARIABLES DEL EMPLEADO
    -- ============================
    v_id_emp           EMPLEADO.ID_EMP%TYPE;
    v_numrun_emp       EMPLEADO.NUMRUN_EMP%TYPE;
    v_dvrun_emp        EMPLEADO.DVRUN_EMP%TYPE;
    v_nombre_empleado  VARCHAR2(60);
    v_sueldo_base      EMPLEADO.SUELDO_BASE%TYPE;
    v_fecha_contrato   EMPLEADO.FECHA_CONTRATO%TYPE;
    v_pnombre_emp      EMPLEADO.PNOMBRE_EMP%TYPE;
    v_appaterno_emp    EMPLEADO.APPATERNO_EMP%TYPE;
    v_estado_civil     ESTADO_CIVIL.NOMBRE_ESTADO_CIVIL%TYPE;
    v_fecha_nacimiento EMPLEADO.FECHA_NAC%TYPE;

    -- ============================
    -- VARIABLES PARA USUARIO
    -- ============================
    v_primera_letra_estado VARCHAR2(1);
    v_tres_prim_letras     VARCHAR2(3);
    v_largo_nombre         NUMBER;
    v_ultimo_digito_sueldo VARCHAR2(1);
    v_anios_trabajado      NUMBER;
    v_menos_10             CHAR(1) := '';
    v_nombre_usuario       USUARIO_CLAVE.NOMBRE_USUARIO%TYPE;

    -- ============================
    -- VARIABLES PARA CLAVE
    -- ============================
    v_tercer_digito_rut          NUMBER;
    v_anio_nacimiento_mas_2      NUMBER;
    v_tres_ultimos_sueldo_menos1 NUMBER;
    v_dos_letras_apellido        VARCHAR2(2);
    v_mes_db                     NUMBER;
    v_anio_db                    NUMBER;
    v_clave_usuario              USUARIO_CLAVE.CLAVE_USUARIO%TYPE;

    -- ============================
    -- VARIABLES DE CONTROL
    -- ============================
    v_total_empleados NUMBER;
    v_procesados      NUMBER := 0;

    -- ============================
    -- CURSOR DE EMPLEADOS
    -- ============================
    CURSOR c_empleados IS
        SELECT
            e.id_emp,
            e.numrun_emp,
            e.dvrun_emp,
            e.fecha_nac,
            e.pnombre_emp,
            e.appaterno_emp,
            e.sueldo_base,
            e.fecha_contrato,
            ec.nombre_estado_civil,
            e.pnombre_emp || ' ' || e.snombre_emp || ' ' ||
            e.appaterno_emp || ' ' || e.apmaterno_emp AS nombre_completo
        FROM empleado e
        JOIN estado_civil ec
          ON e.id_estado_civil = ec.id_estado_civil
        WHERE e.id_emp BETWEEN 100 AND 320
        ORDER BY e.id_emp;

BEGIN
    -- TOTAL DE EMPLEADOS A PROCESAR
    SELECT COUNT(*)
    INTO v_total_empleados
    FROM empleado
    WHERE id_emp BETWEEN 100 AND 320;

    -- PROCESO PRINCIPAL
    FOR r IN c_empleados LOOP
        v_procesados := v_procesados + 1;

        -- ASIGNACIÓN DE DATOS DEL EMPLEADO
        v_id_emp           := r.id_emp;
        v_numrun_emp       := r.numrun_emp;
        v_dvrun_emp        := r.dvrun_emp;
        v_nombre_empleado  := r.nombre_completo;
        v_sueldo_base      := r.sueldo_base;
        v_fecha_contrato   := r.fecha_contrato;
        v_pnombre_emp      := r.pnombre_emp;
        v_appaterno_emp    := r.appaterno_emp;
        v_estado_civil     := r.nombre_estado_civil;
        v_fecha_nacimiento := r.fecha_nac;

        -- ============================
        -- CONSTRUCCIÓN DEL USUARIO
        -- ============================
        v_primera_letra_estado := LOWER(SUBSTR(v_estado_civil,1,1));
        v_tres_prim_letras     := UPPER(SUBSTR(v_pnombre_emp,1,3));
        v_largo_nombre         := LENGTH(v_pnombre_emp);
        v_ultimo_digito_sueldo := SUBSTR(TO_CHAR(v_sueldo_base),-1);

        -- CÁLCULO DE AÑOS DE SERVICIO
        v_anios_trabajado :=
            EXTRACT(YEAR FROM v_fecha_proceso) -
            EXTRACT(YEAR FROM v_fecha_contrato);

        -- MARCA X SI TIENE MENOS DE 10 AÑOS
            IF v_anios_trabajado < 10 THEN
                        v_menos_10 := 'X';
                    ELSE
                        v_menos_10 := '';
                    END IF;
        -- USUARIO FINAL
        v_nombre_usuario :=
              v_primera_letra_estado
           || v_tres_prim_letras
           || v_largo_nombre
           || '*'
           || v_ultimo_digito_sueldo
           || v_dvrun_emp
           || v_anios_trabajado
           || v_menos_10;

        -- ============================
        -- CONSTRUCCIÓN DE LA CLAVE
        -- ============================
        v_tercer_digito_rut := SUBSTR(TO_CHAR(v_numrun_emp),3,1);
        v_anio_nacimiento_mas_2 :=
            EXTRACT(YEAR FROM v_fecha_nacimiento) + 2;

        -- RESTAR 1 AL SUELDO COMPLETO Y TOMAR LOS ÚLTIMOS 3 DÍGITOS
        v_tres_ultimos_sueldo_menos1 :=
            SUBSTR(TO_CHAR(v_sueldo_base - 1), -3);

        -- LETRAS DEL APELLIDO SEGÚN ESTADO CIVIL
        IF v_estado_civil IN ('CASADO','ACUERDO DE UNION CIVIL') THEN
            v_dos_letras_apellido := LOWER(SUBSTR(v_appaterno_emp,1,2));
        ELSIF v_estado_civil IN ('SOLTERO','DIVORCIADO') THEN
            v_dos_letras_apellido :=
                LOWER(SUBSTR(v_appaterno_emp,1,1) || SUBSTR(v_appaterno_emp,-1));
        ELSIF v_estado_civil = 'VIUDO' THEN
            -- ANTEPENÚLTIMA Y PENÚLTIMA
            v_dos_letras_apellido :=
                LOWER(SUBSTR(v_appaterno_emp,-3,2));
        ELSE
            v_dos_letras_apellido :=
                LOWER(SUBSTR(v_appaterno_emp,-2,2));
        END IF;

        -- FECHA DE LA BASE DE DATOS
        v_mes_db  := EXTRACT(MONTH FROM v_fecha_proceso);
        v_anio_db := EXTRACT(YEAR FROM v_fecha_proceso);

        -- CLAVE FINAL
        v_clave_usuario :=
              v_tercer_digito_rut
           || v_anio_nacimiento_mas_2
           || v_tres_ultimos_sueldo_menos1
           || v_dos_letras_apellido
           || v_id_emp
           || v_mes_db
           || v_anio_db;
            
            
        -- INSERCIÓN EN TABLA DESTINO
        INSERT INTO usuario_clave
        VALUES (
            v_id_emp,
            v_numrun_emp,
            v_dvrun_emp,
            v_nombre_empleado,
            SUBSTR(v_nombre_usuario,1,20),
            SUBSTR(v_clave_usuario,1,20)
        );
    END LOOP;

    COMMIT;
END;
/

SELECT * FROM usuario_clave ORDER BY id_emp;

Create database sistema_academico

create table estudiantes(
	id_estudiante serial primary key,
	edad int,
	correo varchar(50),
	carrera varchar(50),
	estado varchar(40)
)

create table auditoria_estudiantes(
	id_auditoria serial primary key,
	fecha date,
	accion varchar(50),
	datos_anteriores TEXT,
    datos_nuevos TEXT
)

--Triggers
--Funcion y Trigger de validacion
create or replace function validar_estudiante()
returns trigger as
$$
Begin
	if New.edad < 18 THEN
		raise exception 'La edad debe ser mayor o igual a 18';
	end if;

	if position('@' in new.correo) = 0 Then
		raise exception 'El correo debe contener @';
	end if;

	if TRIM(New.carrera) = '' Then
		raise exception 'La carrera no puede estar vacia';
	end if;

	if NEW.estado NOT IN ('Activo', 'Inactivo', 'Graduado') THEN
        RAISE EXCEPTION 'Estado inválido';
    END IF;

	return new;
end;
$$
language plpgsql;


Create trigger trg_validar_estudiante
before insert or update on estudiantes
for each row
execute function validar_estudiante();

--Funcion y trigger de auditoria

CREATE OR REPLACE FUNCTION auditoria_estudiantes_fn()
RETURNS TRIGGER AS
$$
BEGIN

    IF TG_OP = 'INSERT' THEN

        INSERT INTO auditoria_estudiantes(
            fecha,
            accion,
            datos_nuevos
        )
        VALUES(
            CURRENT_DATE,
            'INSERT',
            ROW_TO_JSON(NEW)::TEXT
        );

        RETURN NEW;

    ELSIF TG_OP = 'UPDATE' THEN

        INSERT INTO auditoria_estudiantes(
            fecha,
            accion,
            datos_anteriores,
            datos_nuevos
        )
        VALUES(
            CURRENT_DATE,
            'UPDATE',
            ROW_TO_JSON(OLD)::TEXT,
            ROW_TO_JSON(NEW)::TEXT
        );

        RETURN NEW;

    ELSIF TG_OP = 'DELETE' THEN

        INSERT INTO auditoria_estudiantes(
            fecha,
            accion,
            datos_anteriores
        )
        VALUES(
            CURRENT_DATE,
            'DELETE',
            ROW_TO_JSON(OLD)::TEXT
        );

        RETURN OLD;

    END IF;

END;
$$
LANGUAGE plpgsql;


Create trigger trg_auditoria_estudiantes2
after insert or update or delete on estudiantes
for each row
execute function auditoria_estudiantes_fn();


--Crear usuarios con privilegios diferentes

Create user admin_matricula with password '12345';

Create user docente_consulta with password '12345';

Create user asistente_registro with password '12345';

--Permisos
--Administrador
Grant Select, insert, update, delete
on estudiantes to admin_matricula;
--Docente
Grant select
on estudiantes to docente_consulta;
--Asistente
Grant select, insert
on estudiantes to asistente_registro;
--Permisos para las secuencias
GRANT USAGE, SELECT
ON SEQUENCE estudiantes_id_estudiante_seq
TO admin_matricula;
GRANT USAGE, SELECT
ON SEQUENCE estudiantes_id_estudiante_seq
TO asistente_registro;


--Pruebas para evidencias
--Insert valido
INSERT INTO estudiantes
(edad, correo, carrera, estado)
VALUES
(20,'juan@gmail.com','Software','Activo');

INSERT INTO estudiantes
(edad, correo, carrera, estado)
VALUES
(20,'brian@gmail.com','Mecatronica','Activo');

--Insert invalido edad
INSERT INTO estudiantes
(edad, correo, carrera, estado)
VALUES
(16,'juan@gmail.com','Software','Activo');
--Error Correo
INSERT INTO estudiantes
(edad, correo, carrera, estado)
VALUES
(20,'juangmail.com','Software','Activo');
--Error carrera
INSERT INTO estudiantes
(edad, correo, carrera, estado)
VALUES
(20,'juan@gmail.com','','Activo');
--Error estado
INSERT INTO estudiantes
(edad, correo, carrera, estado)
VALUES
(20,'juan@gmail.com','Software','Suspendido');
--Update
UPDATE estudiantes
SET estado='Graduado'
WHERE id_estudiante=10;



--Delete
DELETE FROM estudiantes
WHERE id_estudiante=1;

--Ver auditoria
SELECT * FROM auditoria_estudiantes;





--Pruebas de usuario
--Admin Matriculado
SET ROLE admin_matricula;


--C
GRANT USAGE, SELECT
ON SEQUENCE auditoria_estudiantes_id_auditoria_seq
TO admin_matricula, asistente_registro;
GRANT INSERT ON auditoria_estudiantes TO admin_matricula;
GRANT INSERT ON auditoria_estudiantes TO asistente_registro;
INSERT INTO estudiantes
(edad, correo, carrera, estado)
VALUES
(21,'admin@epn.edu.ec','Software','Activo');
--R
SELECT * FROM estudiantes;
--U
UPDATE estudiantes
SET estado='Graduado'
WHERE correo='admin@epn.edu.ec';
--D
DELETE FROM estudiantes
WHERE correo='admin@epn.edu.ec';



--docente_consulta
SET ROLE docente_consulta;
--R
SELECT * FROM estudiantes;
--Se niega un insert
INSERT INTO estudiantes
(edad, correo, carrera, estado)
VALUES
(20,'docente@epn.edu.ec','Software','Activo');

--asistente_registro
SET ROLE asistente_registro;
--R
SELECT * FROM estudiantes;
--C
INSERT INTO estudiantes
(edad, correo, carrera, estado)
VALUES
(22,'asistente@epn.edu.ec','Software','Activo');
--Se niega un update
UPDATE estudiantes
SET estado='Graduado'
WHERE correo='asistente@epn.edu.ec';


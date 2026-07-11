/* =========================================================
   BASE DE DATOS PARA EL ENVÍO DE PAQUETES
   ========================================================= */

SET NOCOUNT ON;
GO


/* Primero borro los objetos por si vuelvo a ejecutar el código */

DROP PROCEDURE IF EXISTS sp_ConsultarPaquete;
GO

DROP TABLE IF EXISTS Conduce;
DROP TABLE IF EXISTS RutaNacional;
DROP TABLE IF EXISTS RutaConductor;
DROP TABLE IF EXISTS Internacional;
DROP TABLE IF EXISTS Nacional;
DROP TABLE IF EXISTS ConteoEnviosCiudad;
DROP TABLE IF EXISTS Ruta;
DROP TABLE IF EXISTS Paquete;
DROP TABLE IF EXISTS Camion;
DROP TABLE IF EXISTS Conductor;
DROP TABLE IF EXISTS CLocal;
GO


/* =========================================================
   TABLAS PRINCIPALES
   ========================================================= */


/* Tabla de las compañías o centros locales */

CREATE TABLE CLocal
(
    codigo_local CHAR(5)      NOT NULL,
    Nombre       NVARCHAR(80) NOT NULL,

    CONSTRAINT PK_CLocal
        PRIMARY KEY (codigo_local)
);
GO


/* Tabla para guardar los camiones */

CREATE TABLE Camion
(
    Placa           VARCHAR(10)   NOT NULL,
    CargaMaxima_kg  DECIMAL(10,2) NOT NULL,
    CiudadResguardo NVARCHAR(80)  NOT NULL,

    CONSTRAINT PK_Camion
        PRIMARY KEY (Placa),

    CONSTRAINT CK_Camion_CargaPositiva
        CHECK (CargaMaxima_kg > 0)
);
GO


/* Tabla de los conductores */

CREATE TABLE Conductor
(
    RFC       CHAR(13)      NOT NULL,
    Nombre    NVARCHAR(80)  NOT NULL,
    Direccion NVARCHAR(120) NOT NULL,

    CONSTRAINT PK_Conductor
        PRIMARY KEY (RFC)
);
GO


/* Aquí guardo la información general de todos los paquetes */

CREATE TABLE Paquete
(
    Codigo       VARCHAR(12)   NOT NULL,
    Destinatario NVARCHAR(80)  NOT NULL,
    Direccion    NVARCHAR(120) NOT NULL,
    Peso_kg      DECIMAL(8,2)  NOT NULL,

    CONSTRAINT PK_Paquete
        PRIMARY KEY (Codigo),

    CONSTRAINT CK_Paquete_Peso
        CHECK (Peso_kg > 0)
);
GO


/* Catálogo con los tipos de rutas disponibles */

CREATE TABLE Ruta
(
    Ruta NVARCHAR(20) NOT NULL,

    CONSTRAINT PK_Ruta
        PRIMARY KEY (Ruta)
);
GO


/* =========================================================
   PAQUETES NACIONALES E INTERNACIONALES
   ========================================================= */


/* Datos que solamente tienen los paquetes nacionales */

CREATE TABLE Nacional
(
    Codigo        VARCHAR(12)  NOT NULL,
    CiudadDestino NVARCHAR(80) NOT NULL,
    RFC           CHAR(13)     NOT NULL,

    CONSTRAINT PK_Nacional
        PRIMARY KEY (Codigo),

    CONSTRAINT FK_Nacional_Paquete
        FOREIGN KEY (Codigo)
        REFERENCES Paquete(Codigo)
        ON DELETE CASCADE,

    CONSTRAINT FK_Nacional_Conductor
        FOREIGN KEY (RFC)
        REFERENCES Conductor(RFC)
        ON DELETE NO ACTION
);
GO


/* Datos que solamente tienen los paquetes internacionales */

CREATE TABLE Internacional
(
    Codigo       VARCHAR(12)  NOT NULL,
    LineaAerea   NVARCHAR(80) NOT NULL,
    codigo_local CHAR(5)      NOT NULL,
    FEntrega     DATE         NOT NULL,

    CONSTRAINT PK_Internacional
        PRIMARY KEY (Codigo),

    CONSTRAINT FK_Internacional_Paquete
        FOREIGN KEY (Codigo)
        REFERENCES Paquete(Codigo)
        ON DELETE CASCADE,

    CONSTRAINT FK_Internacional_CLocal
        FOREIGN KEY (codigo_local)
        REFERENCES CLocal(codigo_local)
        ON DELETE NO ACTION
);
GO


/* =========================================================
   TABLAS PARA LAS RUTAS
   ========================================================= */


/* Un conductor puede tener varias rutas */

CREATE TABLE RutaConductor
(
    RFC  CHAR(13)     NOT NULL,
    Ruta NVARCHAR(20) NOT NULL,

    CONSTRAINT PK_RutaConductor
        PRIMARY KEY (RFC, Ruta),

    CONSTRAINT FK_RutaConductor_Conductor
        FOREIGN KEY (RFC)
        REFERENCES Conductor(RFC)
        ON DELETE CASCADE,

    CONSTRAINT FK_RutaConductor_Ruta
        FOREIGN KEY (Ruta)
        REFERENCES Ruta(Ruta)
        ON DELETE NO ACTION
);
GO


/* Un paquete nacional también puede pasar por varias rutas */

CREATE TABLE RutaNacional
(
    Codigo VARCHAR(12)  NOT NULL,
    Ruta   NVARCHAR(20) NOT NULL,

    CONSTRAINT PK_RutaNacional
        PRIMARY KEY (Codigo, Ruta),

    CONSTRAINT FK_RutaNacional_Nacional
        FOREIGN KEY (Codigo)
        REFERENCES Nacional(Codigo)
        ON DELETE CASCADE,

    CONSTRAINT FK_RutaNacional_Ruta
        FOREIGN KEY (Ruta)
        REFERENCES Ruta(Ruta)
        ON DELETE NO ACTION
);
GO


/* =========================================================
   RELACIÓN ENTRE CONDUCTORES Y CAMIONES
   ========================================================= */


/* La fecha forma parte de la llave porque un conductor puede
   manejar el mismo camión en diferentes días */

CREATE TABLE Conduce
(
    RFC   CHAR(13)    NOT NULL,
    Placa VARCHAR(10) NOT NULL,
    Fecha DATE        NOT NULL,

    CONSTRAINT PK_Conduce
        PRIMARY KEY (RFC, Placa, Fecha),

    CONSTRAINT FK_Conduce_Conductor
        FOREIGN KEY (RFC)
        REFERENCES Conductor(RFC)
        ON DELETE NO ACTION,

    CONSTRAINT FK_Conduce_Camion
        FOREIGN KEY (Placa)
        REFERENCES Camion(Placa)
        ON DELETE NO ACTION
);
GO


/* =========================================================
   TABLA PARA CONTAR LOS ENVÍOS POR CIUDAD
   ========================================================= */

CREATE TABLE ConteoEnviosCiudad
(
    CiudadDestino NVARCHAR(80) NOT NULL,
    CantidadEnvios INT          NOT NULL
        CONSTRAINT DF_ConteoEnviosCiudad_Cantidad
        DEFAULT (0),

    CONSTRAINT PK_ConteoEnviosCiudad
        PRIMARY KEY (CiudadDestino),

    CONSTRAINT CK_ConteoEnviosCiudad_Cantidad
        CHECK (CantidadEnvios >= 0)
);
GO


/* =========================================================
   TRIGGERS
   ========================================================= */


/* Este trigger evita que un paquete internacional
   también sea registrado como nacional */

CREATE OR ALTER TRIGGER TR_Nacional_UnSoloTipo
ON Nacional
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        INNER JOIN Internacional AS inter
            ON inter.Codigo = i.Codigo
    )
    BEGIN
        THROW 50001,
              N'El paquete no puede registrarse como nacional porque ya está registrado como internacional.',
              1;
    END;
END;
GO


/* Este hace la comprobación contraria */

CREATE OR ALTER TRIGGER TR_Internacional_UnSoloTipo
ON Internacional
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS
    (
        SELECT 1
        FROM inserted AS i
        INNER JOIN Nacional AS nac
            ON nac.Codigo = i.Codigo
    )
    BEGIN
        THROW 50002,
              N'El paquete no puede registrarse como internacional porque ya está registrado como nacional.',
              1;
    END;
END;
GO


/* Valido que la carga del camión esté entre 250 y 1250 kg */

CREATE OR ALTER TRIGGER TR_Camion_ValidarCarga
ON Camion
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Placa   VARCHAR(10);
    DECLARE @Carga   DECIMAL(10,2);
    DECLARE @Mensaje NVARCHAR(2048);

    SELECT TOP (1)
        @Placa = Placa,
        @Carga = CargaMaxima_kg
    FROM inserted
    WHERE CargaMaxima_kg < 250
       OR CargaMaxima_kg > 1250;

    IF @Placa IS NOT NULL
    BEGIN
        SET @Mensaje =
            CONCAT(
                N'No se pudo registrar el camión con placa ',
                @Placa,
                N'. La carga indicada es de ',
                @Carga,
                N' kg y debe estar entre 250 y 1250 kg.'
            );

        THROW 50003, @Mensaje, 1;
    END;
END;
GO


/* Cada vez que agrego un paquete nacional,
   aumento el contador de su ciudad de destino */

CREATE OR ALTER TRIGGER TR_Nacional_ContarCiudad
ON Nacional
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    /* Aquí guardo cuántos paquetes se insertaron por ciudad */

    DECLARE @NuevosEnvios TABLE
    (
        CiudadDestino NVARCHAR(80) NOT NULL PRIMARY KEY,
        Cantidad       INT          NOT NULL
    );

    INSERT INTO @NuevosEnvios
    (
        CiudadDestino,
        Cantidad
    )
    SELECT
        CiudadDestino,
        COUNT(*)
    FROM inserted
    GROUP BY CiudadDestino;


    /* Si la ciudad ya existe, aumento su cantidad */

    UPDATE conteo
    SET conteo.CantidadEnvios =
        conteo.CantidadEnvios + nuevos.Cantidad
    FROM ConteoEnviosCiudad AS conteo
    INNER JOIN @NuevosEnvios AS nuevos
        ON conteo.CiudadDestino = nuevos.CiudadDestino;


    /* Si todavía no existe, la agrego */

    INSERT INTO ConteoEnviosCiudad
    (
        CiudadDestino,
        CantidadEnvios
    )
    SELECT
        nuevos.CiudadDestino,
        nuevos.Cantidad
    FROM @NuevosEnvios AS nuevos
    WHERE NOT EXISTS
    (
        SELECT 1
        FROM ConteoEnviosCiudad AS conteo
        WHERE conteo.CiudadDestino = nuevos.CiudadDestino
    );
END;
GO


/* =========================================================
   INSERCIÓN DE DATOS
   ========================================================= */


/* Los diez tipos de rutas */

INSERT INTO Ruta(Ruta)
VALUES
    (N'Norte'),
    (N'Sur'),
    (N'Este'),
    (N'Oeste'),
    (N'Centro'),
    (N'Costera'),
    (N'Montaña'),
    (N'Frontera'),
    (N'Metropolitana'),
    (N'Rural');
GO


/* Centros locales */

INSERT INTO CLocal
(
    codigo_local,
    Nombre
)
VALUES
    ('CL001', N'Centro Local A'),
    ('CL002', N'Centro Local B'),
    ('CL003', N'Centro Local C'),
    ('CL004', N'Centro Local D');
GO


/* Camiones con cargas válidas */

INSERT INTO Camion
(
    Placa,
    CargaMaxima_kg,
    CiudadResguardo
)
VALUES
    ('ABC123',  800.00, N'CDMX'),
    ('DEF456', 1200.00, N'Guadalajara'),
    ('GHI789', 1000.00, N'Monterrey'),
    ('JKL321',  900.00, N'Puebla');
GO


/* Conductores */

INSERT INTO Conductor
(
    RFC,
    Nombre,
    Direccion
)
VALUES
    ('COND010101AAA', N'Juan Pérez',
     N'Av. Uno 100, CDMX'),

    ('COND020202BBB', N'María López',
     N'Calle Dos 200, Guadalajara'),

    ('COND030303CCC', N'Luis García',
     N'Av. Tres 300, Monterrey'),

    ('COND040404DDD', N'Ana Ruiz',
     N'Calle Cuatro 400, Puebla');
GO


/* Le asigno dos rutas a cada conductor */

INSERT INTO RutaConductor
(
    RFC,
    Ruta
)
VALUES
    ('COND010101AAA', N'Metropolitana'),
    ('COND010101AAA', N'Centro'),

    ('COND020202BBB', N'Costera'),
    ('COND020202BBB', N'Sur'),

    ('COND030303CCC', N'Norte'),
    ('COND030303CCC', N'Frontera'),

    ('COND040404DDD', N'Rural'),
    ('COND040404DDD', N'Montaña');
GO


/* Primero registro los datos generales de los paquetes */

INSERT INTO Paquete
(
    Codigo,
    Destinatario,
    Direccion,
    Peso_kg
)
VALUES
    ('PKN001', N'Carlos Díaz',
     N'Insurgentes 123, CDMX', 2.50),

    ('PKN002', N'Elena Ríos',
     N'Av. Vallarta 55, Guadalajara', 5.20),

    ('PKN003', N'Miguel Soto',
     N'Constitución 77, Monterrey', 1.10),

    ('PKN004', N'Sofía Méndez',
     N'Blvd. Atlixco 9, Puebla', 3.75),

    ('PKI005', N'Tom Smith',
     N'742 Evergreen, Springfield', 1.80),

    ('PKI006', N'Jane Doe',
     N'221B Baker Street, London', 4.40),

    ('PKI007', N'Hans Müller',
     N'Hauptstrasse 10, Berlin', 2.20),

    ('PKI008', N'Yuki Tanaka',
     N'1-1 Chiyoda, Tokyo', 3.10);
GO


/* Estos cuatro paquetes son nacionales */

INSERT INTO Nacional
(
    Codigo,
    CiudadDestino,
    RFC
)
VALUES
    ('PKN001', N'CDMX',        'COND010101AAA'),
    ('PKN002', N'Guadalajara', 'COND020202BBB'),
    ('PKN003', N'Monterrey',   'COND030303CCC'),
    ('PKN004', N'Puebla',      'COND040404DDD');
GO


/* Agrego dos rutas para cada paquete nacional */

INSERT INTO RutaNacional
(
    Codigo,
    Ruta
)
VALUES
    ('PKN001', N'Metropolitana'),
    ('PKN001', N'Centro'),

    ('PKN002', N'Costera'),
    ('PKN002', N'Oeste'),

    ('PKN003', N'Norte'),
    ('PKN003', N'Frontera'),

    ('PKN004', N'Rural'),
    ('PKN004', N'Montaña');
GO


/* Estos cuatro paquetes son internacionales */

INSERT INTO Internacional
(
    Codigo,
    LineaAerea,
    codigo_local,
    FEntrega
)
VALUES
    ('PKI005', N'AeroMéxico',
     'CL001', '20250928'),

    ('PKI006', N'British Airways',
     'CL002', '20250929'),

    ('PKI007', N'Lufthansa',
     'CL003', '20250930'),

    ('PKI008', N'ANA',
     'CL004', '20251001');
GO


/* Registro qué conductor manejó cada camión y en qué fecha */

INSERT INTO Conduce
(
    RFC,
    Placa,
    Fecha
)
VALUES
    ('COND010101AAA', 'ABC123', '20250925'),
    ('COND010101AAA', 'ABC123', '20251005'),
    ('COND010101AAA', 'DEF456', '20250926'),

    ('COND020202BBB', 'DEF456', '20250927'),
    ('COND020202BBB', 'ABC123', '20250930'),

    ('COND030303CCC', 'GHI789', '20250928'),
    ('COND040404DDD', 'JKL321', '20250929');
GO


/* =========================================================
   PROCEDIMIENTO PARA CONSULTAR UN PAQUETE
   ========================================================= */

CREATE OR ALTER PROCEDURE sp_ConsultarPaquete
    @Codigo VARCHAR(12)
AS
BEGIN
    SET NOCOUNT ON;


    /* Primero compruebo que el código exista */

    IF NOT EXISTS
    (
        SELECT 1
        FROM Paquete
        WHERE Codigo = @Codigo
    )
    BEGIN
        THROW 50010,
              N'No existe un paquete con el código indicado.',
              1;
    END;


    /* Si el paquete es nacional, muestro sus datos */

    IF EXISTS
    (
        SELECT 1
        FROM Nacional
        WHERE Codigo = @Codigo
    )
    BEGIN
        SELECT
            p.Codigo    AS Id,
            N'Nacional' AS TipoEnvio,
            p.Direccion,
            p.Peso_kg   AS Peso,
            c.RFC       AS RFCConductor,
            c.Nombre    AS Conductor
        FROM Paquete AS p
        INNER JOIN Nacional AS n
            ON p.Codigo = n.Codigo
        INNER JOIN Conductor AS c
            ON n.RFC = c.RFC
        WHERE p.Codigo = @Codigo;


        /* Rutas del paquete */

        SELECT
            rn.Ruta
        FROM RutaNacional AS rn
        WHERE rn.Codigo = @Codigo
        ORDER BY rn.Ruta;


        /* Camiones y fechas del conductor asignado */

        SELECT
            co.Placa,
            co.Fecha
        FROM Nacional AS n
        INNER JOIN Conduce AS co
            ON n.RFC = co.RFC
        WHERE n.Codigo = @Codigo
        ORDER BY co.Fecha;

        RETURN;
    END;


    /* Si es internacional, muestro la información correspondiente */

    IF EXISTS
    (
        SELECT 1
        FROM Internacional
        WHERE Codigo = @Codigo
    )
    BEGIN
        SELECT
            p.Codigo         AS Id,
            N'Internacional' AS TipoEnvio,
            p.Direccion,
            i.LineaAerea,
            i.codigo_local   AS CodigoCompaniaLocal
        FROM Paquete AS p
        INNER JOIN Internacional AS i
            ON p.Codigo = i.Codigo
        WHERE p.Codigo = @Codigo;

        RETURN;
    END;


    /* Esto pasa si existe en Paquete, pero todavía no tiene tipo */

    THROW 50011,
          N'El paquete existe, pero todavía no está registrado como nacional o internacional.',
          1;
END;
GO


/* =========================================================
   CONSULTAS PARA REVISAR LOS DATOS
   ========================================================= */

SELECT * FROM CLocal;
SELECT * FROM Camion;
SELECT * FROM Conductor;
SELECT * FROM Paquete;
SELECT * FROM Nacional;
SELECT * FROM Internacional;
SELECT * FROM Ruta;
SELECT * FROM RutaConductor;
SELECT * FROM RutaNacional;
SELECT * FROM Conduce;
SELECT * FROM ConteoEnviosCiudad;
GO


/* Reviso cuántos registros tiene cada tabla */

SELECT N'CLocal' AS Tabla, COUNT(*) AS Cantidad
FROM CLocal

UNION ALL

SELECT N'Camion', COUNT(*)
FROM Camion

UNION ALL

SELECT N'Conductor', COUNT(*)
FROM Conductor

UNION ALL

SELECT N'Paquete', COUNT(*)
FROM Paquete

UNION ALL

SELECT N'Nacional', COUNT(*)
FROM Nacional

UNION ALL

SELECT N'Internacional', COUNT(*)
FROM Internacional

UNION ALL

SELECT N'Ruta', COUNT(*)
FROM Ruta

UNION ALL

SELECT N'RutaConductor', COUNT(*)
FROM RutaConductor

UNION ALL

SELECT N'RutaNacional', COUNT(*)
FROM RutaNacional

UNION ALL

SELECT N'Conduce', COUNT(*)
FROM Conduce

UNION ALL

SELECT N'ConteoEnviosCiudad', COUNT(*)
FROM ConteoEnviosCiudad;
GO


/* =========================================================
   PRUEBAS DEL PROCEDIMIENTO
   ========================================================= */


/* Prueba con un paquete nacional */

EXEC sp_ConsultarPaquete
    @Codigo = 'PKN001';
GO


/* Prueba con un paquete internacional */

EXEC sp_ConsultarPaquete
    @Codigo = 'PKI005';
GO


/* =========================================================
   PRUEBAS DEL TRIGGER DE CAMIÓN
   ========================================================= */


/* Pruebo una carga menor de 250 kg */

BEGIN TRY

    INSERT INTO Camion
    (
        Placa,
        CargaMaxima_kg,
        CiudadResguardo
    )
    VALUES
    (
        'PRB200',
        200,
        N'Ciudad de prueba'
    );

END TRY
BEGIN CATCH

    SELECT
        N'Prueba con carga menor a 250 kg' AS Prueba,
        ERROR_MESSAGE() AS Mensaje;

END CATCH;
GO


/* Pruebo una carga mayor de 1250 kg */

BEGIN TRY

    INSERT INTO Camion
    (
        Placa,
        CargaMaxima_kg,
        CiudadResguardo
    )
    VALUES
    (
        'PRB1300',
        1300,
        N'Ciudad de prueba'
    );

END TRY
BEGIN CATCH

    SELECT
        N'Prueba con carga mayor a 1250 kg' AS Prueba,
        ERROR_MESSAGE() AS Mensaje;

END CATCH;
GO


/* =========================================================
   PRUEBA: UN NACIONAL NO PUEDE SER INTERNACIONAL
   ========================================================= */

BEGIN TRY

    BEGIN TRANSACTION;

    INSERT INTO Paquete
    (
        Codigo,
        Destinatario,
        Direccion,
        Peso_kg
    )
    VALUES
    (
        'PRB001',
        N'Persona de prueba',
        N'Dirección de prueba',
        5.00
    );

    INSERT INTO Nacional
    (
        Codigo,
        CiudadDestino,
        RFC
    )
    VALUES
    (
        'PRB001',
        N'CDMX',
        'COND010101AAA'
    );

    /* Aquí intento registrar el mismo paquete como internacional */

    INSERT INTO Internacional
    (
        Codigo,
        LineaAerea,
        codigo_local,
        FEntrega
    )
    VALUES
    (
        'PRB001',
        N'Aerolínea de prueba',
        'CL001',
        '20260101'
    );

    COMMIT TRANSACTION;

END TRY
BEGIN CATCH

    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    SELECT
        N'Intento de registrar un nacional como internacional' AS Prueba,
        ERROR_MESSAGE() AS Mensaje;

END CATCH;
GO


/* =========================================================
   PRUEBA: UN INTERNACIONAL NO PUEDE SER NACIONAL
   ========================================================= */

BEGIN TRY

    BEGIN TRANSACTION;

    INSERT INTO Paquete
    (
        Codigo,
        Destinatario,
        Direccion,
        Peso_kg
    )
    VALUES
    (
        'PRB002',
        N'Persona de prueba',
        N'Dirección de prueba',
        4.00
    );

    INSERT INTO Internacional
    (
        Codigo,
        LineaAerea,
        codigo_local,
        FEntrega
    )
    VALUES
    (
        'PRB002',
        N'Aerolínea de prueba',
        'CL002',
        '20260102'
    );

    /* Ahora intento registrarlo también como nacional */

    INSERT INTO Nacional
    (
        Codigo,
        CiudadDestino,
        RFC
    )
    VALUES
    (
        'PRB002',
        N'Monterrey',
        'COND030303CCC'
    );

    COMMIT TRANSACTION;

END TRY
BEGIN CATCH

    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    SELECT
        N'Intento de registrar un internacional como nacional' AS Prueba,
        ERROR_MESSAGE() AS Mensaje;

END CATCH;
GO


/* =========================================================
   PRUEBA DEL CONTEO DE ENVÍOS
   ========================================================= */

BEGIN TRANSACTION;

INSERT INTO Paquete
(
    Codigo,
    Destinatario,
    Direccion,
    Peso_kg
)
VALUES
(
    'PRB003',
    N'Cliente de prueba',
    N'Dirección de prueba',
    3.00
);

INSERT INTO Nacional
(
    Codigo,
    CiudadDestino,
    RFC
)
VALUES
(
    'PRB003',
    N'Querétaro',
    'COND010101AAA'
);


/* El trigger debió agregar Querétaro automáticamente */

SELECT
    CiudadDestino,
    CantidadEnvios
FROM ConteoEnviosCiudad
WHERE CiudadDestino = N'Querétaro';


/* Deshago la prueba para no dejar datos extras */

ROLLBACK TRANSACTION;
GO


/* Muestro el conteo que quedó guardado */

SELECT
    CiudadDestino,
    CantidadEnvios
FROM ConteoEnviosCiudad
ORDER BY CiudadDestino;
GO


/* =========================================================
   BORRADO OPCIONAL
   ========================================================= */


/* Si cambio el 0 por 1, se elimina todo al ejecutar esta parte */

DECLARE @BorrarObjetos BIT = 0;

IF @BorrarObjetos = 1
BEGIN
    DROP PROCEDURE IF EXISTS sp_ConsultarPaquete;

    DROP TABLE IF EXISTS Conduce;
    DROP TABLE IF EXISTS RutaNacional;
    DROP TABLE IF EXISTS RutaConductor;
    DROP TABLE IF EXISTS Internacional;
    DROP TABLE IF EXISTS Nacional;
    DROP TABLE IF EXISTS ConteoEnviosCiudad;
    DROP TABLE IF EXISTS Ruta;
    DROP TABLE IF EXISTS Paquete;
    DROP TABLE IF EXISTS Camion;
    DROP TABLE IF EXISTS Conductor;
    DROP TABLE IF EXISTS CLocal;
END;
GO
# Sistema de Gestión de Envíos con SQL Server

Base de datos relacional desarrollada en **SQL Server y T-SQL** para administrar paquetes nacionales e internacionales, conductores, camiones, rutas y centros locales.

El proyecto aplica restricciones, disparadores y un procedimiento almacenado para mantener la integridad de los datos y automatizar reglas importantes del sistema.

## Características principales

- Modelo relacional compuesto por **11 tablas**: 6 tablas principales y 5 tablas de relación o apoyo.
- Gestión de paquetes nacionales e internacionales.
- Relaciones entre conductores, camiones y rutas.
- Llaves primarias, llaves foráneas y restricciones `CHECK`.
- **4 disparadores** para validar y automatizar reglas de negocio.
- **1 procedimiento almacenado** para consultar paquetes.
- Datos de ejemplo y pruebas controladas con transacciones.

## Reglas de negocio implementadas

1. Un paquete puede ser nacional o internacional, pero no ambos.
2. La capacidad de un camión debe estar entre 250 y 1250 kg.
3. Los paquetes nacionales deben tener un conductor asignado.
4. Los paquetes internacionales deben estar relacionados con un centro local.
5. Las rutas asignadas deben existir previamente.
6. Al registrar un envío nacional se actualiza el conteo de envíos de su ciudad de destino.
7. Un conductor puede manejar distintos camiones y registrar diferentes fechas de conducción.

## Modelo de datos

```mermaid
erDiagram
    PAQUETE ||--o| NACIONAL : "puede ser"
    PAQUETE ||--o| INTERNACIONAL : "puede ser"

    CONDUCTOR ||--o{ NACIONAL : entrega
    CLOCAL ||--o{ INTERNACIONAL : recibe

    CONDUCTOR ||--o{ RUTA_CONDUCTOR : tiene
    RUTA ||--o{ RUTA_CONDUCTOR : asigna

    NACIONAL ||--o{ RUTA_NACIONAL : recorre
    RUTA ||--o{ RUTA_NACIONAL : pertenece

    CONDUCTOR ||--o{ CONDUCE : maneja
    CAMION ||--o{ CONDUCE : es_utilizado

    NACIONAL {
        varchar Codigo PK
        nvarchar CiudadDestino
        char RFC FK
    }

    INTERNACIONAL {
        varchar Codigo PK
        nvarchar LineaAerea
        char codigo_local FK
        date FEntrega
    }

    PAQUETE {
        varchar Codigo PK
        nvarchar Destinatario
        nvarchar Direccion
        decimal Peso_kg
    }

    CONDUCTOR {
        char RFC PK
        nvarchar Nombre
        nvarchar Direccion
    }

    CAMION {
        varchar Placa PK
        decimal CargaMaxima_kg
        nvarchar CiudadResguardo
    }

    CLOCAL {
        char codigo_local PK
        nvarchar Nombre
    }

    RUTA {
        nvarchar Ruta PK
    }

    CONTEO_ENVIOS_CIUDAD {
        nvarchar CiudadDestino PK
        int CantidadEnvios
    }
```

> `ConteoEnviosCiudad` es una tabla auxiliar actualizada automáticamente por el trigger `TR_Nacional_ContarCiudad`.

La exclusividad entre `Nacional` e `Internacional` se controla mediante disparadores.

## Disparadores

| Disparador | Función |
|---|---|
| `TR_Nacional_UnSoloTipo` | Evita registrar como nacional un paquete que ya es internacional. |
| `TR_Internacional_UnSoloTipo` | Evita registrar como internacional un paquete que ya es nacional. |
| `TR_Camion_ValidarCarga` | Valida que la capacidad del camión esté entre 250 y 1250 kg. |
| `TR_Nacional_ContarCiudad` | Actualiza automáticamente el conteo de envíos nacionales por ciudad. |

## Procedimiento almacenado

### `sp_ConsultarPaquete`

Recibe el código de un paquete y devuelve información diferente según su tipo.

Ejemplo para un paquete nacional:

```sql
EXEC sp_ConsultarPaquete
    @Codigo = 'PKN001';
```

Ejemplo para un paquete internacional:

```sql
EXEC sp_ConsultarPaquete
    @Codigo = 'PKI005';
```

## Demostración

### Consulta de un paquete nacional

El procedimiento almacenado devuelve los datos generales del paquete, su conductor, las rutas relacionadas y los camiones asociados.

![Consulta de paquete nacional](images/consulta-paquete-nacional.png)

### Validación de capacidad del camión

El trigger impide registrar camiones cuya carga máxima sea menor a 250 kg o mayor a 1250 kg.

![Validación de capacidad](images/trigger-camion-invalido.png)

### Conteo automático por ciudad

Al registrar un paquete nacional, el trigger actualiza automáticamente el número de envíos realizados a la ciudad de destino.

![Conteo de envíos](images/conteo-envios-ciudad.png)

## Estructura del repositorio

```text
sql-server-sistema-envios/
├── README.md
├── .gitignore
├── sql/
│   └── sistema_envios.sql
├── docs/
│   └── documentacion_tecnica.pdf
└── images/
    ├── consulta-paquete-nacional.png
    ├── trigger-camion-invalido.png
    └── conteo-envios-ciudad.png
```

## Cómo ejecutar el proyecto

### Requisitos

- Microsoft SQL Server.
- SQL Server Management Studio o alguna herramienta compatible con T-SQL.

### Pasos

1. Crear una base de datos vacía:

```sql
CREATE DATABASE SistemaEnvios;
GO

USE SistemaEnvios;
GO
```

2. Abrir el archivo [`sql/sistema_envios.sql`](sql/sistema_envios.sql).
3. Verificar que la base de datos seleccionada sea `SistemaEnvios`.
4. Ejecutar el script completo.
5. Revisar los resultados de las consultas y pruebas incluidas al final del archivo.

> **Importante:** el script elimina previamente los objetos del proyecto que tengan los mismos nombres para permitir que pueda ejecutarse nuevamente. Se recomienda utilizar una base de datos vacía destinada únicamente a esta práctica.

## Documentación

La documentación completa contiene el planteamiento del problema, reglas de negocio, diccionario de datos, relaciones, disparadores, procedimiento almacenado y limitaciones identificadas.

[Consultar documentación técnica](docs/documentacion_tecnica.pdf)

## Posibles mejoras

- Actualizar el conteo por ciudad también cuando un envío se modifica o elimina.
- Relacionar directamente cada paquete nacional con el camión y la fecha específica de su traslado.
- Separar el script de creación, los datos de prueba y las pruebas de validación en archivos independientes.
- Incorporar pruebas automatizadas de la base de datos.

## Aprendizajes

Durante el desarrollo de este proyecto practiqué:

- Diseño y normalización de bases de datos relacionales.
- Creación de tablas y relaciones en SQL Server.
- Uso de llaves primarias y foráneas.
- Aplicación de restricciones de integridad.
- Creación de disparadores.
- Desarrollo de procedimientos almacenados.
- Manejo de errores y transacciones.
- Elaboración de documentación técnica.

## Autor

**Pablo Vaquero**

Proyecto académico adaptado como parte de mi portafolio profesional.

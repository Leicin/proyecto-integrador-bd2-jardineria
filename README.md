# Proyecto Integrador - Bases de Datos II: Data Mart Jardinería

**Institución:** Institución Universitaria Digital de Antioquia (IU Digital)  
**Facultad:** Facultad de Ingeniería — Ingeniería de Software y Datos  
**Asignatura:** Bases de Datos II (`PREICA2602B020061`)  
**Autor:** Leicin Estiven Perea Mena  
**Docente:** Carolina Márquez  
**Motor de Base de Datos:** Microsoft SQL Server  

---

## Descripción General

Este repositorio consolida las cuatro evidencias de aprendizaje correspondientes al diseño, extracción, transformación, carga (ETL) y aseguramiento de calidad de datos para la solución de Inteligencia de Negocios (**Data Mart Jardinería**), construida a partir del sistema transaccional (`jardineria`) mediante una arquitectura de tres capas (`OLTP -> Staging -> Data Mart`).

```text
+-----------------------+      +---------------------------+      +-------------------------+
|   jardineria (OLTP)   | ---> | jardineria_staging (Capa) | ---> | DM_Jardineria (Estrella)|
|  8 tablas relacionales|      |  8 tablas espejo + audit  |      | Fact_Ventas + 3 Dim     |
+-----------------------+      +---------------------------+      +-------------------------+

                                                                               |
                                                                               v
                                                                  +-------------------------+
                                                                  | Pruebas Calidad (EA4)   |
                                                                  | Auditoría y Saneamiento |
                                                                  +-------------------------+

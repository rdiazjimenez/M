// =============================================
// Function: Siigo.getMvtosArchivos
// Description:
//   Lee y combina los archivos de SIIGO "Movimiento detallado (personalizado)"
//   (AAAAMM...Mvtos.xlsx, hoja "Mov-cuenta-contable") y devuelve una tabla con
//   el mismo esquema que usaban las consultas basadas en *ComprobDetall.xlsx,
//   para que el resto del libro no cambie.
// Parameters:
//   - Archivos (table): resultado de Folder.Files (Name, Content, Attributes).
//   - NombreArchivo (text): texto que debe contener el nombre, p. ej. "SIIGOMvtos".
//   - AnoDesde (number, opcional): año mínimo, tomado de los 4 primeros caracteres
//     del nombre del archivo (AAAAMM). null = todos.
//   - PrefijosCuenta (list | text, opcional): prefijos de cuenta, p. ej. {"1","2","3"}
//     o "1,2,3". null = todas las cuentas.
//   - Incluir (logical, opcional): true = solo esos prefijos; false (por defecto) =
//     excluir esos prefijos.
// Output (columnas):
//   Comprobante, Tipo comprobante, Fecha, Código contable, Nombre contable,
//   ID tercero, Nombre tercero, Sucursal, Descripción, Detalle, Centro de costo,
//   Valor base, CreditoDebito
// Notes:
//   - El encabezado se busca por la celda "Fecha elaboración" (no por número de fila)
//     y se descartan las filas sin fecha (pie "Procesado en ...").
//   - Sucursal y Detalle no existen en Mvtos: se devuelven en null para conservar
//     el esquema del modelo de datos.
//   - CreditoDebito = Crédito - Débito (igual que la versión ComprobDetall).
// History:
//   - 2026-12-09: versión inicial (migración ComprobDetall -> Mvtos).
// =============================================
(
    Archivos as table,
    NombreArchivo as text,
    optional AnoDesde as nullable number,
    optional PrefijosCuenta as any,
    optional Incluir as nullable logical
) as table =>
let
    HOJA = "Mov-cuenta-contable",
    COL_FECHA = "Fecha elaboración",

    Prefijos =
        if PrefijosCuenta = null then {}
        else if PrefijosCuenta is list then List.Transform(PrefijosCuenta, Text.From)
        else List.Select(List.Transform(Text.Split(Text.From(PrefijosCuenta), ","), Text.Trim), each _ <> ""),
    SoloIncluir = if Incluir = null then false else Incluir,

    // 1. Archivos: por nombre, sin ocultos, con Año/Mes desde el nombre
    PorNombre = Table.SelectRows(Archivos, each
        Text.Contains([Name], NombreArchivo)
        and [Attributes]?[Hidden]? <> true
        and not Text.StartsWith([Name], "~$")),
    ConPeriodo = Table.AddColumn(PorNombre, "Año", each try Number.From(Text.Start([Name], 4)) otherwise null, Int64.Type),
    PorAno = if AnoDesde = null then ConPeriodo
             else Table.SelectRows(ConPeriodo, each [Año] <> null and [Año] >= AnoDesde),

    // 2. Lectura de un archivo
    fnLeer = (Contenido as binary) as table =>
        let
            Hoja      = Excel.Workbook(Contenido, null, true){[Item = HOJA, Kind = "Sheet"]}[Data],
            PosHeader = List.PositionOf(Table.Column(Hoja, Table.ColumnNames(Hoja){0}), COL_FECHA),
            Datos     = if PosHeader < 0
                        then error Error.Record("Siigo.getMvtosArchivos", "No se encontró el encabezado '" & COL_FECHA & "' en la hoja " & HOJA)
                        else Table.PromoteHeaders(Table.Skip(Hoja, PosHeader), [PromoteAllScalars = true]),
            SoloMovs  = Table.SelectRows(Datos, each Value.Is(Record.Field(_, COL_FECHA), type date)
                                                   or Value.Is(Record.Field(_, COL_FECHA), type datetime))
        in
            SoloMovs,

    Leidos     = Table.AddColumn(PorAno, "Datos", each fnLeer([Content])),
    Combinados = if Table.IsEmpty(Leidos)
                 then error Error.Record("Siigo.getMvtosArchivos", "No hay archivos que contengan '" & NombreArchivo & "' para el periodo indicado")
                 else Table.Combine(Leidos[Datos]),

    // 3. Filtro de cuentas
    ConCodigo = Table.TransformColumns(Combinados, {{"Código cuentas contables", each if _ = null then null else Text.From(_), type text}}),
    Filtrado =
        if List.IsEmpty(Prefijos) then ConCodigo
        else Table.SelectRows(ConCodigo, each
            let
                Coincide = [Código cuentas contables] <> null
                    and List.AnyTrue(List.Transform(Prefijos, (p) => Text.StartsWith([Código cuentas contables], p)))
            in
                if SoloIncluir then Coincide else not Coincide),

    // 4. Tipos y cálculos
    Tipado = Table.TransformColumnTypes(Filtrado, {
        {COL_FECHA, type date},
        {"Nombre cuenta contable", type text},
        {"Identificación tercero", type text},
        {"Nombre tercero", type text},
        {"Nombre centro de costo", type text},
        {"Comprobante", type text},
        {"Descripción", type text},
        {"Valor base", type number},
        {"Débito", type number},
        {"Crédito", type number}
    }),
    ConNeto  = Table.AddColumn(Tipado, "CreditoDebito", each (if [Crédito] = null then 0 else [Crédito]) - (if [Débito] = null then 0 else [Débito]), type number),
    ConTipo  = Table.AddColumn(ConNeto, "Tipo comprobante", each if [Comprobante] = null then null else Text.BeforeDelimiter([Comprobante], "-"), type text),
    ConVacio = Table.AddColumn(Table.AddColumn(ConTipo, "Sucursal", each null, type text), "Detalle", each null, type text),

    // 5. Esquema final (nombres de la versión ComprobDetall)
    Renombrado = Table.RenameColumns(ConVacio, {
        {COL_FECHA, "Fecha"},
        {"Código cuentas contables", "Código contable"},
        {"Nombre cuenta contable", "Nombre contable"},
        {"Identificación tercero", "ID tercero"},
        {"Nombre centro de costo", "Centro de costo"}
    }),
    Resultado = Table.SelectColumns(Renombrado, {
        "Comprobante", "Tipo comprobante", "Fecha", "Código contable", "Nombre contable",
        "ID tercero", "Nombre tercero", "Sucursal", "Descripción", "Detalle",
        "Centro de costo", "Valor base", "CreditoDebito"
    })
in
    Resultado

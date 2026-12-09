// =============================================
// Function: Siigo.getMvto
// Description:
//   Lee y combina los archivos de SIIGO "Movimiento detallado (personalizado)"
//   (…Mvtos.xlsx, hoja "Mov-cuenta-contable") y los devuelve tipados, con los
//   nombres de columna originales de SIIGO más Source.Name.
// Parameters:
//   - connSiigoMvto (table): Folder.Files ya filtrado a los archivos Mvtos.
//   - PrefijosCuenta (list | text, opcional): prefijos de "Código cuentas contables",
//     p. ej. {"1","2","3"} o "1,2,3". null = todas las cuentas (comportamiento anterior).
//   - Incluir (logical, opcional): true = solo esos prefijos; false (defecto) = excluirlos.
// Notes:
//   - El encabezado se ubica por la celda "Fecha elaboración" y se descartan las filas
//     sin fecha (pie "Procesado en ..."), en lugar de Skip(4)/RemoveLastN(2) fijos.
//   - Con un solo argumento el resultado es el mismo que la versión anterior.
// History:
//   - 2026-12-09: encabezado/pie robustos, filtro opcional por prefijo de cuenta y
//     error claro si no hay archivos. Anterior en OlderVersions/Siigo.getMvto.20261209.pq
//   - 2026-04-14: refactor de manejo de archivos.
// =============================================
(
    connSiigoMvto as table,
    optional PrefijosCuenta as any,
    optional Incluir as nullable logical
) as table =>
let
    HOJA      = "Mov-cuenta-contable",
    COL_FECHA = "Fecha elaboración",
    COL_CTA   = "Código cuentas contables",

    Prefijos =
        if PrefijosCuenta = null then {}
        else if PrefijosCuenta is list then List.Transform(PrefijosCuenta, Text.From)
        else List.Select(List.Transform(Text.Split(Text.From(PrefijosCuenta), ","), Text.Trim), each _ <> ""),
    SoloIncluir = if Incluir = null then false else Incluir,

    // 1. Origen y filtro de archivos ocultos / temporales
    Archivos = Table.SelectRows(connSiigoMvto, each [Attributes]?[Hidden]? <> true and not Text.StartsWith([Name], "~$")),

    // 2. Transformar cada archivo (sin tipificación intermedia — se hace al final)
    fnLeer = (Contenido as binary) as table =>
        let
            Hoja      = Excel.Workbook(Contenido, null, true){[Item = HOJA, Kind = "Sheet"]}[Data],
            PosHeader = List.PositionOf(Table.Column(Hoja, Table.ColumnNames(Hoja){0}), COL_FECHA),
            Datos     = if PosHeader < 0
                        then error Error.Record("Siigo.getMvto", "No se encontró el encabezado '" & COL_FECHA & "' en la hoja " & HOJA)
                        else Table.PromoteHeaders(Table.Skip(Hoja, PosHeader), [PromoteAllScalars = true]),
            SoloMovs  = Table.SelectRows(Datos, each
                            Value.Is(Record.Field(_, COL_FECHA), type date)
                            or Value.Is(Record.Field(_, COL_FECHA), type datetime))
        in
            SoloMovs,
    Transformados = Table.AddColumn(Archivos, "Datos", each fnLeer([Content])),

    // 3. Seleccionar solo columnas útiles (renombrando en el mismo paso)
    Reducido = Table.SelectColumns(
        Table.RenameColumns(Transformados, {{"Name", "Source.Name"}}),
        {"Source.Name", "Datos"}
    ),

    // 4. Expandir — nombres derivados dinámicamente del primer archivo
    Expandido =
        if Table.IsEmpty(Reducido)
        then error Error.Record("Siigo.getMvto", "No hay archivos Mvtos para leer")
        else Table.ExpandTableColumn(Reducido, "Datos", Table.ColumnNames(Reducido{0}[Datos])),

    // 5. Filtro opcional por prefijo de cuenta
    CtaTexto = Table.TransformColumns(Expandido, {{COL_CTA, each if _ = null then null else Text.From(_), type text}}),
    Filtrado =
        if List.IsEmpty(Prefijos) then CtaTexto
        else Table.SelectRows(CtaTexto, each
            let
                Coincide = Record.Field(_, COL_CTA) <> null
                    and List.AnyTrue(List.Transform(Prefijos, (p) => Text.StartsWith(Record.Field(_, COL_CTA), p)))
            in
                if SoloIncluir then Coincide else not Coincide),

    // 6. Tipificación única y final (fecha directo como date)
    Tipificado = Table.TransformColumnTypes(
        Filtrado,
        {
            {COL_FECHA,                  type date},
            {COL_CTA,                    type text},
            {"Nombre cuenta contable",   type text},
            {"Identificación tercero",   type text},
            {"Nombre tercero",           type text},
            {"Nombre centro de costo",   type text},
            {"Comprobante",              type text},
            {"Descripción",              type text},
            {"Valor base",               type number},
            {"Débito",                   type number},
            {"Crédito",                  type number}
        }
    )
in
    Tipificado

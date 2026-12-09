// =============================================
// Function: General.mergeConfig
// Description:
//   Combina una configuración por defecto (record) con los valores de una tabla
//   del libro (p. ej. TablaConfig). Lo que esté en la tabla del libro gana;
//   las filas con Valor vacío o null se ignoran (queda el valor por defecto).
//   Las claves que solo existen en la tabla del libro también se agregan.
// Parameters:
//   - Defaults (record): valores por defecto, p. ej. LibPQ("EEFF.ConfigDefault").
//   - Overrides (table, opcional): tabla del libro. null = solo los valores por defecto.
//   - KeyColumn (text, opcional): columna de nombres. Por defecto "Nombre".
//   - ValueColumn (text, opcional): columna de valores. Por defecto "Valor".
// Example (consulta TablaConfig del libro):
//   let
//       Libro = try Excel.CurrentWorkbook(){[Name = "TablaConfig"]}[Content] otherwise null
//   in
//       LibPQ("General.mergeConfig")(LibPQ("EEFF.ConfigDefault"), Libro)
// History:
//   - 2026-12-09: versión inicial.
// =============================================
(
    Defaults as record,
    optional Overrides as nullable table,
    optional KeyColumn as nullable text,
    optional ValueColumn as nullable text
) as record =>
let
    Key   = if KeyColumn = null then "Nombre" else KeyColumn,
    Value = if ValueColumn = null then "Valor" else ValueColumn,

    Filas =
        if Overrides = null then {}
        else List.Select(
            Table.ToRecords(Table.SelectColumns(Overrides, {Key, Value})),
            each Record.Field(_, Key) <> null
                and Text.Trim(Text.From(Record.Field(_, Key))) <> ""
                and Record.Field(_, Value) <> null
                and Text.Trim(Text.From(Record.Field(_, Value))) <> ""),

    DelLibro = Record.FromList(
        List.Transform(Filas, each Record.Field(_, Value)),
        List.Transform(Filas, each Text.Trim(Text.From(Record.Field(_, Key))))),

    Resultado = Record.Combine({Defaults, DelLibro})
in
    Resultado

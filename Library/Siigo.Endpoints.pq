// =============================================
// Query: Siigo.Endpoints
// Description:
//   Tabla central de endpoints de la API de SIIGO (Name, ID, endpointUrl, Type).
//   Reemplaza la tabla comprimida (Binary.FromText) que cada libro tenía en la
//   consulta SiigoEndpoint. Uso en el libro:  SiigoEndpoint = LibPQ("Siigo.Endpoints")
//   Para agregar o cambiar un endpoint se edita este archivo (no el libro).
// History:
//   - 2026-12-09: versión inicial, mismos 10 endpoints del libro EEFF.
// =============================================
#table(
    type table [Name = text, ID = text, endpointUrl = text, Type = text],
    {
        {"Productos",                     "Producto", "https://api.siigo.com/v1/products",                          "Get"},
        {"Terceros",                      "Tercero",  "https://api.siigo.com/v1/customers",                         "Get"},
        {"Facturas de venta",             "FV",       "https://api.siigo.com/v1/invoices",                          "Get"},
        {"Notas crédito",                 "NC",       "https://api.siigo.com/v1/credit-notes",                      "Get"},
        {"Facturas de compra",            "FC",       "https://api.siigo.com/v1/purchases",                         "Get"},
        {"Recibos de caja",               "RC",       "https://api.siigo.com/v1/vouchers",                          "Get"},
        {"Comprobantes contables",        "CC",       "https://api.siigo.com/v1/journals",                          "Get"},
        {"Balance de prueba por tercero", "BPT",      "https://api.siigo.com/v1/test-balance-report-by-thirdparty", "Post"},
        {"Tipos de comprobantes",         "TCC",      "https://api.siigo.com/v1/document-types",                    "Get"},
        {"Centros de costo",              "CECO",     "https://api.siigo.com/v1/cost-centers",                      "Get"}
    }
)

// =============================================
// Query: EEFF.ConfigDefault
// Description:
//   Valores por defecto de la configuración de los libros EEFF (record Nombre -> Valor).
//   Cada libro solo pone en su tabla de Excel "TablaConfig" lo que cambia
//   (ruta del servidor, listas de cuentas, etc.); se combinan con General.mergeConfig.
//   "Ruta archivos servidor" no tiene valor por defecto: es propia de cada empresa.
// History:
//   - 2026-12-09: versión inicial.
// =============================================
[
    #"Carpeta fuentes info"                  = "FuentesInfo",
    #"Carpeta Bancolombia"                   = "Bancolombia",
    #"Carpeta Siigo"                         = "Siigo",
    #"Carpeta Shopify"                       = "Shopify",
    #"Carpeta PayU"                          = "PayU",
    #"Carpeta Bold"                          = "Bold",
    #"Carpeta PayPal"                        = "PayPal",
    #"Carpeta Rappi"                         = "Rappi",
    #"Carpeta Wompi"                         = "Wompi",
    #"Nombre archivo PUC SIIGO"              = "SIIGOPUC.xlsx",
    #"Nombre archivo Comprobante Detallado SIIGO" = "SIIGOComprobDetall",
    #"Nombre archivo Movimientos SIIGO"      = "SIIGOMvtos",
    #"Cuentas detalle movimientos SIIGO"     = "11",
    #"Cuentas sin tercero balance SIIGO"     = null
]

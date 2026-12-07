-- ============================================================================
-- Proyecto: Sistema de Control de Inventario Farmaceutico (Metodo FEFO)
-- Paradigma: Programacion Funcional (Haskell + Interfaz Grafica Nativa)
-- ============================================================================

module Main where

import Data.Char (toLower)
import Data.List (intercalate, sortBy)
import Data.Ord (comparing)
import System.Directory (doesFileExist)
import System.Environment (getArgs)
import System.IO (IOMode (WriteMode), hClose, hPutStr, openFile)
import System.Process (callCommand)
import Text.Read (readMaybe)

-- 1. TIPOS DE DATOS ALGEBRAICOS (ADT)

data Fecha = Fecha
  { anio :: Int,
    mes  :: Int,
    dia  :: Int
  }
  deriving (Eq, Ord)

instance Show Fecha where
  show (Fecha a m d) =
    pad d ++ "/" ++ pad m ++ "/" ++ pad (a `mod` 100)
    where
      pad n = if n < 10 then "0" ++ show n else show n

data EstadoLote
  = Caducado
  | AlertaProxima Int
  | Vigente Int
  deriving (Eq)

data Medicamento = Medicamento
  { codigoLote     :: String,
    nombre         :: String,
    cantidadCajas  :: Int,
    fechaCaducidad :: Fecha
  }
  deriving (Show, Eq)

-- 2. LOGICA PURA FEFO (INMUTABLE Y RECURSIVA MULTI-LOTE)

separarPor :: Char -> String -> [String]
separarPor _ [] = [""]
separarPor sep (c : cs)
  | c == sep  = "" : separarPor sep cs
  | otherwise =
      let (x : xs) = separarPor sep cs
       in (c : x) : xs

parsearFecha :: String -> Maybe Fecha
parsearFecha texto =
  let limpio = map (\c -> if c == '-' then '/' else c) texto
   in case separarPor '/' limpio of
        [p1, p2, p3] -> do
          n1 <- readMaybe p1
          n2 <- readMaybe p2
          n3 <- readMaybe p3
          let (d, m, aRaw) = if n1 > 31 then (n3, n2, n1) else (n1, n2, n3)
          let a = if aRaw < 100 then 2000 + aRaw else aRaw
          if d >= 1 && d <= 31 && m >= 1 && m <= 12 && a >= 2000 && a <= 2100
            then Just (Fecha a m d)
            else Nothing
        _ -> Nothing

diasTotales :: Fecha -> Int
diasTotales (Fecha a m d) = (a * 365) + (m * 30) + d

evaluarEstado :: Fecha -> Medicamento -> EstadoLote
evaluarEstado hoy med
  | diferencia < 0   = Caducado
  | diferencia <= 30 = AlertaProxima diferencia
  | otherwise        = Vigente diferencia
  where
    diferencia = diasTotales (fechaCaducidad med) - diasTotales hoy

filtrarAptos :: Fecha -> [Medicamento] -> [Medicamento]
filtrarAptos hoy = filter (\m -> evaluarEstado hoy m /= Caducado && cantidadCajas m > 0)

filtrarCaducados :: Fecha -> [Medicamento] -> [Medicamento]
filtrarCaducados hoy = filter (\m -> evaluarEstado hoy m == Caducado)

ordenarFEFO :: [Medicamento] -> [Medicamento]
ordenarFEFO = sortBy (comparing fechaCaducidad)

planDispensacionFEFO :: Fecha -> [Medicamento] -> [Medicamento]
planDispensacionFEFO hoy = ordenarFEFO . filtrarAptos hoy

-- Dispensacion recursiva multi-lote: si un lote no alcanza, completa con el siguiente mas proximo a vencer
dispensarMedicamento :: Fecha -> String -> Int -> [Medicamento] -> (String, [Medicamento])
dispensarMedicamento hoy buscado cant inventario
  | totalDisponible == 0 =
      ("No hay lotes vigentes disponibles para: " ++ buscado, inventario)
  | totalDisponible < cant =
      ( "Stock total insuficiente de " ++ buscado
          ++ " (solo hay " ++ show totalDisponible ++ " cajas vigentes entre todos sus lotes).",
        inventario
      )
  | otherwise =
      let (resumenLotes, nuevoInv) = consumirEnCascada cant candidatos inventario
       in ("Dispensado con exito (" ++ show cant ++ " cajas) usando: " ++ resumenLotes, nuevoInv)
  where
    normalizar = map toLower
    candidatos =
      filter
        (\m -> normalizar (nombre m) == normalizar buscado)
        (planDispensacionFEFO hoy inventario)
    totalDisponible = sum (map cantidadCajas candidatos)

    consumirEnCascada :: Int -> [Medicamento] -> [Medicamento] -> (String, [Medicamento])
    consumirEnCascada 0 _ inv = ("", inv)
    consumirEnCascada _ [] inv = ("", inv)
    consumirEnCascada faltante (lote : restoLotes) inv =
      let disponibles = cantidadCajas lote
          aTomar      = min faltante disponibles
          invActualizado = actualizarStock (codigoLote lote) aTomar inv
          etiqueta    = codigoLote lote ++ " (" ++ show aTomar ++ " cajas, cad. " ++ show (fechaCaducidad lote) ++ ")"
       in if faltante <= disponibles
            then (etiqueta, invActualizado)
            else
              let (sigEtiqueta, invFinal) = consumirEnCascada (faltante - aTomar) restoLotes invActualizado
               in (etiqueta ++ " + " ++ sigEtiqueta, invFinal)

    actualizarStock _ _ [] = []
    actualizarStock cod c (x : xs)
      | codigoLote x == cod = x {cantidadCajas = cantidadCajas x - c} : xs
      | otherwise           = x : actualizarStock cod c xs

inventarioInicial :: [Medicamento]
inventarioInicial =
  [ Medicamento "LOT-101" "Paracetamol 500mg" 45 (Fecha 2027 05 15),
    Medicamento "LOT-102" "Amoxicilina 500mg" 12 (Fecha 2026 12 18),
    Medicamento "LOT-103" "Paracetamol 500mg" 20 (Fecha 2026 12 10),
    Medicamento "LOT-104" "Metformina 850mg"  30 (Fecha 2026 11 20),
    Medicamento "LOT-105" "Losartan 50mg"     50 (Fecha 2027 02 01),
    Medicamento "LOT-106" "Amoxicilina 500mg" 18 (Fecha 2026 10 30)
  ]

-- 3. PERSISTENCIA EN ARCHIVO

serializarMed :: Medicamento -> String
serializarMed m =
  intercalate "|" [codigoLote m, nombre m, show (cantidadCajas m), show (fechaCaducidad m)]

deserializarMed :: String -> Maybe Medicamento
deserializarMed linea =
  case separarPor '|' linea of
    [cod, nom, cantS, fechS] -> do
      c <- readMaybe cantS
      f <- parsearFecha fechS
      Just (Medicamento cod nom c f)
    _ -> Nothing

guardarInventario :: FilePath -> [Medicamento] -> IO ()
guardarInventario ruta lista = do
  h <- openFile ruta WriteMode
  hPutStr h (unlines (map serializarMed lista))
  hClose h

cargarInventario :: FilePath -> IO [Medicamento]
cargarInventario ruta = do
  existe <- doesFileExist ruta
  if not existe
    then do
      guardarInventario ruta inventarioInicial
      return inventarioInicial
    else do
      contenido <- readFile ruta
      let meds = [m | linea <- lines contenido, Just m <- [deserializarMed linea]]
      length meds `seq` return meds

-- 4. GENERACION DE VISTAS HTML (ESTETICA ROSA / LILA)

filaHTML :: Fecha -> Medicamento -> String
filaHTML hoy med =
  "<tr>"
    ++ "<td><span class='lote-badge'>" ++ codigoLote med ++ "</span></td>"
    ++ "<td><strong>" ++ nombre med ++ "</strong></td>"
    ++ "<td>" ++ show (cantidadCajas med) ++ " cajas</td>"
    ++ "<td>" ++ show (fechaCaducidad med) ++ "</td>"
    ++ "<td>" ++ badgeEstado (evaluarEstado hoy med) ++ "</td>"
    ++ "</tr>"
  where
    badgeEstado Caducado =
      "<span class='badge badge-danger'>Caducado - Retirar</span>"
    badgeEstado (AlertaProxima d) =
      "<span class='badge badge-warn'>Vence en " ++ show d ++ " dias</span>"
    badgeEstado (Vigente d) =
      "<span class='badge badge-ok'>Vigente (" ++ show d ++ " dias)</span>"

generarReporteUnico :: String -> Fecha -> [Medicamento] -> FilePath -> IO ()
generarReporteUnico tituloSeccion hoy lista archivoSalida = do
  let filas =
        if null lista
          then "<tr><td colspan='5' class='empty'>No hay registros en esta categoria</td></tr>"
          else concatMap (filaHTML hoy) lista
      html =
        unlines
          [ "<!DOCTYPE html>",
            "<html lang='es'>",
            "<head>",
            "<meta charset='UTF-8'>",
            "<title>Control de Inventario FEFO</title>",
            "<link href='https://fonts.googleapis.com/css2?family=Quicksand:wght@500;600;700&display=swap' rel='stylesheet'>",
            "<style>",
            "  * { box-sizing: border-box; font-family: 'Quicksand', sans-serif; }",
            "  body { margin: 0; background: linear-gradient(135deg, #ffe4ee 0%, #f3e8ff 100%); color: #4a3b47; min-height: 100vh; padding: 32px; }",
            "  .card { max-width: 960px; margin: 0 auto; background: #ffffff; border-radius: 24px; padding: 28px; box-shadow: 0 10px 25px rgba(255, 107, 157, 0.15); border: 1.5px solid #fce7f3; }",
            "  h2 { margin-top: 0; font-size: 1.3rem; color: #d9467a; }",
            "  table { width: 100%; border-collapse: collapse; margin-top: 12px; }",
            "  th { text-align: left; padding: 12px; color: #8e7a89; font-size: 0.85rem; text-transform: uppercase; border-bottom: 2px solid #fce7f3; }",
            "  td { padding: 14px 12px; border-bottom: 1px solid #fdf2f8; font-size: 0.95rem; }",
            "  tr:hover td { background: #fff9fb; }",
            "  .lote-badge { background: #f3e8ff; color: #7e22ce; padding: 4px 10px; border-radius: 10px; font-weight: 700; font-size: 0.85rem; }",
            "  .badge { padding: 6px 12px; border-radius: 99px; font-size: 0.82rem; font-weight: 700; display: inline-block; }",
            "  .badge-ok { background: #dcfce7; color: #15803d; }",
            "  .badge-warn { background: #fef3c7; color: #b45309; }",
            "  .badge-danger { background: #fee2e2; color: #b91c1c; }",
            "  .empty { text-align: center; color: #8e7a89; padding: 20px; }",
            "</style>",
            "</head>",
            "<body>",
            "  <div class='card'>",
            "    <h2>" ++ tituloSeccion ++ "</h2>",
            "    <table>",
            "      <thead><tr><th>Lote</th><th>Medicamento</th><th>Stock</th><th>Caducidad</th><th>Estado</th></tr></thead>",
            "      <tbody>" ++ filas ++ "</tbody>",
            "    </table>",
            "  </div>",
            "</body>",
            "</html>"
          ]
  h <- openFile archivoSalida WriteMode
  hPutStr h html
  hClose h

-- 5. PUNTO DE ENTRADA (COMANDOS DEL MOTOR + INTERFAZ GRAFICA ETIQUETADA)

main :: IO ()
main = do
  let fechaSistema = Fecha 2026 12 01
  let archivoDB    = "inventario_fefo.txt"
  args <- getArgs
  inventario <- cargarInventario archivoDB

  case args of
    ["--todos"] ->
      generarReporteUnico
        "Inventario Completo de Medicamentos y Estado Sanitario"
        fechaSistema
        (ordenarFEFO inventario)
        "vista_fefo.html"

    ["--aptos"] ->
      generarReporteUnico
        "Inventario Priorizado para Dispensacion (Metodo FEFO)"
        fechaSistema
        (planDispensacionFEFO fechaSistema inventario)
        "vista_fefo.html"

    ["--caducados"] ->
      generarReporteUnico
        "Medicamentos Caducados (Alertas de Retiro)"
        fechaSistema
        (filtrarCaducados fechaSistema inventario)
        "vista_fefo.html"

    ["--agregar", cod, nom, cantS, fechS] ->
      case (readMaybe cantS :: Maybe Int, parsearFecha fechS) of
        (Just c, Just f) | c > 0 -> do
          let nuevoInv = Medicamento cod nom c f : inventario
          guardarInventario archivoDB nuevoInv
          putStr ("OK: Lote " ++ cod ++ " (" ++ show c ++ " cajas) registrado. Si llegaron mas lotes del mismo medicamento, ingresa el siguiente codigo de lote.")
        _ -> putStr "ERROR: Verifica que la cantidad sea un numero mayor a 0 y que la fecha tenga formato DD/MM/AA."

    ["--dispensar", nom, cantS] ->
      case readMaybe cantS :: Maybe Int of
        Just c | c > 0 -> do
          let (msg, nuevoInv) = dispensarMedicamento fechaSistema nom c inventario
          guardarInventario archivoDB nuevoInv
          putStr msg
        _ -> putStr "ERROR: Ingresa una cantidad valida de cajas mayor a 0."

    _ -> abrirInterfazGrafica

abrirInterfazGrafica :: IO ()
abrirInterfazGrafica = do
  let psScript =
        unlines
          [ "Add-Type -AssemblyName System.Windows.Forms",
            "Add-Type -AssemblyName System.Drawing",
            "$hsPath = Join-Path $PSScriptRoot 'GestionFEFO.hs'",
            "",
            "$form = New-Object System.Windows.Forms.Form",
            "$form.Text = 'Control de Inventario FEFO'",
            "$form.Size = New-Object System.Drawing.Size(510, 565)",
            "$form.StartPosition = 'CenterScreen'",
            "$form.BackColor = [System.Drawing.Color]::FromArgb(255, 240, 246)",
            "$form.FormBorderStyle = 'FixedDialog'",
            "$form.MaximizeBox = $false",
            "",
            "$fontGrp   = New-Object System.Drawing.Font('Segoe UI', 9.5, [System.Drawing.FontStyle]::Bold)",
            "$fontLbl   = New-Object System.Drawing.Font('Segoe UI', 8.5, [System.Drawing.FontStyle]::Bold)",
            "$fontTxt   = New-Object System.Drawing.Font('Segoe UI', 9.5)",
            "$fontBtn   = New-Object System.Drawing.Font('Segoe UI', 9.5, [System.Drawing.FontStyle]::Bold)",
            "$pinkDark  = [System.Drawing.Color]::FromArgb(217, 70, 122)",
            "$lblColor  = [System.Drawing.Color]::FromArgb(130, 80, 110)",
            "$pinkBtn   = [System.Drawing.Color]::FromArgb(255, 107, 157)",
            "$lilacMain = [System.Drawing.Color]::FromArgb(192, 132, 252)",
            "$lilacBtn  = [System.Drawing.Color]::FromArgb(167, 139, 250)",
            "$roseSoft  = [System.Drawing.Color]::FromArgb(244, 114, 182)",
            "$exitClr   = [System.Drawing.Color]::FromArgb(156, 163, 175)",
            "",
            "# Botones superiores de consulta",
            "$btnTodos = New-Object System.Windows.Forms.Button",
            "$btnTodos.Text = 'Ver todos los medicamentos (Inventario completo)'",
            "$btnTodos.Location = New-Object System.Drawing.Point(25, 20)",
            "$btnTodos.Size = New-Object System.Drawing.Size(445, 36)",
            "$btnTodos.BackColor = $lilacMain; $btnTodos.ForeColor = 'White'; $btnTodos.Font = $fontBtn; $btnTodos.FlatStyle = 'Flat'",
            "$form.Controls.Add($btnTodos)",
            "",
            "$btnAptos = New-Object System.Windows.Forms.Button",
            "$btnAptos.Text = 'Ver inventario priorizado (FEFO)'",
            "$btnAptos.Location = New-Object System.Drawing.Point(25, 64)",
            "$btnAptos.Size = New-Object System.Drawing.Size(445, 36)",
            "$btnAptos.BackColor = $pinkBtn; $btnAptos.ForeColor = 'White'; $btnAptos.Font = $fontBtn; $btnAptos.FlatStyle = 'Flat'",
            "$form.Controls.Add($btnAptos)",
            "",
            "$btnCad = New-Object System.Windows.Forms.Button",
            "$btnCad.Text = 'Ver medicamentos caducados (Alertas)'",
            "$btnCad.Location = New-Object System.Drawing.Point(25, 108)",
            "$btnCad.Size = New-Object System.Drawing.Size(445, 36)",
            "$btnCad.BackColor = $roseSoft; $btnCad.ForeColor = 'White'; $btnCad.Font = $fontBtn; $btnCad.FlatStyle = 'Flat'",
            "$form.Controls.Add($btnCad)",
            "",
            "# Panel: Registrar ingreso por lote individual",
            "$grpReg = New-Object System.Windows.Forms.GroupBox",
            "$grpReg.Text = ' Registrar ingreso de lote (uno por cada codigo de lote) '",
            "$grpReg.ForeColor = $pinkDark; $grpReg.Font = $fontGrp",
            "$grpReg.Location = New-Object System.Drawing.Point(25, 156)",
            "$grpReg.Size = New-Object System.Drawing.Size(445, 175)",
            "$form.Controls.Add($grpReg)",
            "",
            "$lblCod = New-Object System.Windows.Forms.Label; $lblCod.Text = 'Codigo de lote:'; $lblCod.Font = $fontLbl; $lblCod.ForeColor = $lblColor; $lblCod.Location = '15,24'; $lblCod.AutoSize = $true",
            "$txtCod = New-Object System.Windows.Forms.TextBox; $txtCod.Font = $fontTxt; $txtCod.Location = '15,42'; $txtCod.Width = 130; $txtCod.Text = 'LOT-132'",
            "",
            "$lblNom = New-Object System.Windows.Forms.Label; $lblNom.Text = 'Nombre del medicamento:'; $lblNom.Font = $fontLbl; $lblNom.ForeColor = $lblColor; $lblNom.Location = '160,24'; $lblNom.AutoSize = $true",
            "$txtNom = New-Object System.Windows.Forms.TextBox; $txtNom.Font = $fontTxt; $txtNom.Location = '160,42'; $txtNom.Width = 270; $txtNom.Text = 'Loratadina 10mg'",
            "",
            "$lblCant = New-Object System.Windows.Forms.Label; $lblCant.Text = 'Cajas de este lote:'; $lblCant.Font = $fontLbl; $lblCant.ForeColor = $lblColor; $lblCant.Location = '15,76'; $lblCant.AutoSize = $true",
            "$txtCant = New-Object System.Windows.Forms.TextBox; $txtCant.Font = $fontTxt; $txtCant.Location = '15,94'; $txtCant.Width = 130; $txtCant.Text = '3'",
            "",
            "$lblFech = New-Object System.Windows.Forms.Label; $lblFech.Text = 'Fecha de caducidad (DD/MM/AA):'; $lblFech.Font = $fontLbl; $lblFech.ForeColor = $lblColor; $lblFech.Location = '160,76'; $lblFech.AutoSize = $true",
            "$txtFech = New-Object System.Windows.Forms.TextBox; $txtFech.Font = $fontTxt; $txtFech.Location = '160,94'; $txtFech.Width = 160; $txtFech.Text = '15/03/27'",
            "",
            "$btnReg = New-Object System.Windows.Forms.Button; $btnReg.Text = 'Registrar Lote'; $btnReg.Location = '15,130'; $btnReg.Size = '415,32'; $btnReg.BackColor = $pinkDark; $btnReg.ForeColor = 'White'; $btnReg.Font = $fontBtn; $btnReg.FlatStyle = 'Flat'",
            "$grpReg.Controls.AddRange(@($lblCod,$txtCod,$lblNom,$txtNom,$lblCant,$txtCant,$lblFech,$txtFech,$btnReg))",
            "",
            "# Panel: Dispensar medicamento",
            "$grpDisp = New-Object System.Windows.Forms.GroupBox",
            "$grpDisp.Text = ' Dispensar medicamento (Salida automatica FEFO) '",
            "$grpDisp.ForeColor = $pinkDark; $grpDisp.Font = $fontGrp",
            "$grpDisp.Location = New-Object System.Drawing.Point(25, 342)",
            "$grpDisp.Size = New-Object System.Drawing.Size(445, 122)",
            "$form.Controls.Add($grpDisp)",
            "",
            "$lblDNom = New-Object System.Windows.Forms.Label; $lblDNom.Text = 'Nombre del medicamento a surtir:'; $lblDNom.Font = $fontLbl; $lblDNom.ForeColor = $lblColor; $lblDNom.Location = '15,24'; $lblDNom.AutoSize = $true",
            "$txtDNom = New-Object System.Windows.Forms.TextBox; $txtDNom.Font = $fontTxt; $txtDNom.Location = '15,42'; $txtDNom.Width = 270; $txtDNom.Text = 'Loratadina 10mg'",
            "",
            "$lblDCant = New-Object System.Windows.Forms.Label; $lblDCant.Text = 'Cajas a entregar:'; $lblDCant.Font = $fontLbl; $lblDCant.ForeColor = $lblColor; $lblDCant.Location = '300,24'; $lblDCant.AutoSize = $true",
            "$txtDCant = New-Object System.Windows.Forms.TextBox; $txtDCant.Font = $fontTxt; $txtDCant.Location = '300,42'; $txtDCant.Width = 130; $txtDCant.Text = '6'",
            "",
            "$btnDisp = New-Object System.Windows.Forms.Button; $btnDisp.Text = 'Dispensar Medicamento'; $btnDisp.Location = '15,78'; $btnDisp.Size = '415,32'; $btnDisp.BackColor = $lilacBtn; $btnDisp.ForeColor = 'White'; $btnDisp.Font = $fontBtn; $btnDisp.FlatStyle = 'Flat'",
            "$grpDisp.Controls.AddRange(@($lblDNom,$txtDNom,$lblDCant,$txtDCant,$btnDisp))",
            "",
            "# Boton Salir",
            "$btnSalir = New-Object System.Windows.Forms.Button",
            "$btnSalir.Text = 'Salir'",
            "$btnSalir.Location = New-Object System.Drawing.Point(25, 476)",
            "$btnSalir.Size = New-Object System.Drawing.Size(445, 36)",
            "$btnSalir.BackColor = $exitClr; $btnSalir.ForeColor = 'White'; $btnSalir.Font = $fontBtn; $btnSalir.FlatStyle = 'Flat'",
            "$form.Controls.Add($btnSalir)",
            "",
            "# Eventos conectados al motor Haskell",
            "$btnTodos.Add_Click({ runghc $hsPath --todos; Start-Process (Join-Path $PSScriptRoot 'vista_fefo.html') })",
            "$btnAptos.Add_Click({ runghc $hsPath --aptos; Start-Process (Join-Path $PSScriptRoot 'vista_fefo.html') })",
            "$btnCad.Add_Click({ runghc $hsPath --caducados; Start-Process (Join-Path $PSScriptRoot 'vista_fefo.html') })",
            "$btnReg.Add_Click({",
            "  $res = runghc $hsPath --agregar $txtCod.Text $txtNom.Text $txtCant.Text $txtFech.Text",
            "  [System.Windows.Forms.MessageBox]::Show($res, 'Registro de Lote')",
            "  if ($res -like 'OK:*') { $txtCod.Text = ''; $txtCant.Text = ''; $txtFech.Text = ''; $txtCod.Focus() }",
            "})",
            "$btnDisp.Add_Click({",
            "  $res = runghc $hsPath --dispensar $txtDNom.Text $txtDCant.Text",
            "  [System.Windows.Forms.MessageBox]::Show($res, 'Dispensacion FEFO')",
            "})",
            "$btnSalir.Add_Click({ $form.Close() })",
            "",
            "[void]$form.ShowDialog()"
          ]
  hPs <- openFile "interfaz_fefo.ps1" WriteMode
  hPutStr hPs psScript
  hClose hPs
  callCommand "powershell -ExecutionPolicy Bypass -WindowStyle Hidden -File interfaz_fefo.ps1"

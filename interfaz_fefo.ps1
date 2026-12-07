Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$hsPath = Join-Path $PSScriptRoot 'GestionFEFO.hs'

$form = New-Object System.Windows.Forms.Form
$form.Text = 'Control de Inventario FEFO'
$form.Size = New-Object System.Drawing.Size(510, 565)
$form.StartPosition = 'CenterScreen'
$form.BackColor = [System.Drawing.Color]::FromArgb(255, 240, 246)
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false

$fontGrp   = New-Object System.Drawing.Font('Segoe UI', 9.5, [System.Drawing.FontStyle]::Bold)
$fontLbl   = New-Object System.Drawing.Font('Segoe UI', 8.5, [System.Drawing.FontStyle]::Bold)
$fontTxt   = New-Object System.Drawing.Font('Segoe UI', 9.5)
$fontBtn   = New-Object System.Drawing.Font('Segoe UI', 9.5, [System.Drawing.FontStyle]::Bold)
$pinkDark  = [System.Drawing.Color]::FromArgb(217, 70, 122)
$lblColor  = [System.Drawing.Color]::FromArgb(130, 80, 110)
$pinkBtn   = [System.Drawing.Color]::FromArgb(255, 107, 157)
$lilacMain = [System.Drawing.Color]::FromArgb(192, 132, 252)
$lilacBtn  = [System.Drawing.Color]::FromArgb(167, 139, 250)
$roseSoft  = [System.Drawing.Color]::FromArgb(244, 114, 182)
$exitClr   = [System.Drawing.Color]::FromArgb(156, 163, 175)

# Botones superiores de consulta
$btnTodos = New-Object System.Windows.Forms.Button
$btnTodos.Text = 'Ver todos los medicamentos (Inventario completo)'
$btnTodos.Location = New-Object System.Drawing.Point(25, 20)
$btnTodos.Size = New-Object System.Drawing.Size(445, 36)
$btnTodos.BackColor = $lilacMain; $btnTodos.ForeColor = 'White'; $btnTodos.Font = $fontBtn; $btnTodos.FlatStyle = 'Flat'
$form.Controls.Add($btnTodos)

$btnAptos = New-Object System.Windows.Forms.Button
$btnAptos.Text = 'Ver inventario priorizado (FEFO)'
$btnAptos.Location = New-Object System.Drawing.Point(25, 64)
$btnAptos.Size = New-Object System.Drawing.Size(445, 36)
$btnAptos.BackColor = $pinkBtn; $btnAptos.ForeColor = 'White'; $btnAptos.Font = $fontBtn; $btnAptos.FlatStyle = 'Flat'
$form.Controls.Add($btnAptos)

$btnCad = New-Object System.Windows.Forms.Button
$btnCad.Text = 'Ver medicamentos caducados (Alertas)'
$btnCad.Location = New-Object System.Drawing.Point(25, 108)
$btnCad.Size = New-Object System.Drawing.Size(445, 36)
$btnCad.BackColor = $roseSoft; $btnCad.ForeColor = 'White'; $btnCad.Font = $fontBtn; $btnCad.FlatStyle = 'Flat'
$form.Controls.Add($btnCad)

# Panel: Registrar ingreso por lote individual
$grpReg = New-Object System.Windows.Forms.GroupBox
$grpReg.Text = ' Registrar ingreso de lote (uno por cada codigo de lote) '
$grpReg.ForeColor = $pinkDark; $grpReg.Font = $fontGrp
$grpReg.Location = New-Object System.Drawing.Point(25, 156)
$grpReg.Size = New-Object System.Drawing.Size(445, 175)
$form.Controls.Add($grpReg)

$lblCod = New-Object System.Windows.Forms.Label; $lblCod.Text = 'Codigo de lote:'; $lblCod.Font = $fontLbl; $lblCod.ForeColor = $lblColor; $lblCod.Location = '15,24'; $lblCod.AutoSize = $true
$txtCod = New-Object System.Windows.Forms.TextBox; $txtCod.Font = $fontTxt; $txtCod.Location = '15,42'; $txtCod.Width = 130; $txtCod.Text = 'LOT-132'

$lblNom = New-Object System.Windows.Forms.Label; $lblNom.Text = 'Nombre del medicamento:'; $lblNom.Font = $fontLbl; $lblNom.ForeColor = $lblColor; $lblNom.Location = '160,24'; $lblNom.AutoSize = $true
$txtNom = New-Object System.Windows.Forms.TextBox; $txtNom.Font = $fontTxt; $txtNom.Location = '160,42'; $txtNom.Width = 270; $txtNom.Text = 'Loratadina 10mg'

$lblCant = New-Object System.Windows.Forms.Label; $lblCant.Text = 'Cajas de este lote:'; $lblCant.Font = $fontLbl; $lblCant.ForeColor = $lblColor; $lblCant.Location = '15,76'; $lblCant.AutoSize = $true
$txtCant = New-Object System.Windows.Forms.TextBox; $txtCant.Font = $fontTxt; $txtCant.Location = '15,94'; $txtCant.Width = 130; $txtCant.Text = '3'

$lblFech = New-Object System.Windows.Forms.Label; $lblFech.Text = 'Fecha de caducidad (DD/MM/AA):'; $lblFech.Font = $fontLbl; $lblFech.ForeColor = $lblColor; $lblFech.Location = '160,76'; $lblFech.AutoSize = $true
$txtFech = New-Object System.Windows.Forms.TextBox; $txtFech.Font = $fontTxt; $txtFech.Location = '160,94'; $txtFech.Width = 160; $txtFech.Text = '15/03/27'

$btnReg = New-Object System.Windows.Forms.Button; $btnReg.Text = 'Registrar Lote'; $btnReg.Location = '15,130'; $btnReg.Size = '415,32'; $btnReg.BackColor = $pinkDark; $btnReg.ForeColor = 'White'; $btnReg.Font = $fontBtn; $btnReg.FlatStyle = 'Flat'
$grpReg.Controls.AddRange(@($lblCod,$txtCod,$lblNom,$txtNom,$lblCant,$txtCant,$lblFech,$txtFech,$btnReg))

# Panel: Dispensar medicamento
$grpDisp = New-Object System.Windows.Forms.GroupBox
$grpDisp.Text = ' Dispensar medicamento (Salida automatica FEFO) '
$grpDisp.ForeColor = $pinkDark; $grpDisp.Font = $fontGrp
$grpDisp.Location = New-Object System.Drawing.Point(25, 342)
$grpDisp.Size = New-Object System.Drawing.Size(445, 122)
$form.Controls.Add($grpDisp)

$lblDNom = New-Object System.Windows.Forms.Label; $lblDNom.Text = 'Nombre del medicamento a surtir:'; $lblDNom.Font = $fontLbl; $lblDNom.ForeColor = $lblColor; $lblDNom.Location = '15,24'; $lblDNom.AutoSize = $true
$txtDNom = New-Object System.Windows.Forms.TextBox; $txtDNom.Font = $fontTxt; $txtDNom.Location = '15,42'; $txtDNom.Width = 270; $txtDNom.Text = 'Loratadina 10mg'

$lblDCant = New-Object System.Windows.Forms.Label; $lblDCant.Text = 'Cajas a entregar:'; $lblDCant.Font = $fontLbl; $lblDCant.ForeColor = $lblColor; $lblDCant.Location = '300,24'; $lblDCant.AutoSize = $true
$txtDCant = New-Object System.Windows.Forms.TextBox; $txtDCant.Font = $fontTxt; $txtDCant.Location = '300,42'; $txtDCant.Width = 130; $txtDCant.Text = '6'

$btnDisp = New-Object System.Windows.Forms.Button; $btnDisp.Text = 'Dispensar Medicamento'; $btnDisp.Location = '15,78'; $btnDisp.Size = '415,32'; $btnDisp.BackColor = $lilacBtn; $btnDisp.ForeColor = 'White'; $btnDisp.Font = $fontBtn; $btnDisp.FlatStyle = 'Flat'
$grpDisp.Controls.AddRange(@($lblDNom,$txtDNom,$lblDCant,$txtDCant,$btnDisp))

# Boton Salir
$btnSalir = New-Object System.Windows.Forms.Button
$btnSalir.Text = 'Salir'
$btnSalir.Location = New-Object System.Drawing.Point(25, 476)
$btnSalir.Size = New-Object System.Drawing.Size(445, 36)
$btnSalir.BackColor = $exitClr; $btnSalir.ForeColor = 'White'; $btnSalir.Font = $fontBtn; $btnSalir.FlatStyle = 'Flat'
$form.Controls.Add($btnSalir)

# Eventos conectados al motor Haskell
$btnTodos.Add_Click({ runghc $hsPath --todos; Start-Process (Join-Path $PSScriptRoot 'vista_fefo.html') })
$btnAptos.Add_Click({ runghc $hsPath --aptos; Start-Process (Join-Path $PSScriptRoot 'vista_fefo.html') })
$btnCad.Add_Click({ runghc $hsPath --caducados; Start-Process (Join-Path $PSScriptRoot 'vista_fefo.html') })
$btnReg.Add_Click({
  $res = runghc $hsPath --agregar $txtCod.Text $txtNom.Text $txtCant.Text $txtFech.Text
  [System.Windows.Forms.MessageBox]::Show($res, 'Registro de Lote')
  if ($res -like 'OK:*') { $txtCod.Text = ''; $txtCant.Text = ''; $txtFech.Text = ''; $txtCod.Focus() }
})
$btnDisp.Add_Click({
  $res = runghc $hsPath --dispensar $txtDNom.Text $txtDCant.Text
  [System.Windows.Forms.MessageBox]::Show($res, 'Dispensacion FEFO')
})
$btnSalir.Add_Click({ $form.Close() })

[void]$form.ShowDialog()

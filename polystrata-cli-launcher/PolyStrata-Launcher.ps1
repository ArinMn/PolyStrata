# PolyStrata Launcher - graphical headless preset launcher
Add-Type -AssemblyName PresentationFramework

[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="PolyStrata CLI" Width="560" Height="820" WindowStartupLocation="CenterScreen"
        ResizeMode="CanMinimize" Background="#0B0E1A">
  <Window.Resources>
    <LinearGradientBrush x:Key="Accent" StartPoint="0,0" EndPoint="1,1">
      <GradientStop Color="#4285F4" Offset="0"/>
      <GradientStop Color="#9B59B6" Offset="0.55"/>
      <GradientStop Color="#EC407A" Offset="1"/>
    </LinearGradientBrush>
    <Style x:Key="Btn" TargetType="Button">
      <Setter Property="Height" Value="44"/>
      <Setter Property="Margin" Value="0,5"/>
      <Setter Property="FontSize" Value="15"/>
      <Setter Property="Foreground" Value="White"/>
      <Setter Property="Background" Value="#1A2038"/>
      <Setter Property="BorderBrush" Value="#2E3A5F"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="1" CornerRadius="12">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
      <Style.Triggers>
        <Trigger Property="IsMouseOver" Value="True">
          <Setter Property="Background" Value="#26315A"/>
          <Setter Property="BorderBrush" Value="#4285F4"/>
        </Trigger>
      </Style.Triggers>
    </Style>
  </Window.Resources>
  <Grid Margin="28">
    <Grid.RowDefinitions>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="Auto"/>
      <RowDefinition Height="*"/>
      <RowDefinition Height="Auto"/>
    </Grid.RowDefinitions>
    <StackPanel Grid.Row="0">
      <TextBlock Text="POLYSTRATA CLI" FontSize="34" FontWeight="Bold"
                 Foreground="{StaticResource Accent}" HorizontalAlignment="Center"/>
      <TextBlock Text="Headless model server &amp; synchronized PowerShell voice chat"
                 Foreground="#8A93B2" FontSize="13" HorizontalAlignment="Center" Margin="0,4,0,0"/>
      <TextBlock Name="GpuLine" Text="" Foreground="#00E5FF" FontSize="12" FontWeight="Bold" FontFamily="Consolas"
                 HorizontalAlignment="Center" Margin="0,3,0,0"/>
      <TextBlock Name="CpuLine" Text="" Foreground="#8A93B2" FontSize="11" FontFamily="Consolas"
                 HorizontalAlignment="Center" Margin="0,3,0,0" TextWrapping="Wrap" TextAlignment="Center"/>
    </StackPanel>
    <Border Grid.Row="1" Background="#141A30" CornerRadius="12" Padding="14" Margin="0,20,0,6">
     <StackPanel>
      <StackPanel Orientation="Horizontal" HorizontalAlignment="Center">
        <Ellipse Name="Dot" Width="12" Height="12" Fill="#E8B33D" Margin="0,0,10,0"/>
        <TextBlock Name="Status" Text="Checking..." Foreground="White" FontSize="14"/>
      </StackPanel>
      <TextBlock Name="StatusSub" Text="Waiting to load Gemma4-26B-A4B onto RTX 3070 8GB" Foreground="#A9B4D8" FontSize="11" FontFamily="Consolas" HorizontalAlignment="Center" Margin="0,4,0,0"/>
     </StackPanel>
    </Border>
    <ScrollViewer Grid.Row="2" MaxHeight="212" VerticalScrollBarVisibility="Auto">
      <StackPanel Name="PresetPanel"/>
    </ScrollViewer>
    <StackPanel Grid.Row="3" Margin="0,6,0,0">
      <Button Name="BtnChat" Style="{StaticResource Btn}" Content="Open chat (PowerShell UI)"/>
      <Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
        <Button Name="BtnMonitor" Grid.Column="0" Style="{StaticResource Btn}" Content="Live Monitor" Margin="0,5,5,5"/>
        <Button Name="BtnConsole" Grid.Column="1" Style="{StaticResource Btn}" Content="Classic Console" Margin="5,5,0,5"/>
      </Grid>
      <Button Name="BtnStop" Style="{StaticResource Btn}" Content="Stop current model"/>
    </StackPanel>
    <Border Grid.Row="4" Background="#0E1326" CornerRadius="12" Margin="0,12,0,0" Padding="12" MinHeight="96">
      <TextBox Name="Log" Background="Transparent" Foreground="#A9B4D8" BorderThickness="0"
               FontFamily="Consolas" FontSize="12" IsReadOnly="True" TextWrapping="Wrap"
               VerticalScrollBarVisibility="Auto"/>
    </Border>
    <TextBlock Grid.Row="5" Text="Presets auto-discovered from PolyStrata terminal - double-click desktop PolyStrata CLI anytime"
               Foreground="#5C6584" FontSize="12" HorizontalAlignment="Center" Margin="0,14,0,0"/>
  </Grid>
</Window>
"@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)
$dot = $window.FindName("Dot")
$status = $window.FindName("Status")
$log = $window.FindName("Log")
$gpuLine = $window.FindName("GpuLine")
$cpuLine = $window.FindName("CpuLine")
$statusSub = $window.FindName("StatusSub")
$presetPanel = $window.FindName("PresetPanel")
$presetDots = @{}

function Add-Log($text) {
    $stamp = Get-Date -Format "HH:mm:ss"
    $log.AppendText("[$stamp] $text`r`n")
    $log.ScrollToEnd()
}

function Get-Presets {
    $term = 'C:\Users\Arin-Mn\AppData\Local\Programs\PolyStrata\terminal'
    Get-ChildItem "$term\strata-gemma4*.json" | ForEach-Object {
        try { $c = Get-Content $_.FullName -Raw | ConvertFrom-Json
              if ($c.args) { [pscustomobject]@{ Name = if($c.display_name){$c.display_name}else{$_.BaseName}; File = $_.FullName } } } catch {}
    } | Sort-Object Name
}

$script:hwStatic = $null
function Update-Gpu {
    try {
        $g = (nvidia-smi --query-gpu=name,memory.used,memory.total,temperature.gpu,utilization.gpu,power.draw --format=csv,noheader,nounits 2>$null | Out-String).Trim() -split ',\s*'
        if ($g.Count -ge 6) { $gpuLine.Text = "$($g[0]) | VRAM $($g[1])/$($g[2]) MiB | $($g[3])C | $($g[4])% util | $([math]::Round([double]$g[5]))W" }
        if (-not $script:hwStatic) {
            $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
            $board = Get-CimInstance Win32_BaseBoard | Select-Object -First 1
            $script:hwStatic = "$($cpu.Name.Trim()) ($($cpu.NumberOfCores)C/$($cpu.NumberOfLogicalProcessors)T) | $($board.Product)"
        }
        $os = Get-CimInstance Win32_OperatingSystem
        $used = [math]::Round(($os.TotalVisibleMemorySize-$os.FreePhysicalMemory)/1MB,1); $tot = [math]::Round($os.TotalVisibleMemorySize/1MB,1)
        $cpuLine.Text = "$($script:hwStatic) | RAM $used/$tot GB"
    } catch {}
}

function Update-Status {
    # The server itself is the ground truth: green only if /v1/models answers.
    try {
        $models = Invoke-RestMethod http://127.0.0.1:8080/v1/models -TimeoutSec 2
        $dot.Fill = "#3DD68C"
        $status.Text = "Serving Gemma4 - 127.0.0.1:8080"
        $statusSub.Text = "API http://127.0.0.1:8080/v1 - MTP on - vision CPU"
        foreach ($k in $presetDots.Keys) {
            $presetDots[$k].Fill = if ($k -eq $script:activePreset) { "#3DD68C" } else { "#5C6584" }
        }
        $script:serving = $true
    } catch {
        $dot.Fill = "#E8B33D"
        $status.Text = "No model serving - pick a preset below"
        $statusSub.Text = "Waiting to load Gemma4-26B-A4B onto RTX 3070 8GB"
        foreach ($k in $presetDots.Keys) { $presetDots[$k].Fill = "#5C6584" }
        $script:serving = $false
    }
    Update-Gpu
}

function Stop-All {
    Get-NetTCPConnection -LocalPort 8080 -State Listen -ErrorAction SilentlyContinue | ForEach-Object { Stop-Process -Id $_.OwningProcess -Force }
    Start-Sleep 2
}

function Open-Chat {
    $chat = "C:/Users/Arin-Mn/AppData/Local/Programs/PolyStrata/polystrata-chat.ps1"
    Start-Process powershell.exe -ArgumentList "-NoExit","-ExecutionPolicy","Bypass","-File",$chat
}

$script:pollTimer = $null
$script:serverProc = $null
function Start-Preset($preset) {
    $script:lastPreset = $preset.Name
    Add-Log "Starting $($preset.Name)..."
    $script:activePreset = $preset.Name
    $status.Text = "Loading $($preset.Name)..."
    $dot.Fill = "#E8B33D"
    Stop-All
    $term = 'C:\Users\Arin-Mn\AppData\Local\Programs\PolyStrata\terminal'
    $py = "$term\.venv\Scripts\python.exe"
    $outLog = "$term\polystrata-server.out.log"
    $errLog = "$term\polystrata-server.err.log"
    $script:serverProc = Start-Process $py -ArgumentList "`"$term\serve\server.py`" --engine strata --config `"$($preset.File)`" --host 127.0.0.1 --port 8080" -WorkingDirectory $term -WindowStyle Hidden -RedirectStandardOutput $outLog -RedirectStandardError $errLog -PassThru
    Add-Log "Server log: $errLog"
    $script:pollCount = 0
    if ($script:pollTimer) { $script:pollTimer.Stop() }
    $timer2 = New-Object Windows.Threading.DispatcherTimer
    $script:pollTimer = $timer2
    $timer2.Interval = [TimeSpan]::FromSeconds(2)
    $timer2.Add_Tick({
        param($sender,$e)
        $script:pollCount++
        try { Invoke-RestMethod http://127.0.0.1:8080/v1/models -TimeoutSec 2 | Out-Null; $script:serving=$true } catch { $script:serving=$false }
        if ($script:serving) {
            $sender.Stop()
            Add-Log "Serving. Opening chat..."
            Open-Chat
        } elseif ($script:serverProc -and $script:serverProc.HasExited) {
            $sender.Stop()
            Add-Log "Server exited (code $($script:serverProc.ExitCode)). Last error lines:"
            if (Test-Path $errLog) { Get-Content $errLog -Tail 6 | ForEach-Object { Add-Log $_ } }
            $status.Text = "Load failed - see log below"
        } elseif ($script:pollCount -ge 90) {
            $sender.Stop()
            Add-Log "Timed out after 180s waiting for server. Last error lines:"
            if (Test-Path $errLog) { Get-Content $errLog -Tail 6 | ForEach-Object { Add-Log $_ } }
        }
    }.GetNewClosure())
    $timer2.Start()
}

foreach ($preset in Get-Presets) {
    $name = $preset.Name
    $button = New-Object Windows.Controls.Button
    $button.Style = $window.Resources["Btn"]
    $panel = New-Object Windows.Controls.StackPanel
    $panel.Orientation = "Horizontal"
    $d = New-Object Windows.Shapes.Ellipse
    $d.Width = 11; $d.Height = 11
    $d.Fill = "#5C6584"
    $d.Margin = "0,0,12,0"
    $label = New-Object Windows.Controls.TextBlock
    $label.Text = "Start $name"
    $panel.Children.Add($d) | Out-Null
    $panel.Children.Add($label) | Out-Null
    $button.Content = $panel
    $presetDots[$name] = $d
    $captured = $preset
    $button.Add_Click({ Start-Preset $captured }.GetNewClosure())
    $presetPanel.Children.Add($button) | Out-Null
}

$window.FindName("BtnChat").Add_Click({ Open-Chat })
$window.FindName("BtnStop").Add_Click({
    if ($script:pollTimer) { $script:pollTimer.Stop() }
    $script:activePreset = $null
    Stop-All
    Add-Log "Stopped."
    Update-Status
})
$window.FindName("BtnMonitor").Add_Click({ Start-Process "http://127.0.0.1:8080/" })
$window.FindName("BtnConsole").Add_Click({ Start-Process "C:\Users\Arin-Mn\AppData\Local\Programs\PolyStrata\START-HERE.bat" })

$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromSeconds(10)
$timer.Add_Tick({ Update-Status })
$timer.Start()

Update-Status
Add-Log "Ready (build 2026-12-20 fix2, non-blocking load). Pick a preset - PowerShell chat opens automatically once green."
$window.ShowDialog() | Out-Null

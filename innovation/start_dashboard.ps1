<#
================================================================================
SCRIPT      : start_dashboard.ps1
STUDENT NAME: IRIHO BAHATI Prince
STUDENT ID  : 20252IMA067
GROUP       : Thursday Group D
PROJECT NAME: Poultry Farm Management & Production Tracking System
DESCRIPTION : Interactive Web Dashboard & Clerk Portal server connected live
              to Oracle 21c PDB (D_20252IMA067_PRINCE_PLTRY_DB).
              Reads credentials from environment variables POULTRY_DB_USER /
              POULTRY_DB_PWD / POULTRY_DB_TNS or uses local OS-auth Bequeath.
================================================================================
#>

param(
    [int]$Port = 8085
)

$ErrorActionPreference = "Stop"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$htmlPath  = Join-Path $scriptDir "index.html"

function Invoke-OracleQuery {
    param([string]$SqlBody)

    $connectStr = "/ as sysdba"
    $preamble = @"
ALTER SESSION SET CONTAINER = d_20252ima067_prince_pltry_db;
ALTER SESSION SET CURRENT_SCHEMA = prince_admin;
"@
    if ($env:POULTRY_DB_USER -and $env:POULTRY_DB_PWD -and $env:POULTRY_DB_TNS) {
        $connectStr = "$($env:POULTRY_DB_USER)/$($env:POULTRY_DB_PWD)@$($env:POULTRY_DB_TNS)"
        $preamble = ""
    }

    $fullSql = @"
SET PAGESIZE 0 FEEDBACK OFF VERIFY OFF HEADING OFF ECHO OFF LINESIZE 32767 TRIMSPOOL ON
$preamble
$SqlBody
EXIT;
"@
    $out = $fullSql | & "sqlplus.exe" -S $connectStr 2>&1 | Out-String
    return $out.Trim()
}

function Get-DashboardJson {
    $sql = @"
SELECT 'PDB|' || SYS_CONTEXT('USERENV', 'CON_NAME') FROM dual;
SELECT 'RULE|' || fn_check_dml_rule(SYSDATE) FROM dual;
SELECT 'KPI|' ||
    (SELECT COUNT(*) FROM hen WHERE status='ACTIVE') || '|' ||
    (SELECT COUNT(*) FROM clutch_observation) || '|' ||
    (SELECT NVL(SUM(stock_quantity),0) FROM product_inventory WHERE product_type='TABLE_EGG') || '|' ||
    (SELECT NVL(SUM(total_amount_rwf),0) FROM sales_order WHERE order_status='COMPLETED') || '|' ||
    pkg_poultry_ops.fn_calc_fcr(16)
FROM dual;
SELECT 'DIET|' || diet_id || '|' || crude_protein_pct || '|' || total_hens || '|' || total_eggs_laid || '|' || avg_eggs_per_week
FROM vw_diet_production_summary ORDER BY diet_id;
SELECT 'DIST|' || c.district || '|' || COUNT(so.order_id) || '|' || SUM(so.total_amount_rwf)
FROM sales_order so JOIN customer c ON so.customer_id = c.customer_id
WHERE so.order_status = 'COMPLETED'
GROUP BY c.district ORDER BY SUM(so.total_amount_rwf) DESC;
SELECT 'INV|' || product_id || '|' || product_name || '|' || unit_price_rwf || '|' || stock_quantity || '|' || reorder_level
FROM product_inventory ORDER BY product_id;
SELECT 'AUD|' || log_id || '|' || TO_CHAR(change_timestamp,'YYYY-MM-DD HH24:MI:SS') || '|' ||
       changed_by || '|' || table_name || '|' || operation_type || '|' || NVL(record_id,'-') || '|' ||
       action_result || '|' || REPLACE(NVL(reason_msg,'-'),'|','/')
FROM audit_log ORDER BY log_id DESC FETCH FIRST 12 ROWS ONLY;
"@
    $raw = Invoke-OracleQuery -SqlBody $sql
    $lines = $raw -split "`r?`n" | Where-Object { $_.Trim() -ne "" }

    $pdb = ""; $rule = ""
    $kpis = @{ hens=0; clutches=0; eggTrays=0; revenueRwf=0; fcr16=0 }
    $diets = @(); $districts = @(); $inventory = @(); $audits = @()

    foreach ($ln in $lines) {
        $p = $ln -split '\|'
        switch ($p[0]) {
            'PDB'  { $pdb = $p[1] }
            'RULE' { $rule = ($p[1..($p.Length-1)] -join ' | ') }
            'KPI'  { $kpis = @{ hens=$p[1]; clutches=$p[2]; eggTrays=$p[3]; revenueRwf=$p[4]; fcr16=$p[5] } }
            'DIET' { $diets += @{ id=$p[1]; cp=$p[2]; hens=$p[3]; totalEggs=$p[4]; avgEggs=$p[5] } }
            'DIST' { $districts += @{ district=$p[1]; orders=$p[2]; revenue=$p[3] } }
            'INV'  { $inventory += @{ id=$p[1]; name=$p[2]; price=$p[3]; stock=$p[4]; reorder=$p[5] } }
            'AUD'  { $audits += @{ id=$p[1]; ts=$p[2]; user=$p[3]; table=$p[4]; op=$p[5]; rec=$p[6]; res=$p[7]; reason=$p[8] } }
        }
    }

    return (@{
        pdbName   = $pdb
        ruleStatus= $rule
        kpis      = $kpis
        diets     = $diets
        districts = $districts
        inventory = $inventory
        audits    = $audits
    } | ConvertTo-Json -Depth 5)
}

function Invoke-PlaceOrder {
    param($BodyJson)
    $req = $BodyJson | ConvertFrom-Json

    # Strict whitelist sanitization before passing into PL/SQL block
    $cust = ($req.customer_id -replace '[^A-Z0-9\-]', '')
    $prod = ($req.product_id -replace '[^A-Z0-9\-]', '')
    $mode = ($req.payment_mode -replace '[^A-Z_]', '')
    $qty  = [int]$req.quantity
    $txRef = "WEB-" + (Get-Date -Format "yyyyMMddHHmmssfff")

    $plsql = @"
SET SERVEROUTPUT ON
DECLARE
    v_oid NUMBER;
    v_tot NUMBER;
BEGIN
    pkg_poultry_ops.sp_process_sale('$cust', '$prod', $qty, '$mode', '$txRef', v_oid, v_tot);
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('ORDER_OK|' || v_oid || '|' || v_tot);
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('ORDER_ERR|' || SQLERRM);
END;
/
"@
    $raw = Invoke-OracleQuery -SqlBody $plsql
    if ($raw -match 'ORDER_OK\|([^|]+)\|([^\r\n]+)') {
        return (@{ ok=$true; message="SUCCESS: Order #$($Matches[1]) committed in Oracle PDB! Total: $($Matches[2]) RWF (Ref: $txRef)" } | ConvertTo-Json)
    } elseif ($raw -match 'ORDER_ERR\|(.+)') {
        return (@{ ok=$false; message="BLOCKED BY ORACLE PL/SQL: $($Matches[1].Trim())" } | ConvertTo-Json)
    } else {
        return (@{ ok=$false; message="Oracle Response: $raw" } | ConvertTo-Json)
    }
}

$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add("http://localhost:$Port/")
$listener.Start()
Write-Host "Poultry Farm Live Oracle Dashboard running at http://localhost:$Port/"
Write-Host "Press Ctrl+C to stop."

try {
    while ($listener.IsListening) {
        $ctx = $listener.GetContext()
        $req = $ctx.Request
        $res = $ctx.Response

        try {
            if ($req.Url.AbsolutePath -eq "/api/dashboard") {
                $json = Get-DashboardJson
                $buf = [System.Text.Encoding]::UTF8.GetBytes($json)
                $res.ContentType = "application/json; charset=utf-8"
                $res.OutputStream.Write($buf, 0, $buf.Length)
            }
            elseif ($req.Url.AbsolutePath -eq "/api/place-order" -and $req.HttpMethod -eq "POST") {
                $sr = New-Object System.IO.StreamReader($req.InputStream)
                $body = $sr.ReadToEnd()
                $json = Invoke-PlaceOrder -BodyJson $body
                $buf = [System.Text.Encoding]::UTF8.GetBytes($json)
                $res.ContentType = "application/json; charset=utf-8"
                $res.OutputStream.Write($buf, 0, $buf.Length)
            }
            else {
                $html = [System.IO.File]::ReadAllText($htmlPath, [System.Text.Encoding]::UTF8)
                $buf = [System.Text.Encoding]::UTF8.GetBytes($html)
                $res.ContentType = "text/html; charset=utf-8"
                $res.OutputStream.Write($buf, 0, $buf.Length)
            }
        } catch {
            $err = (@{ ok=$false; message=$_.Exception.Message } | ConvertTo-Json)
            $buf = [System.Text.Encoding]::UTF8.GetBytes($err)
            $res.StatusCode = 500
            $res.ContentType = "application/json; charset=utf-8"
            $res.OutputStream.Write($buf, 0, $buf.Length)
        } finally {
            $res.Close()
        }
    }
} finally {
    $listener.Stop()
}

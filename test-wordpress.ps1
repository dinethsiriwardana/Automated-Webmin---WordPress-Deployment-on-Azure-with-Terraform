# WordPress VM Test Script for Windows (PowerShell)
param(
    [Parameter(Mandatory=$true)]
    [string]$VM_IP
)

Write-Host "=== WordPress VM Test Script ==="
Write-Host "Testing all components of the WordPress deployment"
Write-Host ""

# Test 1: SSH Access
Write-Host "1. Testing SSH access..."
try {
    $sshResult = ssh -i $HOME/.ssh/id_rsa -o StrictHostKeyChecking=no -o ConnectTimeout=10 azureuser@$VM_IP "echo 'SSH OK'" 2>$null
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✅ SSH access: PASSED"
    } else {
        Write-Host "❌ SSH access: FAILED"
    }
} catch {
    Write-Host "❌ SSH access: FAILED"
}

# Test 2: Apache Service
Write-Host "2. Testing Apache service..."
try {
    $response = Invoke-WebRequest -Uri "http://$VM_IP" -TimeoutSec 10 -ErrorAction Stop
    Write-Host "✅ Apache service: PASSED"
} catch {
    Write-Host "❌ Apache service: FAILED"
}

# Test 3: WordPress Installation
Write-Host "3. Testing WordPress installation..."
try {
    $response = Invoke-WebRequest -Uri "http://$VM_IP" -TimeoutSec 10 -ErrorAction Stop
    if ($response.Content -match "wordpress") {
        Write-Host "✅ WordPress files: PRESENT"
    } else {
        Write-Host "❌ WordPress files: MISSING"
    }
} catch {
    Write-Host "❌ WordPress files: MISSING"
}

# Test 4: WordPress Redirect
Write-Host "4. Testing WordPress redirect to install page..."
try {
    $response = Invoke-WebRequest -Uri "http://$VM_IP" -MaximumRedirection 0 -TimeoutSec 10 -ErrorAction Stop
    if ($response.Headers.Location -match "wp-admin/install.php") {
        Write-Host "✅ WordPress redirect: PASSED"
    } else {
        Write-Host "❌ WordPress redirect: FAILED"
    }
} catch {
    Write-Host "❌ WordPress redirect: FAILED"
}

# Test 5: MySQL Service
Write-Host "5. Testing MySQL service..."
try {
    $mysqlStatus = ssh -i $HOME/.ssh/id_rsa -o StrictHostKeyChecking=no -o ConnectTimeout=10 azureuser@$VM_IP "sudo systemctl is-active mysql" 2>$null
    if ($mysqlStatus -eq "active") {
        Write-Host "✅ MySQL service: RUNNING"
    } else {
        Write-Host "❌ MySQL service: NOT RUNNING"
    }
} catch {
    Write-Host "❌ MySQL service: NOT RUNNING"
}

# Test 6: WordPress Database
Write-Host "6. Testing WordPress database..."
try {
    $dbOutput = ssh -i $HOME/.ssh/id_rsa -o StrictHostKeyChecking=no -o ConnectTimeout=10 azureuser@$VM_IP "sudo mysql --defaults-file=/etc/mysql/debian.cnf -e 'SHOW DATABASES;' 2>/dev/null" 2>$null
    if ($dbOutput -match "wordpress") {
        Write-Host "✅ WordPress database: EXISTS"
    } else {
        Write-Host "❌ WordPress database: MISSING"
    }
} catch {
    Write-Host "❌ WordPress database: MISSING"
}

# Test 7: Webmin (optional)
Write-Host "7. Testing Webmin..."
try {
    $webminStatus = ssh -i $HOME/.ssh/id_rsa -o StrictHostKeyChecking=no -o ConnectTimeout=10 azureuser@$VM_IP "sudo systemctl is-active webmin 2>/dev/null" 2>$null
    if ($webminStatus -eq "active") {
        Write-Host "✅ Webmin service: RUNNING"
    } else {
        Write-Host "⚠️  Webmin service: NOT INSTALLED (optional)"
    }
} catch {
    Write-Host "⚠️  Webmin service: NOT INSTALLED (optional)"
}

# Test 8: PHP
Write-Host "8. Testing PHP..."
try {
    $phpVersion = ssh -i $HOME/.ssh/id_rsa -o StrictHostKeyChecking=no -o ConnectTimeout=10 azureuser@$VM_IP "php --version 2>/dev/null | head -1" 2>$null
    if ($phpVersion) {
        Write-Host "✅ PHP: INSTALLED ($phpVersion)"
    } else {
        Write-Host "❌ PHP: NOT INSTALLED"
    }
} catch {
    Write-Host "❌ PHP: NOT INSTALLED"
}

Write-Host ""
Write-Host "=== Test Summary ==="
Write-Host "VM IP: $VM_IP"
Write-Host "Test completed at: $(Get-Date)"
Write-Host ""
Write-Host "If all tests pass, the WordPress VM is ready for use!"
Write-Host "Access WordPress at: http://$VM_IP"
Write-Host "Complete installation at: http://$VM_IP/wp-admin/install.php"
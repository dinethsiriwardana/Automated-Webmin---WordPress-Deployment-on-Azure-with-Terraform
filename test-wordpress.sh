#!/bin/bash
echo "=== WordPress VM Test Script ==="
echo "Testing all components of the WordPress deployment"
echo

# Test 1: SSH Access
echo "1. Testing SSH access..."
if ssh -i ~/.ssh/id_rsa -o StrictHostKeyChecking=no -o ConnectTimeout=10 azureuser@$VM_IP "echo 'SSH OK'" 2>/dev/null; then
    echo "✅ SSH access: PASSED"
else
    echo "❌ SSH access: FAILED"
fi

# Test 2: Apache Service
echo "2. Testing Apache service..."
if curl -s --connect-timeout 10 http://$VM_IP > /dev/null 2>&1; then
    echo "✅ Apache service: PASSED"
else
    echo "❌ Apache service: FAILED"
fi

# Test 3: WordPress Installation
echo "3. Testing WordPress installation..."
if curl -s --connect-timeout 10 http://$VM_IP | grep -i wordpress > /dev/null 2>&1; then
    echo "✅ WordPress files: PRESENT"
else
    echo "❌ WordPress files: MISSING"
fi

# Test 4: WordPress Redirect
echo "4. Testing WordPress redirect to install page..."
if curl -I --connect-timeout 10 http://$VM_IP 2>/dev/null | grep -i "wp-admin/install.php" > /dev/null 2>&1; then
    echo "✅ WordPress redirect: PASSED"
else
    echo "❌ WordPress redirect: FAILED"
fi

# Test 5: MySQL Service
echo "5. Testing MySQL service..."
MYSQL_STATUS=$(ssh -i ~/.ssh/id_rsa -o StrictHostKeyChecking=no -o ConnectTimeout=10 azureuser@$VM_IP "sudo systemctl is-active mysql" 2>/dev/null)
if [ "$MYSQL_STATUS" = "active" ]; then
    echo "✅ MySQL service: RUNNING"
else
    echo "❌ MySQL service: NOT RUNNING"
fi

# Test 6: WordPress Database
echo "6. Testing WordPress database..."
DB_EXISTS=$(ssh -i ~/.ssh/id_rsa -o StrictHostKeyChecking=no -o ConnectTimeout=10 azureuser@$VM_IP "sudo mysql --defaults-file=/etc/mysql/debian.cnf -e 'SHOW DATABASES;' 2>/dev/null | grep wordpress" 2>/dev/null)
if [ -n "$DB_EXISTS" ]; then
    echo "✅ WordPress database: EXISTS"
else
    echo "❌ WordPress database: MISSING"
fi

# Test 7: Webmin (optional)
echo "7. Testing Webmin..."
WEBMIN_STATUS=$(ssh -i ~/.ssh/id_rsa -o StrictHostKeyChecking=no -o ConnectTimeout=10 azureuser@$VM_IP "sudo systemctl is-active webmin 2>/dev/null" 2>/dev/null)
if [ "$WEBMIN_STATUS" = "active" ]; then
    echo "✅ Webmin service: RUNNING"
else
    echo "⚠️  Webmin service: NOT INSTALLED (optional)"
fi

# Test 8: PHP
echo "8. Testing PHP..."
PHP_VERSION=$(ssh -i ~/.ssh/id_rsa -o StrictHostKeyChecking=no -o ConnectTimeout=10 azureuser@$VM_IP "php --version | head -1" 2>/dev/null)
if [ -n "$PHP_VERSION" ]; then
    echo "✅ PHP: INSTALLED ($PHP_VERSION)"
else
    echo "❌ PHP: NOT INSTALLED"
fi

echo
echo "=== Test Summary ==="
echo "VM IP: $VM_IP"
echo "Test completed at: $(date)"
echo
echo "If all tests pass, the WordPress VM is ready for use!"
echo "Access WordPress at: http://$VM_IP"
echo "Complete installation at: http://$VM_IP/wp-admin/install.php"
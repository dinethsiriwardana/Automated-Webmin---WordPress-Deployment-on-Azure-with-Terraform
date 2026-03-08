#!/bin/bash

echo "=========================================="
echo "WordPress VM Deployment & Test Script"
echo "=========================================="
echo

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

# Check if we're in the terraform directory
if [ ! -f "main.tf" ] || [ ! -f "cloud-init.sh" ]; then
    print_error "Please run this script from the terraform directory containing main.tf and cloud-init.sh"
    exit 1
fi

print_status "Starting WordPress VM deployment and testing process..."

# Step 1: Destroy existing infrastructure
print_status "Step 1: Destroying existing infrastructure..."
if terraform destroy -auto-approve > /dev/null 2>&1; then
    print_success "Existing infrastructure destroyed successfully"
else
    print_warning "No existing infrastructure to destroy or destroy failed"
fi

# Step 2: Apply new infrastructure
print_status "Step 2: Creating new infrastructure..."
if terraform apply -auto-approve > /dev/null 2>&1; then
    print_success "New infrastructure created successfully"
else
    print_error "Failed to create infrastructure"
    exit 1
fi

# Step 3: Get the new public IP
print_status "Step 3: Getting public IP address..."
VM_IP=$(az network public-ip show -g wordpress-rg -n wordpress-public-ip --query ipAddress -o tsv 2>/dev/null)

if [ -z "$VM_IP" ]; then
    print_error "Failed to get public IP address"
    exit 1
fi

print_success "VM Public IP: $VM_IP"

# Step 4: Wait for cloud-init to complete
print_status "Step 4: Waiting for cloud-init to complete (this may take 5-10 minutes)..."
sleep 300

# Function to test SSH access
test_ssh() {
    if ssh -i ~/.ssh/id_rsa -o StrictHostKeyChecking=no -o ConnectTimeout=10 azureuser@$VM_IP "echo 'SSH OK'" > /dev/null 2>&1; then
        return 0
    else
        return 1
    fi
}

# Function to test service
test_service() {
    local service=$1
    local description=$2
    local command=$3

    echo -n "Testing $description... "
    if ssh -i ~/.ssh/id_rsa -o StrictHostKeyChecking=no -o ConnectTimeout=10 azureuser@$VM_IP "$command" > /dev/null 2>&1; then
        echo -e "${GREEN}PASSED${NC}"
        return 0
    else
        echo -e "${RED}FAILED${NC}"
        return 1
    fi
}

# Step 5: Run comprehensive tests
print_status "Step 5: Running comprehensive tests..."

echo
echo "=========================================="
echo "TEST RESULTS"
echo "=========================================="

# Test 1: SSH Access
echo -n "1. SSH Access: "
if test_ssh; then
    echo -e "${GREEN}PASSED${NC}"
    SSH_OK=true
else
    echo -e "${RED}FAILED${NC}"
    SSH_OK=false
fi

# Test 2: Apache Service
echo -n "2. Apache Service: "
if curl -s --connect-timeout 10 http://$VM_IP > /dev/null 2>&1; then
    echo -e "${GREEN}PASSED${NC}"
    APACHE_OK=true
else
    echo -e "${RED}FAILED${NC}"
    APACHE_OK=false
fi

# Test 3: WordPress Installation
echo -n "3. WordPress Redirect: "
if curl -I --connect-timeout 10 http://$VM_IP 2>/dev/null | grep -i "wp-admin/install.php" > /dev/null 2>&1; then
    echo -e "${GREEN}PASSED${NC}"
    WORDPRESS_OK=true
else
    echo -e "${RED}FAILED${NC}"
    WORDPRESS_OK=false
fi

# Test 4: MySQL Service
echo -n "4. MySQL Service: "
MYSQL_STATUS=$(ssh -i ~/.ssh/id_rsa -o StrictHostKeyChecking=no -o ConnectTimeout=10 azureuser@$VM_IP "sudo systemctl is-active mysql" 2>/dev/null)
if [ "$MYSQL_STATUS" = "active" ]; then
    echo -e "${GREEN}PASSED${NC}"
    MYSQL_OK=true
else
    echo -e "${RED}FAILED${NC}"
    MYSQL_OK=false
fi

# Test 5: WordPress Database
echo -n "5. WordPress Database: "
DB_EXISTS=$(ssh -i ~/.ssh/id_rsa -o StrictHostKeyChecking=no -o ConnectTimeout=10 azureuser@$VM_IP "sudo mysql --defaults-file=/etc/mysql/debian.cnf -e 'SHOW DATABASES;' 2>/dev/null | grep wordpress" 2>/dev/null)
if [ -n "$DB_EXISTS" ]; then
    echo -e "${GREEN}PASSED${NC}"
    DATABASE_OK=true
else
    echo -e "${RED}FAILED${NC}"
    DATABASE_OK=false
fi

# Test 6: Webmin Service
echo -n "6. Webmin Service: "
WEBMIN_STATUS=$(ssh -i ~/.ssh/id_rsa -o StrictHostKeyChecking=no -o ConnectTimeout=10 azureuser@$VM_IP "sudo systemctl is-active webmin 2>/dev/null" 2>/dev/null)
if [ "$WEBMIN_STATUS" = "active" ]; then
    echo -e "${GREEN}PASSED${NC}"
    WEBMIN_OK=true
else
    echo -e "${YELLOW}NOT INSTALLED${NC}"
    WEBMIN_OK=false
fi

# Test 7: PHP
echo -n "7. PHP Installation: "
PHP_VERSION=$(ssh -i ~/.ssh/id_rsa -o StrictHostKeyChecking=no -o ConnectTimeout=10 azureuser@$VM_IP "php --version | head -1" 2>/dev/null)
if [ -n "$PHP_VERSION" ]; then
    echo -e "${GREEN}PASSED${NC}"
    PHP_OK=true
else
    echo -e "${RED}FAILED${NC}"
    PHP_OK=false
fi

echo
echo "=========================================="
echo "DEPLOYMENT SUMMARY"
echo "=========================================="

echo "VM Public IP: $VM_IP"
echo "Deployment completed at: $(date)"
echo

# Check overall status
if [ "$SSH_OK" = true ] && [ "$APACHE_OK" = true ] && [ "$WORDPRESS_OK" = true ] && [ "$MYSQL_OK" = true ] && [ "$DATABASE_OK" = true ] && [ "$PHP_OK" = true ]; then
    print_success "🎉 DEPLOYMENT SUCCESSFUL! All core components are working."
    echo
    echo "ACCESS INFORMATION:"
    echo "==================="
    echo "WordPress Site:    http://$VM_IP"
    echo "WordPress Setup:   http://$VM_IP/wp-admin/install.php"
    echo "Webmin (if installed): https://$VM_IP:10000"
    echo "SSH Access:        ssh -i ~/.ssh/id_rsa azureuser@$VM_IP"
    echo "Webmin Login:      azureuser / WordPress2024!"
    echo
    echo "Next Steps:"
    echo "1. Visit http://$VM_IP to complete WordPress installation"
    echo "2. Use Webmin at https://$VM_IP:10000 for server management"
else
    print_error "❌ DEPLOYMENT ISSUES DETECTED"
    echo
    echo "Some components failed. Check the test results above."
    echo "You may need to:"
    echo "1. Wait longer for cloud-init to complete"
    echo "2. Check cloud-init logs: ssh -i ~/.ssh/id_rsa azureuser@$VM_IP 'sudo tail -50 /var/log/cloud-init-output.log'"
    echo "3. Manually complete setup if needed"
fi

echo
echo "=========================================="
echo "Script completed at: $(date)"
echo "=========================================="
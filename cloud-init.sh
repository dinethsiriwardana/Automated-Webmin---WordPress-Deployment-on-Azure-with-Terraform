#!/bin/bash

# Wait for cloud-init apt lock to be released before proceeding
while fuser /var/lib/dpkg/lock-frontend >/dev/null 2>&1; do
    sleep 5
done

export DEBIAN_FRONTEND=noninteractive

# Update and upgrade system
apt-get update -y
apt-get upgrade -y

# Install Apache, MySQL, PHP in one pass to reduce lock conflicts
apt-get install -y apache2 mysql-server \
    php libapache2-mod-php php-mysql \
    php-curl php-gd php-mbstring php-xml php-xmlrpc php-soap php-intl php-zip

# Enable and start services
systemctl enable apache2
systemctl enable mysql
systemctl start mysql

# Wait for MySQL to be ready (longer wait)
for i in $(seq 1 60); do
    if mysqladmin ping --defaults-file=/etc/mysql/debian.cnf --silent 2>/dev/null; then
        break
    fi
    sleep 2
done

# Configure MySQL root password and create WordPress database using debian-sys-maint
if mysql --defaults-file=/etc/mysql/debian.cnf <<EOF
ALTER USER 'root'@'localhost' IDENTIFIED WITH mysql_native_password BY 'password';
FLUSH PRIVILEGES;
CREATE DATABASE IF NOT EXISTS wordpress;
EOF
then
    echo "MySQL configuration successful"
else
    echo "MySQL configuration failed, continuing anyway"
fi

# Install Webmin using official setup script
cd /tmp
if curl -o webmin-setup-repo.sh https://raw.githubusercontent.com/webmin/webmin/master/webmin-setup-repo.sh && sudo sh -c 'echo "y" | sh webmin-setup-repo.sh' && sudo apt-get install -y webmin --install-recommends; then
    echo "Webmin installed successfully"
else
    echo "Webmin installation failed, continuing without Webmin"
fi

# Download and install WordPress
cd /var/www/html
wget -q https://wordpress.org/latest.tar.gz
tar -xzf latest.tar.gz
mv wordpress/* .
rm -rf wordpress latest.tar.gz

# Remove default Apache index.html so WordPress index.php is served
rm -f index.html

# Set permissions
chown -R www-data:www-data /var/www/html
chmod -R 755 /var/www/html

# Enable Apache rewrite module
a2enmod rewrite

# Create wp-config.php
cp wp-config-sample.php wp-config.php
sed -i "s/database_name_here/wordpress/" wp-config.php
sed -i "s/username_here/root/" wp-config.php
sed -i "s/password_here/password/" wp-config.php

# Generate and append security salts
curl -s https://api.wordpress.org/secret-key/1.1/salt/ >> wp-config.php

# Restart Apache to apply all changes
systemctl restart apache2

# Set password for azureuser (required for Webmin login)
echo 'azureuser:${admin_password}' | chpasswd
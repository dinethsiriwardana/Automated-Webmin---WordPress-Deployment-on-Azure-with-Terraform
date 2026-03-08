# WordPress VM on Azure with Terraform

This Terraform configuration creates a simple Azure VM that runs a WordPress website.

## Prerequisites

- Azure CLI installed and authenticated (`az login`)
- SSH key pair (default: `~/.ssh/id_rsa.pub`)
- Terraform installed

## Usage

1. Clone or copy these files to your workspace.

2. Update `terraform.tfvars` with your desired values.

3. Initialize Terraform:
   ```
   terraform init
   ```

4. Plan the deployment:
   ```
   terraform plan
   ```

5. Apply the configuration:
   ```
   terraform apply
   ```

6. After deployment, get the public IP from the outputs:
   ```
   terraform output public_ip_address
   ```
   Or check with: `az network public-ip show -g wordpress-rg -n wordpress-public-ip --query ipAddress -o tsv`

7. Access the VM:
   - **SSH to VM:** `ssh -i ~/.ssh/id_rsa azureuser@172.173.243.253`
   - **WordPress Site:** http://172.173.243.253 (ready for installation)
   - **Webmin (Server Management):** https://172.173.243.253:10000  
     Login: `azureuser` / `WordPress2024!`

8. Complete the WordPress installation through the web interface.

## Notes

- The VM uses Ubuntu 18.04 LTS.
- MySQL root password is set to 'password' (change this in production).
- SSH access is allowed from anywhere (restrict in production).
- Webmin is installed for easy server management at https://your-ip:10000
- This is for demonstration purposes; secure your deployment for production use.

## Basic CLI Commands

### Terraform Commands
- Initialize: `terraform init`
- Plan changes: `terraform plan`
- Apply changes: `terraform apply`
- Show outputs: `terraform output`
- Destroy resources: `terraform destroy`

### Azure CLI Commands
- Login: `az login`
- List VMs: `az vm list -g wordpress-rg -o table`
- Get VM status: `az vm show -d -g wordpress-rg -n wordpress-vm`
- Get public IP: `az network public-ip show -g wordpress-rg -n wordpress-public-ip --query ipAddress -o tsv`

### SSH Commands
- Connect to VM: `ssh -i ~/.ssh/id_rsa azureuser@20.121.34.233`
- Copy files to VM: `scp -i ~/.ssh/id_rsa file.txt azureuser@20.121.34.233:~`

### VM Management (run inside VM)
- Check services: `sudo systemctl status apache2 mysql webmin`
- View WordPress logs: `sudo tail -f /var/log/apache2/error.log`
- Restart services: `sudo systemctl restart apache2`
- Update system: `sudo apt update && sudo apt upgrade`

## Troubleshooting

### Webmin Login Issues
If you get "Login failed" error:
1. SSH to VM: `ssh -i ~/.ssh/id_rsa azureuser@<public_ip>`
2. Set password: `sudo passwd azureuser`
3. Enter a password when prompted
4. Try logging into Webmin again

### WordPress Not Loading
If WordPress shows Apache default page:
1. SSH to VM
2. Run: `sudo rm /var/www/html/index.html`
3. Refresh browser

### Services Not Starting
Check service status:
```bash
sudo systemctl status apache2
sudo systemctl status mysql
sudo systemctl status webmin
```

Restart if needed:
```bash
sudo systemctl restart apache2
sudo systemctl restart mysql
sudo systemctl restart webmin
```
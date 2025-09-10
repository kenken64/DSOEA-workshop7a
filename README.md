# Workshop 7a: Deploy Code-Server on DigitalOcean

This project automates the deployment of [code-server](https://github.com/coder/code-server) on a DigitalOcean droplet using Terraform for infrastructure provisioning and Ansible for configuration management.

## Overview

The setup includes:
- **Terraform**: Provisions a DigitalOcean droplet with Ubuntu 22.04.
- **Ansible**: Installs and configures code-server and Nginx on the droplet.
- **Nginx**: Acts as a reverse proxy to serve code-server over HTTP.
- **Domain**: Uses nip.io for a wildcard domain based on the droplet's IP address.

## Files Description

### Terraform Files
- `provider.tf`: Defines required providers (DigitalOcean and local).
- `resources.tf`: Creates the droplet, SSH key data, and generates Ansible inventory.
- `variables.tf`: Input variables for DigitalOcean token, region, image, size, SSH key, etc.

### Ansible Files
- `playbook.yaml`: Ansible playbook to install code-server and Nginx.
  - Downloads and extracts code-server v4.9.1.
  - Sets up systemd service for code-server.
  - Configures Nginx as reverse proxy on port 80.
- `inventory.yaml.tftpl`: Template for Ansible inventory, populated by Terraform.

### Templates
- `code-server.service.j2`: Jinja2 template for systemd service file.
- `code-server.conf.j2`: Jinja2 template for Nginx configuration.

### Deployment Script
- `deploy.sh`: Bash script to run Terraform init, plan, apply, and then Ansible playbook.

## Detailed Logic Explanations

### deploy.sh
This script automates the deployment process with validation and error handling:
- Validates that the DO_PAT environment variable is set and not the placeholder value; exits if invalid.
- Initializes Terraform to download providers and checks for success before proceeding.
- Runs `terraform plan` with variables for DO token, SSH private key path, and code-server password to preview changes; exits on failure.
- Applies the Terraform configuration automatically if plan succeeds; exits on failure.
- Downloads the latest playbook.yaml from the GitHub repository.
- Executes the Ansible playbook using the generated inventory; exits on failure.

### playbook.yaml
The playbook consists of two plays targeting all hosts:

**Play 1: Install Code-Server**
- Waits for apt lock to avoid conflicts during package management.
- Updates and upgrades the OS packages.
- Creates necessary directories for code-server.
- Checks if code-server is already downloaded; if not, downloads and extracts the archive.
- Creates symbolic links for the code-server directory and binary.
- Generates the systemd service file from the template.
- Enables and starts the code-server service.

**Play 2: Install Nginx**
- Installs Nginx.
- Generates the Nginx configuration from the template.
- Links the config to sites-enabled (replacing default).
- Restarts Nginx to apply changes.

### inventory.yaml.tftpl
This is a Jinja2 template for Ansible's inventory file:
- Defines global variables for SSH connection (user: root, private key path).
- Specifies the host 'codeserver' with variables for IP, domain, and password, which are populated by Terraform.

### code-server.conf.j2
Nginx configuration template:
- Listens on port 80 for the specified domain and IP.
- Proxies all requests to code-server on localhost:8080.
- Includes headers for WebSocket upgrades, necessary for code-server's web interface.

### code-server.service.j2
Systemd service template:
- Defines the service unit with description and dependency on Nginx.
- Sets environment variable for password authentication.
- Specifies the exec command to start code-server bound to 127.0.0.1:8080, with user data directory and auth method.
- Configures restart policy and install target.

### provider.tf
Terraform configuration:
- Specifies required providers: DigitalOcean (v2.26.0) and local (v2.4.0).
- Configures the DigitalOcean provider with the token variable.

### resources.tf
Terraform resources:
- Retrieves SSH key data from DigitalOcean by name.
- Creates a droplet resource with specified image, region, size, and SSH keys.
- Generates local files: one for root@IP (likely for SSH convenience), and the Ansible inventory from the template using droplet IP, SSH key, nip.io domain, and password.
- Outputs the droplet's IPv4 address.

### variables.tf
Defines input variables:
- `do_token`: Sensitive string for DO API token.
- `do_region`: String with default 'sgp1'.
- `do_image`: String with default 'ubuntu-22-04-x64'.
- `do_size`: String with default 's-1vcpu-1gb'.
- `do_ssh_key`: String with default 'www-1'.
- `ssh_private_key`: String for private key path.
- `codeserver_password`: String for code-server password.

## Prerequisites

- DigitalOcean account with API token.
- SSH key pair (public key added to DigitalOcean).
- Ansible and Terraform installed locally.

## Usage

1. Clone this repository.
2. Set your DigitalOcean Personal Access Token (PAT) in `deploy.sh`:
   ```bash
   export DO_PAT=<your_DO_PAT>
   ```
3. Ensure your SSH private key is at `/root/.ssh/id_rsa` or update the path in `deploy.sh`.
4. Run the deployment script:
   ```bash
   ./deploy.sh
   ```
5. Access code-server at `http://code-server-<droplet_ip>.nip.io` using the password set in `deploy.sh` (default: `password123456`).

## Security Notes

- Change the default password in `deploy.sh`.
- Consider using HTTPS with a proper domain and SSL certificate.
- The setup uses password authentication for code-server; consider enabling other auth methods.

## Outputs

- Terraform outputs the droplet's IP address.
- Ansible inventory is generated as `inventory.yaml`.

## Cleanup

To destroy the infrastructure:
```bash
terraform destroy -var "do_token=${DO_PAT}"
```

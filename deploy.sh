#!/bin/bash

# Validate DO_PAT is set
if [ -z "$DO_PAT" ] || [ "$DO_PAT" = "<your DO PAT>" ]; then
    echo "Error: DO_PAT is not set or is still the placeholder. Please set your DigitalOcean Personal Access Token."
    echo "Example: export DO_PAT=your_actual_token_here"
    exit 1
fi

# Terraform init
echo "Initializing Terraform..."
if terraform init; then
    echo "Terraform init successful."
else
    echo "Error: Terraform init failed."
    exit 1
fi

# Terraform plan
echo "Planning Terraform deployment..."
if terraform plan -var "do_token=${DO_PAT}" -var "ssh_private_key=/root/.ssh/id_rsa" -var "codeserver_password=password123456"; then
    echo "Terraform plan successful."
else
    echo "Error: Terraform plan failed."
    exit 1
fi

# Terraform apply
echo "Applying Terraform configuration..."
if terraform apply -auto-approve -var "do_token=${DO_PAT}" -var "ssh_private_key=/root/.ssh/id_rsa" -var "codeserver_password=password123456"; then
    echo "Terraform apply successful."
else
    echo "Error: Terraform apply failed."
    exit 1
fi

# Download the playbook from the repository
echo "Downloading playbook.yaml..."
wget https://raw.githubusercontent.com/kenken64/aipc-jun2023/main/workshop02/playbook.yaml

# Run Ansible playbook
echo "Running Ansible playbook..."
if ansible-playbook playbook.yaml -i inventory.yaml; then
    echo "Ansible playbook executed successfully."
else
    echo "Error: Ansible playbook failed."
    exit 1
fi

echo "Deployment completed successfully!"
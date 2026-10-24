# Tech Challenge 3: Terraform + Ansible on AWS

Terraform provisions the AWS infrastructure. Ansible configures the server and deploys a "Hello, World!" page with Nginx.

**Live site:** http://<PUBLIC_IP> (from `terraform output website_url`)

---

## What Gets Built

| Requirement | Tool | Resource |
|---|---|---|
| EC2 instance | Terraform | `aws_instance.web` (Amazon Linux 2023, t3.micro) |
| S3 bucket | Terraform | `aws_s3_bucket.site` (private) |
| IAM role | Terraform | `aws_iam_role.ec2` + instance profile, S3 access to this bucket only |
| Security group | Terraform | `aws_security_group.web` (HTTP from anywhere, SSH from my IP) |
| Web server | Ansible | Nginx installed, started, enabled on boot |
| Web page | Ansible | `index.html` showing "Hello, World!" |

```
You (laptop) --terraform apply--> AWS: Security Group, IAM Role, S3 Bucket, EC2
            --ansible-playbook--> EC2 over SSH: install Nginx, deploy page
Browser ----------HTTP :80------> EC2: "Hello, World!"
```

---

## Repository Structure

```
.
├── README.md
├── docs/
│   ├── TROUBLESHOOTING.md        # Issues hit during the build, with fixes
│   └── screenshots/              # One screenshot per step
├── terraform/
│   ├── providers.tf              # Terraform version, AWS provider, region
│   ├── variables.tf              # Inputs (region, instance type, my IP, key paths)
│   ├── security.tf               # Security group
│   ├── iam.tf                    # IAM role, S3 policy, instance profile
│   ├── s3.tf                     # S3 bucket
│   ├── ec2.tf                    # AMI lookup, key pair, EC2 instance
│   ├── inventory.tf              # Writes the Ansible inventory file
│   ├── outputs.tf                # Website URL, IP, bucket name, SSH command
│   ├── terraform.tfvars.example
│   └── templates/inventory.tftpl
└── ansible/
    ├── ansible.cfg               # Ansible settings
    ├── site.yml                  # Main playbook
    ├── inventory/                # hosts.ini is created by Terraform
    └── roles/nginx/
        ├── defaults/main.yml     # Variables (web root, page message)
        ├── tasks/main.yml        # Install, deploy page, start service
        └── templates/index.html.j2
```

---

## 1. Environment Setup

**Requirements:** AWS account, Terraform 1.5+, AWS CLI v2, Ansible, an SSH key. Built and run on macOS. (Windows users: use WSL2 Ubuntu and keep the repo in `~/`.)

**Install (macOS with Homebrew):**

```bash
brew tap hashicorp/tap
brew install hashicorp/tap/terraform awscli ansible
```

**Configure AWS and create an SSH key:**

```bash
aws configure                 # access key, secret key, region us-east-2
aws sts get-caller-identity   # confirms credentials work

ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519   # skip if you already have one
```

**Clone and set your IP:**

```bash
git clone https://github.com/JavonEggert-900/terraform-ansible-aws-webserver.git
cd terraform-ansible-aws-webserver
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
curl -s https://checkip.amazonaws.com   # put this IP + /32 in terraform.tfvars
```

![Tool versions](docs/screenshots/01-tool-versions.png)

---

## 2. Deploy the Infrastructure (Terraform)

```bash
cd terraform
terraform init       # download the AWS, random and local providers
terraform validate   # check the code for errors
terraform plan       # preview: 10 resources to add
terraform apply      # type "yes" to create them
```

![terraform init](docs/screenshots/02-terraform-init.png)

![terraform plan](docs/screenshots/03-terraform-plan.png)

Outputs after apply:

```
website_url    = "http://3.141.59.26"
public_ip      = "3.141.59.26"
s3_bucket_name = "tc3-hello-world-1a2b3c4d"
ssh_command    = "ssh -i ~/.ssh/id_ed25519 ec2-user@3.141.59.26"
```

Terraform also creates `ansible/inventory/hosts.ini` with the server's IP.

![terraform apply](docs/screenshots/04-terraform-apply.png)

---

## 3. Configure the Server (Ansible)

Wait about a minute after apply so the server finishes booting, then:

```bash
cd ../ansible
ansible webservers -m ping   # should return "pong"
ansible-playbook site.yml    # install Nginx and deploy the page
```

![ansible ping](docs/screenshots/05-ansible-ping.png)

![ansible playbook](docs/screenshots/06-ansible-playbook.png)

Run the playbook a second time. It reports `changed=0` because the server is already configured (idempotency).

![ansible second run](docs/screenshots/07-ansible-idempotent.png)

---

## 4. Verify

```bash
curl http://<PUBLIC_IP>      # returns the HTML with "Hello, World!"
```

Or open the `website_url` in a browser.

![Hello World in the browser](docs/screenshots/08-browser-hello-world.png)

![Resources in the AWS console](docs/screenshots/09-aws-console.png)

---

## 5. Tear Down

After the challenge is graded:

```bash
cd terraform
terraform destroy   # type "yes"
```

Then check the AWS console (EC2, S3, IAM) to confirm everything is gone.

![terraform destroy](docs/screenshots/10-terraform-destroy.png)

---

## Terraform Code Explained

- **`providers.tf`**: Sets the Terraform version and the AWS provider (the plugin that talks to AWS). `default_tags` labels every resource with the project name.
- **`variables.tf`**: Inputs you can change without editing code. `my_ip_cidr` has no default, so you must set it in `terraform.tfvars`.
- **`security.tf`**: Looks up the default VPC and creates a security group (a firewall). Port 80 is open to everyone for the website. Port 22 (SSH) is open only to my IP so Ansible can connect.
- **`iam.tf`**:
  - `aws_iam_role`: a role that only the EC2 service can use (the trust policy).
  - `aws_iam_role_policy`: lets the role list the bucket and read/write its objects, nothing else (least privilege).
  - `aws_iam_instance_profile`: the wrapper that attaches the role to the EC2 instance, so the server gets temporary AWS credentials without storing access keys.
- **`s3.tf`**: Creates the bucket with a random suffix (bucket names must be globally unique) and blocks all public access.
- **`ec2.tf`**:
  - `data "aws_ami"` finds the latest Amazon Linux 2023 image, so no AMI ID is hardcoded.
  - `aws_key_pair` uploads my SSH public key.
  - `aws_instance` creates the server with the security group, key pair, IAM instance profile, and a public IP.
- **`inventory.tf`**: Uses a template to write `ansible/inventory/hosts.ini` with the server's IP and SSH key path. This is the handoff from Terraform to Ansible.
- **`outputs.tf`**: Prints the website URL, IP, bucket name, and SSH command after apply.

## Ansible Code Explained

- **`ansible.cfg`**: Points Ansible to the inventory and roles folder. `host_key_checking = False` skips the SSH fingerprint prompt for the new server.
- **`inventory/hosts.ini`**: Generated by Terraform. Lists the server under the `webservers` group with the user (`ec2-user`) and SSH key.
- **`site.yml`**: The playbook. Targets `webservers`, uses `become: true` (sudo), and runs the `nginx` role.
- **`roles/nginx/defaults/main.yml`**: Variables for the web root folder and the page message.
- **`roles/nginx/tasks/main.yml`**:
  1. Install Nginx with `dnf` (Amazon Linux's package manager).
  2. Deploy `index.html` from the template.
  3. Start Nginx and enable it so it comes back after a reboot.
- **`roles/nginx/templates/index.html.j2`**: The page. `{{ nginx_page_message }}` is replaced with "Hello, World!".

Running the playbook a second time reports `changed=0`, because everything is already in the correct state (idempotency).

---

## Troubleshooting

Issues hit during this build are logged in [`docs/TROUBLESHOOTING.md`](docs/TROUBLESHOOTING.md).

| Problem | Fix |
|---|---|
| Ansible `UNREACHABLE` right after apply | Server is still booting. Wait a minute and retry. |
| Ansible `UNREACHABLE` later | Your IP changed. Update `terraform.tfvars` and run `terraform apply`. |
| Ansible ignores `ansible.cfg` | You are in `/mnt/c/...`. Move the repo to `~/` in WSL. |
| `no file exists` for the key path | Create the SSH key or fix the path in `terraform.tfvars`. |
| `no matching EC2 VPC found` | Run `aws ec2 create-default-vpc --region us-east-2`. |
| `Permissions 0644 for 'id_ed25519' are too open` | `chmod 600 ~/.ssh/id_ed25519` |
| Site won't load | Use `http://`, not `https://`. |

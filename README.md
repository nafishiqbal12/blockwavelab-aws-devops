# BlockWaveLab on AWS: Terraform + Docker + GitHub Actions

The [BlockWaveLab website](https://github.com/nafishiqbal12/website) used to live on Netlify. This repo moves it onto AWS infrastructure that I own end to end: the network is written in Terraform, the site ships as a Docker image, and every push to `main` builds and deploys it with no SSH and no AWS access keys stored anywhere.

**Status:** the Terraform, Docker image and pipeline are done and CI passes. I am now bringing the stack up in my own AWS account (ap-south-1) and logging what breaks in [docs](docs/). The live URL goes here once `terraform apply` is done.

## Architecture

```
 git push (main)
      │
      ▼
 GitHub Actions ──OIDC──▶ IAM role (only this repo, only main)
      │
      ├─ docker build ──▶ ECR  (blockwavelab-web:<commit sha>)
      │
      └─ ssm send-command ──▶ EC2 runs /opt/app/deploy.sh
                                  pull image → swap container → /healthz → rollback if it fails

 VPC 10.20.0.0/16 (ap-south-1)
 ├─ public  10.20.0.0/24, 10.20.1.0/24  ── IGW ── internet
 │    └─ EC2 t3.micro, Amazon Linux 2023, Docker
 │         SG: 80 from anywhere, 3000 (Grafana) from my IP only, no 22
 └─ private 10.20.10.0/24, 10.20.11.0/24 (no NAT yet, ready for a DB)
```

| Layer | What I used |
|---|---|
| IaC | Terraform, S3 remote state with native locking |
| Network | Custom VPC, 2 AZs, public/private subnets, route tables, security groups |
| Compute | EC2 (AL2023), IMDSv2 only, encrypted gp3 volume |
| Containers | Multi-stage Dockerfile, non-root nginx, ECR with scan on push |
| CI/CD | GitHub Actions, OIDC to AWS, SSM Run Command for deploys |
| Monitoring | Prometheus, node-exporter, Grafana (Docker Compose) |

## Decisions and why

- **No SSH at all.** Port 22 is closed. I get a shell with `aws ssm start-session`, and deploys go through SSM Run Command. Nothing to brute force and no `.pem` file to leak.
- **OIDC instead of access keys.** GitHub gets a short-lived token per run. The role trust policy only accepts `repo:nafishiqbal12/blockwavelab-aws-devops:ref:refs/heads/main`, so a fork or another branch can't deploy.
- **Least privilege for the deploy role.** It can push to one ECR repo and run `AWS-RunShellScript` on one instance. Nothing else.
- **No NAT gateway, no load balancer.** Both cost money every hour and one small site doesn't need them yet. The private subnets are already there, so adding RDS later doesn't mean redoing the network.
- **Images tagged with the commit SHA.** Any running version maps to one exact commit, and the deploy script can roll back to the last tag that passed its health check.
- **nginx gotcha I had to handle:** an `add_header` inside a `location` block drops all `add_header` lines from the `server` block, so the security headers are repeated per location (see `docker/nginx.conf`).

## Cost

Built to stay inside the AWS free tier for the first 12 months: one t3.micro, 20 GB gp3, ECR under 500 MB (lifecycle rule keeps 10 images). The public IPv4 address is billed at about $3.6/month. `terraform destroy` removes everything except the state bucket.

## Run it yourself

Needs: AWS CLI configured, Terraform >= 1.10, a GitHub repo with this code.

```bash
# 1. State bucket (once)
cd terraform/bootstrap
terraform init && terraform apply

# 2. Main stack
cd ..
cp backend.hcl.example backend.hcl            # put the bucket name in
cp terraform.tfvars.example terraform.tfvars  # put your IP in admin_cidr
terraform init -backend-config=backend.hcl
terraform plan
terraform apply
```

3. In GitHub → Settings → Secrets and variables → Actions → **Variables**, add:

| Variable | Value |
|---|---|
| `AWS_REGION` | `ap-south-1` |
| `AWS_ROLE_ARN` | `terraform output -raw github_deploy_role_arn` |
| `INSTANCE_ID` | `terraform output -raw instance_id` |
| `SITE_URL` | `terraform output -raw site_url` |

4. Run the **Deploy** workflow (Actions tab → Deploy → Run workflow).

### Monitoring

```bash
aws ssm start-session --target <instance-id>
sudo mkdir -p /opt/monitoring && cd /opt/monitoring
# copy monitoring/* here, then create .env with GRAFANA_ADMIN_PASSWORD=...
sudo docker compose up -d
```

Open `http://<public-dns>:3000`, then import dashboard **1860** (Node Exporter Full).

## Pipeline

| Workflow | When | What |
|---|---|---|
| `ci.yml` | every PR and push | `terraform fmt` + `validate`, hadolint, shellcheck, build the image and curl it |
| `deploy.yml` | push to `main` (docker/scripts changes) or manual | build, push to ECR, deploy over SSM, check the live URL |

## Problems I ran into

See [docs/troubleshooting.md](docs/troubleshooting.md).

## What I'd add next

- `terraform plan` posted as a PR comment (needs a separate read-only role)
- ALB + HTTPS with ACM and a real domain
- Move to ECS Fargate or k3s once there is more than one service
- Alertmanager → email when the instance is down or disk is over 80%

# AWS Serverless URL Shortener

A fully serverless URL shortener built on AWS and provisioned with Terraform.

## Architecture

- **CloudFront** — Global CDN, HTTPS enforcement
- **API Gateway** — HTTP API routing
- **Lambda (Python 3.12)** — Business logic, serves homepage and handles redirects
- **DynamoDB** — Stores short code → URL mappings
- **VPC** — Private network with public and private subnets
- **NAT Gateway** — Outbound-only internet access for Lambda
- **VPC Endpoint** — Private DynamoDB access, never touches the internet
- **Security Groups** — Zero inbound access to Lambda
- **IAM** — Least-privilege roles for every service
- **CloudWatch** — Logs and error rate alarms

## Prerequisites

- Terraform >= 1.0
- AWS CLI configured (`aws configure`)
- Linux / macOS

## Deploy

```bash
terraform init
terraform plan
terraform apply
```

## Tear down

```bash
terraform destroy
```

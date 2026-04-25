# AWS Step Functions Automated Incident Remediation Lab

This lab demonstrates how to build an automated, multi-step incident response workflow using AWS Step Functions, AWS Lambda, and Amazon EventBridge. It simulates a security response process triggered by a high-severity GuardDuty finding.

## Architecture Overview

The infrastructure provisions the following resources:
- **EventBridge Rule**: Monitors for incoming Amazon GuardDuty findings with a severity rating of 7 or higher.
- **AWS Step Functions State Machine (`IncidentResponseWorkflow`)**: Orchestrates the remediation steps sequentially.
- **AWS Lambda Functions**:
  1. `remediation-isolate-instance`: Isolates the compromised EC2 instance.
  2. `remediation-take-snapshot`: Takes a forensic snapshot of the instance.
  3. `remediation-notify-security`: Sends a notification to the security team.
- **IAM Roles and Policies**: Least-privilege roles ensuring Step Functions can invoke the Lambdas and Lambdas can log to CloudWatch.

## Deployment Instructions

1. **Start the Local Environment**
   Ensure your local emulator (LocalStack) is running using Docker Compose:
   ```bash
   docker-compose up -d
   
```

2. **Initialize Terraform**
   Initialize the Terraform working directory to download necessary providers:
   ```bash
   terraform init
   
```

3. **Apply the Configuration**
   Deploy the infrastructure:
   ```bash
   terraform apply
   
```

## Lab Objectives
- Understand how to orchestrate multiple serverless functions sequentially.
- Learn how to trigger automated workflows using EventBridge based on specific security events.
- Deploy an infrastructure-as-code solution for incident response using Terraform.

## Cleanup

To tear down the deployed resources, run:
```bash
terraform destroy
```
Then, stop the local Docker environment:
```bash
docker-compose down
```
---

💡 **Pro Tip: Using `aws` instead of `awslocal`**

If you prefer using the standard `aws` CLI without the `awslocal` wrapper or repeating the `--endpoint-url` flag, you can configure a dedicated profile in your AWS config files.

### 1. Configure your Profile
Add the following to your `~/.aws/config` file:
```ini
[profile localstack]
region = us-east-1
output = json
# This line redirects all commands for this profile to LocalStack
endpoint_url = http://localhost:4566
```

Add matching dummy credentials to your `~/.aws/credentials` file:
```ini
[localstack]
aws_access_key_id = test
aws_secret_access_key = test
```

### 2. Use it in your Terminal
You can now run commands in two ways:

**Option A: Pass the profile flag**
```bash
aws iam create-user --user-name DevUser --profile localstack
```

**Option B: Set an environment variable (Recommended)**
Set your profile once in your session, and all subsequent `aws` commands will automatically target LocalStack:
```bash
export AWS_PROFILE=localstack
aws iam create-user --user-name DevUser
```

### Why this works
- **Precedence**: The AWS CLI (v2) supports a global `endpoint_url` setting within a profile. When this is set, the CLI automatically redirects all API calls for that profile to your local container instead of the real AWS cloud.
- **Convenience**: This allows you to use the standard documentation commands exactly as written, which is helpful if you are copy-pasting examples from AWS labs or tutorials.

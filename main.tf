# AWS provider configuration for LocalStack
provider "aws" {
  region                      = "us-east-1"
  access_key                  = "test"
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  s3_use_path_style           = true

  endpoints {
    iam            = "http://localhost:4566"
    lambda         = "http://localhost:4566"
    stepfunctions  = "http://localhost:4566"
    events         = "http://localhost:4566"
    s3             = "http://s3.localhost.localstack.cloud:4566"
    sts            = "http://localhost:4566"
  }
}

# IAM Role: Identity for our remediation Lambda functions
resource "aws_iam_role" "lambda_role" {
  name = "incident-response-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "lambda.amazonaws.com" }
    }]
  })
}

# IAM Policy: Grants Lambdas permission to log to CloudWatch
resource "aws_iam_role_policy" "lambda_policy" {
  role = aws_iam_role.lambda_role.name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"]
      Effect   = "Allow"
      Resource = "*"
    }]
  })
}

# Lambda Archive: Packaging the remediation logic
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "remediation.py"
  output_path = "remediation.zip"
}

# Lambda Function: Isolate Instance
resource "aws_lambda_function" "isolate_instance" {
  filename      = "remediation.zip"
  function_name = "remediation-isolate-instance"
  role          = aws_iam_role.lambda_role.arn
  handler       = "remediation.isolate_handler"
  runtime       = "python3.9"
}

# Lambda Function: Take Snapshot
resource "aws_lambda_function" "take_snapshot" {
  filename      = "remediation.zip"
  function_name = "remediation-take-snapshot"
  role          = aws_iam_role.lambda_role.arn
  handler       = "remediation.snapshot_handler"
  runtime       = "python3.9"
}

# Lambda Function: Notify Security
resource "aws_lambda_function" "notify_security" {
  filename      = "remediation.zip"
  function_name = "remediation-notify-security"
  role          = aws_iam_role.lambda_role.arn
  handler       = "remediation.notify_handler"
  runtime       = "python3.9"
}

# IAM Role: Identity for the Step Functions State Machine
resource "aws_iam_role" "sfn_role" {
  name = "incident-response-sfn-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "states.amazonaws.com" }
    }]
  })
}

# IAM Policy: Grants Step Functions permission to invoke the remediation Lambdas
resource "aws_iam_role_policy" "sfn_policy" {
  role = aws_iam_role.sfn_role.name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action   = "lambda:InvokeFunction"
      Effect   = "Allow"
      Resource = [
        aws_lambda_function.isolate_instance.arn,
        aws_lambda_function.take_snapshot.arn,
        aws_lambda_function.notify_security.arn
      ]
    }]
  })
}

# Step Functions State Machine: The orchestrated remediation workflow
resource "aws_sfn_state_machine" "incident_response" {
  name     = "IncidentResponseWorkflow"
  role_arn = aws_iam_role.sfn_role.arn

  definition = <<EOD
{
  "Comment": "Multi-step automated incident response workflow",
  "StartAt": "IsolateInstance",
  "States": {
    "IsolateInstance": {
      "Type": "Task",
      "Resource": "${aws_lambda_function.isolate_instance.arn}",
      "Next": "TakeSnapshot"
    },
    "TakeSnapshot": {
      "Type": "Task",
      "Resource": "${aws_lambda_function.take_snapshot.arn}",
      "Next": "NotifySecurity"
    },
    "NotifySecurity": {
      "Type": "Task",
      "Resource": "${aws_lambda_function.notify_security.arn}",
      "End": true
    }
  }
}
EOD
}

# EventBridge Rule: Monitors for security findings (e.g., from GuardDuty)
resource "aws_cloudwatch_event_rule" "security_event" {
  name        = "security-incident-trigger"
  description = "Triggers remediation when a high-severity finding is detected"

  event_pattern = jsonencode({
    source      = ["aws.guardduty"]
    detail_type = ["GuardDuty Finding"]
    detail = {
      severity = [{ numeric = [">=", 7] }]
    }
  })
}

# Outputs: Key identifiers for the orchestration workflow
output "state_machine_arn" {
  value = aws_sfn_state_machine.incident_response.arn
}

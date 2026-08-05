# ============================================================
# AWS account information
# ============================================================

data "aws_partition" "current" {}

data "aws_region" "current" {}

data "aws_caller_identity" "current" {}


# ============================================================
# Shared Lambda execution role
# ============================================================

resource "aws_iam_role" "lambda_role" {
  name = "chewbacca_lambda_role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "AllowLambdaAssumeRole"
        Effect = "Allow"

        Principal = {
          Service = "lambda.amazonaws.com"
        }

        Action = "sts:AssumeRole"
      }
    ]
  })
}


# ============================================================
# Basic Lambda CloudWatch logging
# ============================================================

resource "aws_iam_role_policy_attachment" "lambda_basic" {
  role = aws_iam_role.lambda_role.name

  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}


# ============================================================
# Shared Lambda permissions
# ============================================================

resource "aws_iam_role_policy" "lambda_permissions" {
  name = "chewbacca-lambda-permissions"
  role = aws_iam_role.lambda_role.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      # ------------------------------------------------------
      # WAF analyzer: Read WAF CloudWatch logs
      # ------------------------------------------------------
      {
        Sid    = "ReadWAFLogs"
        Effect = "Allow"

        Action = [
          "logs:FilterLogEvents",
          "logs:DescribeLogStreams"
        ]

        Resource = "*"
      },

      # ------------------------------------------------------
      # WAF analyzer: Save normalized events
      # ------------------------------------------------------
      {
        Sid    = "WriteWAFEvents"
        Effect = "Allow"

        Action = [
          "dynamodb:PutItem"
        ]

        Resource = aws_dynamodb_table.waf_events.arn
      },

      # ------------------------------------------------------
      # Correlation agent: Read normalized WAF events
      # ------------------------------------------------------
      {
        Sid    = "ReadWAFEvents"
        Effect = "Allow"

        Action = [
          "dynamodb:Scan"
        ]

        Resource = aws_dynamodb_table.waf_events.arn
      },

      # ------------------------------------------------------
      # Correlation agent: Create findings
      # ------------------------------------------------------
      {
        Sid    = "WriteCorrelationFindings"
        Effect = "Allow"

        Action = [
          "dynamodb:PutItem"
        ]

        Resource = aws_dynamodb_table.waf_correlation_findings.arn
      },

      # ------------------------------------------------------
      # SOAR agent: Retrieve authoritative finding
      # ------------------------------------------------------
      {
        Sid    = "ReadCorrelationFindings"
        Effect = "Allow"

        Action = [
          "dynamodb:GetItem"
        ]

        Resource = aws_dynamodb_table.waf_correlation_findings.arn
      },

      # ------------------------------------------------------
      # Correlation agent: Publish custom EventBridge event
      # ------------------------------------------------------
      {
        Sid    = "PublishCorrelationFindings"
        Effect = "Allow"

        Action = [
          "events:PutEvents"
        ]

        Resource = "arn:${data.aws_partition.current.partition}:events:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:event-bus/default"
      },
      {
        Sid    = "PublishSecurityAlerts"
        Effect = "Allow"

        Action = [
          "sns:Publish"
        ]

        Resource = aws_sns_topic.security_alerts.arn
      },

      # ------------------------------------------------------
      # Analyzer, correlation, and SOAR Bedrock access
      # ------------------------------------------------------
      {
        Sid    = "InvokeBedrock"
        Effect = "Allow"

        Action = [
          "bedrock:InvokeModel"
        ]

        Resource = "*"
      },
      {
        Sid    = "ReadExecutiveReportData"
        Effect = "Allow"

        Action = [
          "dynamodb:Scan"
        ]

        Resource = [
          aws_dynamodb_table.waf_events.arn,
          aws_dynamodb_table.waf_correlation_findings.arn,
          aws_dynamodb_table.security_incidents.arn
        ]
      },
      {
        Sid    = "WriteExecutiveReports"
        Effect = "Allow"

        Action = [
          "s3:PutObject"
        ]

        Resource = [
          "${aws_s3_bucket.executive_reports.arn}/executive-reports/*"
        ]
      },
    ]
  })
}
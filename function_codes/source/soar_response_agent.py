import boto3
import json
import os
from typing import Any


# ============================================================
# AWS clients
# ============================================================

dynamodb = boto3.resource("dynamodb")
sns_client = boto3.client("sns")
bedrock_client = boto3.client("bedrock-runtime")


# ============================================================
# Environment variables
# ============================================================

CORRELATION_FINDINGS_TABLE = os.environ[
    "CORRELATION_FINDINGS_TABLE"
]

SECURITY_INCIDENTS_TABLE = os.environ[
    "SECURITY_INCIDENTS_TABLE"
]

SNS_TOPIC_ARN = os.environ["SNS_TOPIC_ARN"]

BEDROCK_MODEL_ID = os.environ.get(
    "BEDROCK_MODEL_ID",
    "us.anthropic.claude-sonnet-4-5-20250929-v1:0",
)

ENABLE_BEDROCK = (
    os.environ.get("ENABLE_BEDROCK", "true").lower()
    == "true"
)


# ============================================================
# DynamoDB tables
# ============================================================

findings_table = dynamodb.Table(
    CORRELATION_FINDINGS_TABLE
)

incidents_table = dynamodb.Table(
    SECURITY_INCIDENTS_TABLE
)


# ============================================================
# Deterministic playbooks
# ============================================================

PLAYBOOKS = {
    "LOW": {
        "name": "RECORD_ONLY",
        "notify": False,
        "create_incident": False,
        "request_containment_approval": False,
    },
    "MEDIUM": {
        "name": "NOTIFY_ANALYST",
        "notify": True,
        "create_incident": False,
        "request_containment_approval": False,
    },
    "HIGH": {
        "name": "NOTIFY_AND_CREATE_INCIDENT",
        "notify": True,
        "create_incident": True,
        "request_containment_approval": False,
    },
    "CRITICAL": {
        "name": "REQUEST_CONTAINMENT_APPROVAL",
        "notify": True,
        "create_incident": True,
        "request_containment_approval": True,
    },
}

# ============================================================
# Finding validation
# ============================================================

def validate_finding(
    finding: dict[str, Any] | None,
) -> str:
    """Validate the authoritative DynamoDB finding."""

    if not finding:
        raise ValueError("Finding does not exist")

    if finding.get("status") != "OPEN":
        raise ValueError(
            f"Finding is not OPEN: "
            f"{finding.get('status')}"
        )

    if finding.get("soar_processed") is True:
        raise ValueError(
            "Finding has already been processed"
        )

    severity = str(
        finding.get("severity", "")
    ).upper()

    if severity not in PLAYBOOKS:
        raise ValueError(
            f"Invalid severity: {severity}"
        )

    required_fields = [
        "finding_id",
        "risk_score",
        "primary_source_ip",
        "primary_target",
        "evidence",
    ]

    missing = [
        field
        for field in required_fields
        if field not in finding
    ]

    if missing:
        raise ValueError(
            f"Finding is missing required fields: "
            f"{missing}"
        )

    evidence = finding.get("evidence")

    if not isinstance(evidence, dict):
        raise ValueError(
            "Finding evidence must be an object"
        )

    if not evidence.get("summary"):
        raise ValueError(
            "Finding evidence summary is missing"
        )

    return severity

# ============================================================
# Retrieve finding
# ============================================================

def get_finding(finding_id: str) -> dict[str, Any] | None:
    """Retrieve the complete authoritative finding."""

    response = findings_table.get_item(
        Key={
            "finding_id": finding_id,
        },
        ConsistentRead=True,
    )

    return response.get("Item")



# ============================================================
# Lambda handler
# ============================================================


def lambda_handler(
    event: dict[str, Any],
    context: Any,
) -> dict[str, Any]:

    print("Starting SOAR Response Agent")
    print(json.dumps(event, indent=2, default=str))

    try:
        detail = event.get("detail", {})
        finding_id = detail.get("finding_id")

        if not finding_id:
            raise ValueError(
                "EventBridge event is missing "
                "detail.finding_id"
            )

        print(f"Processing finding {finding_id}")

        # Retrieve the complete finding from DynamoDB.
        finding = get_finding(finding_id)

        # Validate it and get its trusted severity.
        severity = validate_finding(finding)

        # Do not trust severity from the EventBridge event.
        # Use the severity stored in DynamoDB.
        playbook = PLAYBOOKS[severity]

        print(
            f"Selected playbook "
            f"{playbook['name']} "
            f"for severity {severity}."
        )

        return {
            "statusCode": 200,
            "body": json.dumps(
                {
                    "message": "Finding validated.",
                    "finding_id": finding_id,
                    "severity": severity,
                    "playbook": playbook["name"],
                }
            ),
        }

    except ValueError as error:
        print(f"Validation error: {error}")

        return {
            "statusCode": 400,
            "body": json.dumps(
                {
                    "message": "Finding validation failed.",
                    "error": str(error),
                }
            ),
        }

    except Exception as error:
        print(
            f"Unexpected SOAR error: "
            f"{type(error).__name__}: {error}"
        )

        return {
            "statusCode": 500,
            "body": json.dumps(
                {
                    "message": "SOAR processing failed.",
                    "error": str(error),
                }
            ),
        }
from datetime import datetime, timedelta
import boto3
import json

dynamodb = boto3.resource("dynamodb")
table = dynamodb.Table("token-tracking")

response = table.scan()

for item in response["Items"]:

    if item["used"] is False:

        issued = datetime.fromisoformat(item["issued_at"])

        if datetime.utcnow() - issued > timedelta(minutes=10):

            print(f"ALERT: Token unused for user {item['username']}")

bedrock = boto3.client("bedrock-runtime")
    
response = bedrock.invoke_model(
        modelId="anthropic.claude-haiku-4-5-20251001-v1:0",
        body=json.dumps({
            "prompt": prompt,
            "max_tokens_to_sample": 300
        })
    )
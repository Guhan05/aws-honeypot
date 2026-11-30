import json
import boto3
import os
from datetime import datetime

dynamodb = boto3.resource("dynamodb")
TABLE_NAME = os.environ.get("DYNAMODB_TABLE", "honeypot-attack-log")
table = dynamodb.Table(TABLE_NAME)


def lambda_handler(event, context):
    # CORS headers so browser can call this API
    headers = {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Headers": "Content-Type",
        "Access-Control-Allow-Methods": "GET,OPTIONS"
    }

    # Handle preflight OPTIONS request from browser
    if event.get("httpMethod") == "OPTIONS":
        return {
            "statusCode": 200,
            "headers": headers,
            "body": ""
        }

    try:
        # Scan DynamoDB for all attack records
        response = table.scan()
        items = response.get("Items", [])

        # Scan results are paginated at 1 MB; collect every page.
        while response.get("LastEvaluatedKey"):
            response = table.scan(ExclusiveStartKey=response["LastEvaluatedKey"])
            items.extend(response.get("Items", []))

        # Sort by timestamp descending (newest first)
        items.sort(key=lambda x: x.get("timestamp", ""), reverse=True)

        return {
            "statusCode": 200,
            "headers": headers,
            "body": json.dumps(items)
        }

    except Exception as e:
        print(f"Error: {e}")
        return {
            "statusCode": 500,
            "headers": headers,
            "body": json.dumps({"error": str(e)})
        }
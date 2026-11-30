import json
import boto3
import base64
import gzip
import re
import os
from datetime import datetime, timezone

dynamodb = boto3.resource("dynamodb")
TABLE_NAME = os.environ.get("DYNAMODB_TABLE", "honeypot-attack-log")
table = dynamodb.Table(TABLE_NAME)


def extract_ip(message):
    match = re.search(r"from\s+([\d\.]+)\s+port", message)
    return match.group(1) if match else None


def extract_user(message):
    match = re.search(r"(?:for|user)\s+(\S+)\s+from", message)
    return match.group(1) if match else "unknown"


def lambda_handler(event, context):
    raw = event.get("awslogs", {}).get("data", "")
    if not raw:
        return {"statusCode": 200, "body": "No data"}

    log_data = json.loads(gzip.decompress(base64.b64decode(raw)))
    events = log_data.get("logEvents", [])

    for e in events:
        message = e.get("message", "")
        ts = datetime.fromtimestamp(
            e.get("timestamp", 0) / 1000, tz=timezone.utc
        ).isoformat()

        ip = extract_ip(message)
        if not ip:
            continue

        if "Failed password" in message:
            attack_type = "SSH_BRUTE_FORCE"
        elif "Invalid user" in message:
            attack_type = "INVALID_USER"
        else:
            continue

        user = extract_user(message)

        try:
            table.put_item(Item={
                "ip_address": ip,
                "timestamp": ts,
                "attack_type": attack_type,
                "username_attempted": user,
                "raw_log": message[:500]
            })
            print(f"Logged: {attack_type} from {ip}")
        except Exception as ex:
            print(f"DynamoDB error: {ex}")

    return {"statusCode": 200, "body": f"Processed {len(events)} events"}
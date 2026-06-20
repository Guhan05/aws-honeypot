resource "aws_dynamodb_table" "attack_log" {
  name         = "honeypot-attack-log"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "ip_address"
  range_key    = "timestamp"

  attribute {
    name = "ip_address"
    type = "S"
  }

  attribute {
    name = "timestamp"
    type = "S"
  }

  tags = {
    Name = "honeypot-attack-log"
  }
}
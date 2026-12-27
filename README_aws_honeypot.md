# AWS Honeypot -- Cloud-Based Attack Monitoring System

A cloud-based honeypot project built on AWS to observe suspicious
activity, collect security telemetry, and generate alerts when
configured detection conditions are met.

The project combines an intentionally exposed honeypot environment with
AWS monitoring and response services. It is intended for controlled
security learning and defensive monitoring---not for hosting production
workloads.

> **Important:** Deploy this project only in an isolated AWS environment
> that you own or are explicitly authorized to test. Do not expose
> sensitive workloads, credentials, or personal data to the honeypot.

------------------------------------------------------------------------

## Table of Contents

-   [Overview](#overview)
-   [Objectives](#objectives)
-   [Architecture](#architecture)
-   [Component Responsibilities](#component-responsibilities)
-   [Detection and Alerting Flow](#detection-and-alerting-flow)
-   [Security Design](#security-design)
-   [Repository Structure](#repository-structure)
-   [Deployment](#deployment)
-   [Validation and Testing](#validation-and-testing)
-   [Observed Project Work](#observed-project-work)
-   [Limitations](#limitations)
-   [Future Enhancements](#future-enhancements)
-   [Disclaimer](#disclaimer)

------------------------------------------------------------------------

## Overview

A honeypot is a deliberately deployed system that acts as a decoy. It is
designed to attract or record activity that may indicate scanning,
unauthorized access attempts, or other suspicious behavior.

This project uses AWS infrastructure to host and monitor a honeypot
environment. Infrastructure is provisioned using **Terraform**, while
AWS security and monitoring services provide visibility into activity
and support alert generation.

### Key capabilities

-   Deploys cloud infrastructure for a monitored honeypot environment.
-   Uses Amazon EC2 as the compute layer.
-   Uses Amazon CloudWatch for monitoring and log/metric visibility.
-   Uses AWS GuardDuty findings as an additional security signal.
-   Uses AWS Lambda to support event-driven processing.
-   Uses Amazon SNS to deliver notifications.
-   Uses IAM and network security controls to restrict access to AWS
    resources.
-   Uses a dashboard/monitoring view to make collected security
    information easier to inspect.

The exact events and alert conditions depend on the configuration
deployed in the project.

------------------------------------------------------------------------

## Objectives

1.  Understand how honeypots can be used for defensive security
    monitoring.
2.  Provision repeatable AWS infrastructure using Infrastructure as
    Code.
3.  observe and review suspicious activity in a controlled environment.
4.  Connect monitoring signals to an event-driven alerting workflow.
5.  Practice cloud security concepts involving IAM, network boundaries,
    logging, and notifications.

------------------------------------------------------------------------

## Architecture

### 1. High-level AWS architecture

The following diagram shows the logical roles of the main components. It
is an architectural view; the precise event sources and integrations
depend on the Terraform and AWS configuration in the repository.

``` mermaid
flowchart TB
    A["External / simulated traffic"] --> B["Honeypot environment"]
    B --> C["Amazon EC2"]
    C --> D["Monitoring and telemetry"]
    D --> E["Amazon CloudWatch"]
    F["Amazon GuardDuty"] --> G["Security event handling"]
    E --> G
    G --> H["AWS Lambda"]
    H --> I["Amazon SNS"]
    I --> J["Email / notification endpoint"]
    K["Terraform"] -. "provisions infrastructure" .-> C
    K -.-> E
    K -.-> F
    K -.-> H
    K -.-> I
    L["AWS IAM and network controls"] -. "govern access" .-> C
    L -.-> E
    L -.-> F
```

### 2. Event processing and alert flow

``` mermaid
sequenceDiagram
    autonumber
    participant Actor as External / simulated source
    participant Honeypot as Honeypot on EC2
    participant Monitor as CloudWatch / GuardDuty
    participant Lambda as AWS Lambda
    participant SNS as Amazon SNS
    participant User as Notification recipient

    Actor->>Honeypot: Connects or generates activity
    Honeypot->>Monitor: Activity / telemetry becomes available
    Monitor->>Lambda: Configured event or trigger
    Lambda->>Lambda: Apply configured processing logic
    Lambda->>SNS: Publish notification
    SNS-->>User: Deliver alert
```

**Interpretation:** Activity is observed at the honeypot layer.
Monitoring and security services provide the signals used by the
configured event workflow. Lambda handles the event-processing step, and
SNS distributes notifications. This diagram describes the intended
logical flow; verify the deployed event rules and service integrations
before treating every arrow as an implemented integration.

### 3. Infrastructure provisioning flow

``` mermaid
flowchart LR
    A["Terraform configuration"] --> B["Plan"]
    B --> C["Review proposed changes"]
    C --> D["Apply"]
    D --> E["AWS resources created"]
    E --> F["Configure / validate monitoring"]
    F --> G["Observe events and alerts"]
    G --> H["Terraform destroy when finished"]
```

Terraform makes the infrastructure definition repeatable and helps
reduce manual setup. Always review the execution plan before applying
changes.

------------------------------------------------------------------------

## Component Responsibilities

  -----------------------------------------------------------------------
  Component                           Responsibility
  ----------------------------------- -----------------------------------
  **Amazon EC2**                      Hosts the honeypot compute
                                      environment.

  **Amazon CloudWatch**               Provides monitoring and visibility
                                      into configured logs, metrics, and
                                      alarms.

  **AWS GuardDuty**                   Analyzes supported AWS data sources
                                      and produces security findings.

  **AWS Lambda**                      Runs configured event-driven
                                      processing logic.

  **Amazon SNS**                      Distributes notifications to
                                      subscribed endpoints.

  **AWS IAM**                         Controls which identities and
                                      services can access AWS resources.

  **Amazon VPC / security groups**    Defines network isolation and
                                      traffic rules for the environment.

  **Terraform**                       Defines and provisions
                                      infrastructure as code.
  -----------------------------------------------------------------------

Only the services actually enabled in the deployed configuration should
be described as active integrations. For example, GuardDuty findings do
not automatically become CloudWatch events unless the required event
integration is configured.

------------------------------------------------------------------------

## Detection and Alerting Flow

The monitoring workflow can be understood in four stages:

1.  **Activity generation:** External or simulated traffic interacts
    with the honeypot.
2.  **Observation:** The configured telemetry and AWS security services
    expose relevant activity or findings.
3.  **Processing:** An event trigger invokes Lambda, where the
    configured logic can evaluate or format the event.
4.  **Notification:** Lambda publishes a message to SNS, which forwards
    it to subscribed recipients.

### Detection thresholds

The project includes configurable detection conditions/thresholds. These
should be treated as rules for deciding when activity deserves
attention---not as proof that an event is malicious.

When documenting a threshold, specify: - What event or activity is
counted. - The observation window. - The threshold value. - What action
occurs when the threshold is reached.

Do not assume that every connection attempt is an attack. Legitimate
scanning, automated health checks, and misconfigured clients can also
generate unusual activity.

------------------------------------------------------------------------

## Security Design

A honeypot is intentionally designed to receive untrusted traffic. Its
surrounding AWS environment must therefore be treated as high risk.

Recommended controls for this project:

-   **Isolation:** Keep the honeypot separate from personal or
    production workloads.
-   **Least privilege:** Grant EC2, Lambda, and other services only the
    IAM permissions they require.
-   **Network restrictions:** Expose only the ports needed for the
    experiment. Restrict administrative access to trusted source IPs.
-   **Credential hygiene:** Never place AWS access keys, passwords, or
    tokens in source files or Git history.
-   **Logging:** Retain relevant logs for investigation, while avoiding
    unnecessary collection of sensitive information.
-   **Cost control:** Monitor EC2, storage, data transfer, and
    monitoring-service usage.
-   **Lifecycle:** Stop or destroy resources when the experiment is
    complete.

A security group is stateful: response traffic for an allowed connection
is automatically permitted. This does not mean that all inbound traffic
is allowed; inbound rules still need to be configured explicitly.

------------------------------------------------------------------------

## Repository Structure

The exact file and directory names may differ in the current repository.
A typical Terraform-based layout is:

``` text
aws-honeypot/
├── terraform/
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   └── providers.tf
├── lambda/
│   └── ...
├── scripts/
│   └── ...
├── docs/
│   └── ...
└── README.md
```

Use the actual repository tree as the source of truth. Remove or rename
entries in this example if those paths are not present in your project.

------------------------------------------------------------------------

## Deployment

### Prerequisites

-   An AWS account in which you are authorized to create resources.
-   AWS CLI installed and configured.
-   Terraform installed.
-   Git installed.
-   An IAM identity with the permissions required by the Terraform
    resources.

Check the tools:

``` bash
aws --version
terraform version
git --version
```

Configure AWS credentials using a supported AWS CLI authentication
method:

``` bash
aws configure
aws sts get-caller-identity
```

Do not commit local credentials or the `.aws` directory to the
repository.

### Get the source code

``` bash
git clone https://github.com/Guhan05/aws-honeypot.git
cd aws-honeypot
```

### Initialize Terraform

Run Terraform from the directory containing the project's Terraform
configuration files:

``` bash
terraform init
```

### Validate and review

``` bash
terraform fmt -check
terraform validate
terraform plan
```

Review the plan carefully. Confirm the AWS region, instance size,
network exposure, IAM permissions, and expected costs before continuing.

### Deploy

``` bash
terraform apply
```

Type `yes` only after reviewing the proposed changes.

> The commands above are the standard Terraform workflow. The exact
> working directory, variable values, and any additional setup commands
> must match the files in this repository. Do not run them from the
> repository root unless the Terraform files are located there.

### Clean up

When the experiment is complete:

``` bash
terraform destroy
```

Review the destroy plan before confirming. Check the AWS console
afterwards for any resources that were created manually or are not
managed by the Terraform state.

------------------------------------------------------------------------

## Validation and Testing

Use only systems and traffic sources that you own or are authorized to
test.

A basic validation checklist:

-   [ ] Terraform initializes successfully.
-   [ ] Terraform validation completes without errors.
-   [ ] The expected EC2 instance is created.
-   [ ] The honeypot service is reachable only on the intended ports.
-   [ ] The configured monitoring source receives telemetry.
-   [ ] A test event appears in the expected monitoring location.
-   [ ] The configured Lambda trigger runs successfully.
-   [ ] An SNS notification is delivered to a verified subscription.
-   [ ] No AWS credentials or sensitive values are committed to Git.
-   [ ] Resources are removed after testing, where appropriate.

### Evidence to include

For a strong project demonstration, capture sanitized screenshots of:

1.  Terraform deployment output.
2.  EC2 instance and relevant security group configuration.
3.  CloudWatch log group, metric, or alarm used by the project.
4.  A GuardDuty finding, if GuardDuty is enabled and a finding is
    available.
5.  Lambda invocation or execution result.
6.  SNS notification delivery.

Do not publish public IP addresses, account IDs, access keys, personal
email addresses, or sensitive log payloads.

------------------------------------------------------------------------

## Observed Project Work

The project work recorded for this implementation includes:

-   Infrastructure provisioning with Terraform.
-   AWS-based honeypot and monitoring setup.
-   Review of **100+ manually observed log entries**.
-   Examination of **5+ categories of suspicious activity**.
-   Configurable thresholds for identifying activity that may require
    attention.
-   Use of AWS monitoring, security, event-processing, and notification
    services.

These figures describe the project work performed; they should not be
interpreted as a measured detection rate, production-scale traffic
volume, or proof of threat attribution.

------------------------------------------------------------------------

## Limitations

-   A honeypot records activity visible to its own environment; it
    cannot provide a complete view of an entire network.
-   A suspicious event is not automatically a confirmed compromise.
-   Detection quality depends on the telemetry sources, event rules, and
    thresholds configured.
-   GuardDuty coverage depends on the AWS data sources and features
    enabled in the account.
-   Notification delivery depends on valid event routing and confirmed
    SNS subscriptions.
-   This project is a learning and demonstration environment, not a
    production security operations platform.

------------------------------------------------------------------------

## Future Enhancements

-   Add structured log parsing and normalization.
-   Store event records in a queryable data store.
-   Build a dashboard with event counts, source distribution, and
    time-based trends.
-   Add severity classification and deduplication to reduce alert noise.
-   Introduce automated response actions with strict safeguards and
    approval controls.
-   Add CloudWatch alarms and event-routing tests.
-   Add Terraform modules, remote state, and CI validation.
-   Document reproducible test cases and expected alert outcomes.

------------------------------------------------------------------------

## Disclaimer

This repository is intended for educational and defensive security
research. Deploy it only in an AWS account and network environment you
control or are authorized to assess. You are responsible for configuring
access controls, monitoring costs, protecting collected data, and
removing resources when they are no longer needed.

------------------------------------------------------------------------

## Author

**Guhan M**

-   GitHub: [Guhan05](https://github.com/Guhan05)
-   Project repository:
    [aws-honeypot](https://github.com/Guhan05/aws-honeypot)

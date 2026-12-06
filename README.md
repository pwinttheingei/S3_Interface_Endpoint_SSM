# Multi-Region Hub-and-Spoke S3 Interface Endpoint (AWS PrivateLink) PoV

This Terraform project deploys a multi-region **Hub-and-Spoke** proof-of-value (PoV) lab across **Singapore (`ap-southeast-1`)**, **Tokyo (`ap-northeast-1`)**, and **Ireland (`eu-west-1`)**. It demonstrates private, keyless EC2 management via **AWS Systems Manager (SSM) Session Manager** and private **Amazon S3** connectivity via an **S3 Interface VPC Endpoint** and **Route 53 Private Hosted Zone** without Internet Gateways or NAT Gateways.

---

## Architecture Overview

```text
+-----------------------------------------------------------------------+
|                       TOKYO (ap-northeast-1)                          |
|  [tokyo/ folder]                                                      |
|    - aws_vpc.spoke2 (10.2.0.0/16)                                     |
|    - 2 private subnets + route table                                  |
|  [singapore/ folder via aws.tokyo]                                    |
|    - Peering accepter + spoke2_to_hub route                           |
|    - 3 SSM Interface Endpoints + SG                                   |
|    - aws_instance.lab_spoke2 (hub-spoke-lab-spoke2-ec2) + SG          |
|    - S3 bucket (s3_region = ap-northeast-1) + hardening + policy      |
+-----------------------------------+-----------------------------------+
                                    | Cross-Region Peering (hub_spoke2)
                                    v
+-----------------------------------------------------------------------+
|                       SINGAPORE (ap-southeast-1)                      |
|  [singapore/ folder]                                                  |
|    - aws_vpc.hub (10.0.0.0/16) & aws_vpc.spoke1 (10.1.0.0/16)       |
|    - 2 private subnets + route table per VPC                          |
|    - Peering connections (hub_spoke1, 2, 3) & static routes           |
|    - IAM role (SSM + S3 policy) & instance profile                    |
|    - 6 SSM Interface Endpoints (hub & spoke1) + SGs                   |
|    - S3 Interface Endpoint (hub) + SG + Route 53 PHZ + wildcard CNAME |
|    - aws_instance.lab_sg["hub"] & ["spoke1"] + SGs                    |
+-----------------------------------+-----------------------------------+
                                    ^ Cross-Region Peering (hub_spoke3)
                                    |
+-----------------------------------------------------------------------+
|                       IRELAND (eu-west-1)                             |
|  [ireland/ folder]                                                    |
|    - aws_vpc.spoke3 (10.3.0.0/16)                                     |
|    - 2 private subnets + route table                                  |
|  [singapore/ folder via aws.ireland]                                  |
|    - Peering accepter + spoke3_to_hub route                           |
|    - 3 SSM Interface Endpoints + SG                                   |
|    - aws_instance.lab_spoke3 (hub-spoke-lab-spoke3-ec2) + SG          |
+-----------------------------------------------------------------------+




Node & Network Matrix
Node	Region	VPC Name & CIDR	EC2 Instance Name
Hub	Singapore (ap-southeast-1)	hub-spoke-lab-hub-vpc (10.0.0.0/16)	hub-spoke-lab-hub-ec2
Spoke 1	Singapore (ap-southeast-1)	hub-spoke-lab-spoke1-vpc (10.1.0.0/16)	hub-spoke-lab-spoke1-ec2
Spoke 2	Tokyo (ap-northeast-1)	hub-spoke-lab-spoke2-vpc (10.2.0.0/16)	hub-spoke-lab-spoke2-ec2
Spoke 3	Ireland (eu-west-1)	hub-spoke-lab-spoke3-vpc (10.3.0.0/16)	hub-spoke-lab-spoke3-ec2
Repository Structure
Plaintext
pov-s3interfaceendpoint/
├── tokyo/              # Spoke 2 VPC, subnets, and route table in ap-northeast-1
├── ireland/            # Spoke 3 VPC, subnets, and route table in eu-west-1
├── singapore/          # Hub & Spoke 1 VPCs, cross-region peering, SSM/S3 endpoints, IAM, S3 bucket, and all 4 EC2 instances
└── README.md           # Project documentation
Why Each Resource Is Used
1. Networking & VPC Peering (networking.tf, peering.tf, tokyo/main.tf, ireland/main.tf)
aws_vpc (hub, spoke1, spoke2, spoke3): Isolates the central hub and each spoke into non-overlapping CIDR blocks (10.0.0.0/16 to 10.3.0.0/16). enable_dns_support and enable_dns_hostnames are required for Interface VPC Endpoints and Route 53 Private Hosted Zones to resolve private DNS names.

aws_subnet (2 private subnets per VPC): Spreads endpoint Elastic Network Interfaces (ENIs) across two Availability Zones per region for high availability, while keeping all subnets private (no Internet Gateway or NAT Gateway).

aws_route_table & aws_route_table_association: Controls packet forwarding inside each VPC and binds the private subnets to their respective route tables.

aws_vpc_peering_connection & aws_vpc_peering_connection_accepter: Establishes private AWS backbone links between hub-vpc (Singapore) and spoke1-vpc (Singapore), spoke2-vpc (Tokyo), and spoke3-vpc (Ireland). Cross-region peerings require an explicit accepter resource in the peer region.

aws_vpc_peering_connection_options: Enables allow_remote_vpc_dns_resolution on both requester and accepter sides so private DNS queries resolve accurately across peered VPCs.

aws_route (hub_to_spoke* and spoke*_to_hub): Directs traffic from the hub to each spoke CIDR and routes spoke traffic destined for 10.0.0.0/16 (including the centralized S3 Interface Endpoint ENIs) over the peering connections.

2. Private Connectivity & DNS (endpoints.tf)
aws_vpc_endpoint (SSM: ssm, ssmmessages, ec2messages): Creates regional Interface Endpoints inside every VPC (hub, spoke1, spoke2, spoke3) with private_dns_enabled = true. Because SSM endpoints are regional, each VPC needs endpoints in its own region so private EC2 instances can register with SSM Session Manager without internet access.

aws_vpc_endpoint (S3 Interface Endpoint): Provisions an AWS PrivateLink interface endpoint (com.amazonaws.<s3_region>.s3) inside hub-vpc with private_dns_enabled = false (required when using a custom Route 53 Private Hosted Zone for cross-VPC/cross-region resolution) and a resource policy restricting traffic to the lab S3 bucket.

aws_route53_zone & aws_route53_zone_association: Creates a Private Hosted Zone (s3.<s3_region>.amazonaws.com) associated with hub-vpc and spoke1-vpc so standard S3 regional endpoints resolve internally instead of to public S3 IP addresses.

aws_route53_record (* CNAME): Maps wildcard bucket subdomains (*.s3.<s3_region>.amazonaws.com) to the S3 Interface Endpoint DNS name (aws_vpc_endpoint.s3.dns_entry[0].dns_name).

3. Security & Identity (iam.tf, ec2.tf, endpoints.tf)
aws_security_group (instances_*, ssm_endpoints_*, s3_endpoint): Enforces least-privilege network rules—allowing HTTPS (443) from VPC/spoke CIDRs to the SSM and S3 interface endpoints, and ICMP/443/8080 between lab CIDRs on EC2 instances.

aws_iam_role (ec2_ssm) & aws_iam_instance_profile: Grants EC2 instances temporary credentials via IMDSv2 without hardcoded AWS access keys.

aws_iam_role_policy_attachment (AmazonSSMManagedInstanceCore): Authorizes the SSM Agent on each EC2 instance to communicate with the AWS Systems Manager control plane.

aws_iam_policy (ec2_s3): Scopes instance permissions to list the lab bucket and run s3:GetObject / s3:PutObject on its objects.

4. Storage & Compute (s3.tf, ec2.tf)
random_id (bucket_suffix): Appends a unique hex suffix to prevent global S3 bucket name collisions.

aws_s3_bucket & hardening resources (public_access_block, versioning, server_side_encryption_configuration, bucket_policy): Creates the target S3 bucket in var.s3_region (ap-northeast-1), blocks all public access, enables object versioning and AES-256 encryption, and restricts bucket/object access to aws_iam_role.ec2_ssm.

aws_instance (hub, spoke1, spoke2, spoke3): Deploys four private Amazon Linux 2023 t3.micro instances (associate_public_ip_address = false, IMDSv2 required) with amazon-ssm-agent, bind-utils, iputils, and curl installed to test DNS resolution and private S3 transfers.

Step-by-Step Deployment Guide
Because singapore/ reads the VPC, subnet, and route table outputs from tokyo/ and ireland/ via terraform_remote_state, apply the folders in order:

Step 1: Deploy Spoke 2 Network in Tokyo (ap-northeast-1)
Bash
cd tokyo
terraform init
terraform apply
Verification: Confirm tokyo/terraform.tfstate is created and outputs spoke2_vpc_id, spoke2_subnet_ids, and spoke2_route_table_id.

Step 2: Deploy Spoke 3 Network in Ireland (eu-west-1)
Bash
cd ../ireland
terraform init
terraform apply
Verification: Confirm ireland/terraform.tfstate is created and outputs spoke3_vpc_id, spoke3_subnet_ids, and spoke3_route_table_id.

Step 3: Deploy Hub, Spoke 1, Peering, Endpoints, S3 & EC2 in Singapore (ap-southeast-1)
Bash
cd ../singapore
terraform init
terraform apply
Verification: Confirm all peering connections show Active in the AWS VPC Console and all four EC2 instances appear as Online under AWS Systems Manager > Fleet Manager / Session Manager.

Step-by-Step Verification (via SSM Session Manager)
Connect to hub-spoke-lab-spoke1-ec2 (or hub-ec2) using AWS Systems Manager > Session Manager.

Verify that the S3 bucket hostname resolves to private 10.0.x.x ENI IPs inside hub-vpc:

Bash
dig <your-bucket-name>.s3.ap-northeast-1.amazonaws.com +short
Verify private S3 read/write operations through the Interface Endpoint:

Bash
echo "private-link-test" > /tmp/test.txt
aws s3 cp /tmp/test.txt s3://<your-bucket-name>/test.txt --region ap-northeast-1
aws s3 ls s3://<your-bucket-name>/ --region ap-northeast-1
Step-by-Step Teardown (Avoid Idle Charges)
Interface VPC Endpoints and running EC2 instances incur hourly charges even when idle. Destroy the stacks in reverse order:

Empty the S3 bucket (required if versioning created object versions/delete markers):

Bash
aws s3 rm s3://<your-bucket-name> --recursive --profile infra-programmatic-admin
Destroy the singapore/ stack first:

Bash
cd singapore
terraform destroy
Destroy the ireland/ stack second:

Bash
cd ../ireland
terraform destroy
Destroy the tokyo/ stack last:

Bash
cd ../tokyo
terraform destroy

<ElicitationsGroup message="Would you like to extend or refine this documentation?">
  <Elicitation label="Add outputs.tf to all folders" query="Generate outputs.tf files for singapore, tokyo, and ireland so terraform apply prints all IDs and private IPs."/>
  <Elicitation label="Add Route 53 PHZ association for Tokyo & Ireland" query="Show how to associate spoke2 (Tokyo) and spoke3 (Ireland) VPCs with the Route 53 Private Hosted Zone."/>
  <Elicitation label="Add S3 testing commands to README" query="Add a troubleshooting and S3 testing section for spoke2 (Tokyo) and spoke3 (Ireland) to the README."/>
</ElicitationsGroup>
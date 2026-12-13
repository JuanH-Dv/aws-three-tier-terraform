# AWS Three-Tier Architecture with Terraform

![Amazon AWS](https://img.shields.io/badge/Amazon%20AWS-232F3E?style=for-the-badge&logo=amazonaws&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-7B42BC?style=for-the-badge&logo=terraform&logoColor=white)
![AWS CLI](https://img.shields.io/badge/AWS%20CLI-232F3E?style=for-the-badge&logo=amazonaws&logoColor=white)
![Amazon RDS](https://img.shields.io/badge/Amazon%20RDS-527FFF?style=for-the-badge&logo=amazonaws&logoColor=white)

This repository contains the Terraform configuration to deploy a highly available, secure three-tier application on AWS.

## Architecture

<p align="center">
  <img src="https://i.gyazo.com/1054763713e491e3a89190ef79a48e3d.png">
  <br>
  Three-tier network
</p>

The architecture includes:
- **Presentation Tier**: Public-facing Application Load Balancers.
- **Application Tier**: EC2 instances in private subnets.
- **Database Tier**: Aurora or RDS databases in isolated subnets.

---

## Prerequisites

Ensure you have the following installed and configured:
1. [AWS CLI](https://aws.amazon.com/cli/)
2. [Terraform CLI](https://developer.hashicorp.com/terraform/downloads) (v1.13 or higher)
3. Configured AWS Access Keys in your local terminal.

---

## Deployment Steps

Follow these steps in your terminal to launch the infrastructure:

1. **Initialize Terraform**
   Initialize the working directory and download the AWS provider:
   ```bash
   terraform init
   ```

2. **Generate a Plan**
   Review the resources that Terraform will create:
   ```bash
   terraform plan
   ```

3. **Deploy the Resources**
   Apply the configuration to launch your three-tier app:
   ```bash
   terraform apply
   ```
   *Type `yes` when prompted to confirm the deployment.*

---

## Verify ALB Target Health

Once deployment is complete, check that your Application Load Balancer can reach your web servers:

1. Open the **AWS Management Console**.
2. Navigate to the **EC2 Dashboard**.
3. Under **Load Balancing** in the left menu, click **Target Groups**.
4. Select your newly created target group.
5. Click the **Targets** tab.
6. Check the **Health Status** column. It should show as **Healthy**.

---

## Debugging Unhealthy Targets

If your targets show as **Unhealthy**, run through this troubleshooting checklist:

1. **Check Security Groups**
   Confirm that your web server security group allows inbound traffic on port 80/443 *only* from your ALB security group.

2. **Verify Subnet Route Tables**
   Ensure your private subnets have a route (`0.0.0.0/0`) pointing to your NAT Gateway to allow internet egress.

3. **Check the Web Server Service**
   Log into your instances to verify that your web server software (like Apache or Nginx) is actually running.

4. **Verify Health Check Path**
   Ensure the health check path in your Target Group matches an existing file on your web server (e.g., `/index.html` or `/`).

---

